## İstemci tarafı oturum (autoload "Session").
## Arayüz bu düğüm üzerinden mesaj gönderir/alır; çevrimdışı ve çevrimiçi aynı protokolü kullanır.
extends Node

signal message(msg: Dictionary)

enum Mode { NONE, OFFLINE, ONLINE }

var mode: int = Mode.NONE
var local_room: Room = null
var my_peer := 1
var room_info: Dictionary = {}
var last_state: Dictionary = {}
var offline_bet := 0
var connected_online := false


func _ready() -> void:
	Net.message.connect(_on_net_message)
	Net.disconnected.connect(func():
		if mode == Mode.ONLINE:
			connected_online = false
			_emit({"t": "disconnected"}))


func is_offline() -> bool:
	return mode == Mode.OFFLINE


# ------------------------------------------------------------------ Çevrimdışı
func start_offline(settings: Dictionary, bet: int) -> void:
	leave()
	mode = Mode.OFFLINE
	offline_bet = bet
	my_peer = 1
	local_room = Room.new()
	local_room.name = "LocalRoom"
	local_room.room_name = "Bilgisayara Karşı"
	for k in settings:
		local_room.settings[k] = settings[k]
	local_room.send_func = func(_peer: int, msg: Dictionary): _emit.call_deferred(msg)
	add_child(local_room)
	local_room.add_player(1, Profile.player_name, Profile.avatar)
	local_room.start_game()


# ------------------------------------------------------------------ Çevrimiçi
func begin_online() -> void:
	if local_room:
		local_room.queue_free()
		local_room = null
	mode = Mode.ONLINE
	my_peer = 1 if Net.role == Net.Role.HOST else multiplayer.get_unique_id()
	send({"t": "hello", "v": Lobby.PROTOCOL_VERSION, "name": Profile.player_name, "avatar": Profile.avatar})


func send(msg: Dictionary) -> void:
	match mode:
		Mode.OFFLINE:
			if local_room:
				local_room.handle_message(1, msg)
		Mode.ONLINE:
			Net.send(msg)


## Masadan ayrıl (çevrimiçi lobide kalır)
func leave_table() -> void:
	if mode == Mode.OFFLINE:
		leave()
	elif mode == Mode.ONLINE:
		send({"t": "leave_room"})
		room_info = {}
		last_state = {}


func leave() -> void:
	if local_room:
		local_room.queue_free()
		local_room = null
	if mode == Mode.ONLINE:
		Net.close()
	mode = Mode.NONE
	room_info = {}
	last_state = {}
	connected_online = false


func _on_net_message(msg: Dictionary) -> void:
	if mode == Mode.ONLINE:
		_emit(msg)


func _emit(msg: Dictionary) -> void:
	match str(msg.get("t", "")):
		"welcome":
			connected_online = true
			if Net.role == Net.Role.CLIENT:
				my_peer = int(msg.get("id", my_peer))
		"room", "joined":
			room_info = msg.get("room", {})
		"state":
			last_state = msg
		"left_room":
			room_info = {}
			last_state = {}
	message.emit(msg)
