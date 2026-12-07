## Yerel ağda masa yayınlama / bulma (UDP broadcast).
class_name LanDiscovery
extends Node

signal hosts_changed(hosts: Array)

const DISCOVERY_PORT := 9091
const MAGIC := "OKEYSALONU1"

var _udp := PacketPeerUDP.new()
var _broadcasting := false
var _listening := false
var _payload := ""
var _tick := 0.0
var hosts := {}  # "ip:port" -> {"ip", "port", "name", "seen"}


func start_broadcast(host_name: String, port: int) -> void:
	stop()
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)
	_udp.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	_payload = JSON.stringify({"m": MAGIC, "name": host_name, "port": port})
	_broadcasting = true


func start_listen() -> bool:
	stop()
	_udp = PacketPeerUDP.new()
	var err := _udp.bind(DISCOVERY_PORT)
	_listening = err == OK
	hosts.clear()
	return _listening


func stop() -> void:
	_broadcasting = false
	_listening = false
	if _udp:
		_udp.close()


func _process(delta: float) -> void:
	_tick += delta
	if _broadcasting and _tick >= 1.0:
		_tick = 0.0
		_udp.put_packet(_payload.to_utf8_buffer())
	if _listening:
		var changed := false
		while _udp.get_available_packet_count() > 0:
			var pkt := _udp.get_packet()
			var ip := _udp.get_packet_ip()
			var data = JSON.parse_string(pkt.get_string_from_utf8())
			if data is Dictionary and data.get("m", "") == MAGIC:
				var key := "%s:%d" % [ip, int(data.get("port", 0))]
				if not hosts.has(key):
					changed = true
				hosts[key] = {"ip": ip, "port": int(data.get("port", 0)),
					"name": str(data.get("name", "?")).left(24), "seen": Time.get_ticks_msec()}
		if _tick >= 1.0:
			_tick = 0.0
			var now := Time.get_ticks_msec()
			for k in hosts.keys():
				if now - int(hosts[k].seen) > 4000:
					hosts.erase(k)
					changed = true
		if changed:
			hosts_changed.emit(hosts.values())


static func local_ips() -> Array:
	var res: Array = []
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			res.append(ip)
	return res
