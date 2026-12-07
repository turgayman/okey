## Sunucu tarafı lobi: bağlı oyuncular ve masalar.
class_name Lobby
extends Node

const PROTOCOL_VERSION := 2
const MAX_ROOMS := 500
const QUICK_START_DELAY := 15.0

var clients := {}  # peer -> {"name": String, "avatar": int, "room": int}
var rooms := {}  # id -> Room
var next_room_id := 1
var send_func: Callable
var motd := "Okey Salonu'na hoş geldin!"
var _lobby_dirty := false
var _lobby_tick := 0.0


func peer_connected(peer: int) -> void:
	clients[peer] = {"name": "Oyuncu", "avatar": 0, "room": 0, "hello": false}


func peer_disconnected(peer: int) -> void:
	_leave_room(peer)
	clients.erase(peer)


func _send(peer: int, msg: Dictionary) -> void:
	if send_func.is_valid():
		send_func.call(peer, msg)


func _process(delta: float) -> void:
	_lobby_tick += delta
	if _lobby_dirty and _lobby_tick >= 1.0:
		_lobby_tick = 0.0
		_lobby_dirty = false
		var list := _room_list()
		for peer in clients:
			if clients[peer].hello and clients[peer].room == 0:
				_send(peer, {"t": "rooms", "rooms": list})


func handle(peer: int, msg: Variant) -> void:
	if not (msg is Dictionary):
		return
	if not clients.has(peer):
		peer_connected(peer)
	var c: Dictionary = clients[peer]
	var t := str(msg.get("t", ""))
	if t != "hello" and not c.hello:
		return
	match t:
		"hello":
			if int(msg.get("v", 0)) != PROTOCOL_VERSION:
				_send(peer, {"t": "error", "text": "Sürüm uyumsuz. Lütfen oyunu güncelleyin.", "fatal": true})
				return
			c.name = _clean_name(str(msg.get("name", "Oyuncu")))
			c.avatar = clampi(int(msg.get("avatar", 0)), 0, 15)
			c.hello = true
			_send(peer, {"t": "welcome", "id": peer, "motd": motd, "online": clients.size()})
			_send(peer, {"t": "rooms", "rooms": _room_list()})
		"list":
			_send(peer, {"t": "rooms", "rooms": _room_list()})
		"create":
			_leave_room(peer)
			if rooms.size() >= MAX_ROOMS:
				_send(peer, {"t": "error", "text": "Sunucu dolu."})
				return
			var room := _create_room(str(msg.get("name", "")), c.name)
			var st: Dictionary = msg.get("settings", {}) if msg.get("settings") is Dictionary else {}
			room.settings.points = clampi(int(st.get("points", 20)), 4, 40)
			room.settings.rounds = clampi(int(st.get("rounds", 0)), 0, 20)
			room.settings.turn_time = clampi(int(st.get("turn_time", 25)), 10, 60)
			room.settings.bot_level = clampi(int(st.get("bot_level", 1)), 0, 2)
			room.settings.mode = "101" if str(st.get("mode", "okey")) == "101" else "okey"
			room.password = str(msg.get("password", "")).left(16)
			room.is_private = room.password != ""
			_join(peer, room)
		"join":
			var rid := int(msg.get("id", 0))
			if not rooms.has(rid):
				_send(peer, {"t": "error", "text": "Masa bulunamadı."})
				return
			var r: Room = rooms[rid]
			if r.is_private and str(msg.get("password", "")) != r.password:
				_send(peer, {"t": "error", "text": "Şifre hatalı."})
				return
			if r.free_seat() < 0:
				_send(peer, {"t": "error", "text": "Masa dolu."})
				return
			_leave_room(peer)
			_join(peer, r)
		"quick":
			_leave_room(peer)
			var qmode := "101" if str(msg.get("mode", "okey")) == "101" else "okey"
			var target: Room = null
			for r2 in rooms.values():
				if str(r2.settings.mode) == qmode and not r2.started and not r2.is_private and r2.free_seat() >= 0:
					target = r2
					break
			if target == null:
				for r3 in rooms.values():
					if str(r3.settings.mode) == qmode and r3.started and not r3.is_private and r3.free_seat() >= 0:
						target = r3
						break
			if target == null:
				target = _create_room("", c.name)
				target.settings.mode = qmode
				if qmode == "101":
					target.room_name = target.room_name + " (101)"
				target.auto_start_timer = QUICK_START_DELAY
			_join(peer, target)
		"leave_room":
			_leave_room(peer)
			_send(peer, {"t": "left_room"})
			_send(peer, {"t": "rooms", "rooms": _room_list()})
		_:
			if c.room != 0 and rooms.has(c.room):
				(rooms[c.room] as Room).handle_message(peer, msg)


func _clean_name(n: String) -> String:
	n = n.strip_edges().replace("\n", " ").left(16)
	return n if n != "" else "Oyuncu"


func _create_room(room_name: String, creator: String) -> Room:
	var room := Room.new()
	room.room_id = next_room_id
	next_room_id += 1
	room.room_name = room_name.strip_edges().left(24) if room_name.strip_edges() != "" else "%s'in Masası" % creator
	room.send_func = _send
	room.closed.connect(_on_room_closed)
	room.changed.connect(func(_r): _lobby_dirty = true)
	rooms[room.room_id] = room
	add_child(room)
	_lobby_dirty = true
	return room


func _join(peer: int, room: Room) -> void:
	var c: Dictionary = clients[peer]
	var seat := room.add_player(peer, c.name, c.avatar)
	if seat < 0:
		_send(peer, {"t": "error", "text": "Masaya oturulamadı."})
		return
	c.room = room.room_id
	_send(peer, {"t": "joined", "room": room.info(), "seat": seat})
	room.chat_system("%s masaya katıldı." % c.name)
	if room.human_count() == 4 and not room.started:
		room.start_game()
	_lobby_dirty = true


func _leave_room(peer: int) -> void:
	if not clients.has(peer):
		return
	var rid: int = clients[peer].room
	clients[peer].room = 0
	if rid != 0 and rooms.has(rid):
		(rooms[rid] as Room).remove_player(peer)
	_lobby_dirty = true


func _on_room_closed(room: Room) -> void:
	rooms.erase(room.room_id)
	for peer in clients:
		if clients[peer].room == room.room_id:
			clients[peer].room = 0
	room.queue_free()
	_lobby_dirty = true


func _room_list() -> Array:
	var list: Array = []
	for r in rooms.values():
		var seats_taken := 0
		for s in r.seats:
			if s != null and not s.bot:
				seats_taken += 1
		list.append({
			"id": r.room_id,
			"name": r.room_name,
			"humans": seats_taken,
			"started": r.started,
			"private": r.is_private,
			"points": r.settings.points,
			"rounds": r.settings.rounds,
			"mode": r.settings.mode,
			"turn_time": r.settings.turn_time,
		})
	return list
