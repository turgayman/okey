## Ağ yöneticisi (autoload "Net").
## - Adanmış sunucu:  godot --headless -- --server [--port=9080]
## - LAN ev sahibi:   oyuncu hem sunucu hem oyuncu (peer 1)
## - İstemci:         ws:// veya wss:// adresine bağlanır
extends Node

signal connected
signal connection_failed
signal disconnected
signal message(msg: Dictionary)

const DEFAULT_PORT := 9080

enum Role { NONE, CLIENT, HOST, DEDICATED }

var role: int = Role.NONE
var lobby: Lobby = null
var discovery: LanDiscovery = null
var _peer: WebSocketMultiplayerPeer = null


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func is_active() -> bool:
	return role != Role.NONE


# ------------------------------------------------------------------ Sunucu
func start_dedicated(port: int = DEFAULT_PORT) -> Error:
	var err := _create_server(port)
	if err != OK:
		return err
	role = Role.DEDICATED
	print("[Okey] Sunucu %d portunda dinliyor." % port)
	return OK


func host_lan(port: int, host_name: String) -> Error:
	var err := _create_server(port)
	if err != OK:
		return err
	role = Role.HOST
	lobby.peer_connected(1)
	discovery = LanDiscovery.new()
	add_child(discovery)
	discovery.start_broadcast(host_name, port)
	connected.emit.call_deferred()
	return OK


func _create_server(port: int) -> Error:
	close()
	_peer = WebSocketMultiplayerPeer.new()
	_peer.supported_protocols = PackedStringArray(["okey"])
	_peer.inbound_buffer_size = 1 << 16
	_peer.outbound_buffer_size = 1 << 20
	var err := _peer.create_server(port)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	lobby = Lobby.new()
	lobby.name = "Lobby"
	lobby.send_func = _server_send
	add_child(lobby)
	return OK


func _server_send(peer: int, msg: Dictionary) -> void:
	if peer == 1 and role == Role.HOST:
		message.emit.call_deferred(msg)
	elif multiplayer.multiplayer_peer != null and peer in multiplayer.get_peers():
		s2c.rpc_id(peer, msg)


# ------------------------------------------------------------------ İstemci
func join(url: String) -> Error:
	close()
	if not url.begins_with("ws://") and not url.begins_with("wss://"):
		url = "ws://" + url
	if url.count(":") < 2:
		url += ":%d" % DEFAULT_PORT
	_peer = WebSocketMultiplayerPeer.new()
	_peer.supported_protocols = PackedStringArray(["okey"])
	_peer.inbound_buffer_size = 1 << 20
	_peer.outbound_buffer_size = 1 << 16
	var tls: TLSOptions = TLSOptions.client() if url.begins_with("wss://") else null
	var err := _peer.create_client(url, tls)
	if err != OK:
		_peer = null
		return err
	multiplayer.multiplayer_peer = _peer
	role = Role.CLIENT
	return OK


func close() -> void:
	if discovery:
		discovery.stop()
		discovery.queue_free()
		discovery = null
	if lobby:
		lobby.queue_free()
		lobby = null
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null
	role = Role.NONE


## Sunucuya mesaj gönder (istemci veya ev sahibi oyuncusu)
func send(msg: Dictionary) -> void:
	match role:
		Role.HOST:
			lobby.handle.call_deferred(1, msg)
		Role.CLIENT:
			if multiplayer.multiplayer_peer and \
					multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				c2s.rpc_id(1, msg)


@rpc("any_peer", "call_remote", "reliable")
func c2s(msg: Dictionary) -> void:
	if lobby != null:
		lobby.handle(multiplayer.get_remote_sender_id(), msg)


@rpc("authority", "call_remote", "reliable")
func s2c(msg: Dictionary) -> void:
	message.emit(msg)


# ------------------------------------------------------------------ Olaylar
func _on_peer_connected(id: int) -> void:
	if lobby:
		lobby.peer_connected(id)


func _on_peer_disconnected(id: int) -> void:
	if lobby:
		lobby.peer_disconnected(id)


func _on_connected() -> void:
	connected.emit()


func _on_failed() -> void:
	close()
	connection_failed.emit()


func _on_server_disconnected() -> void:
	close()
	disconnected.emit()
