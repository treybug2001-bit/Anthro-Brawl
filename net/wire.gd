extends RefCounted
## The real network: one UDP socket for everything, because the way through a router belongs to the socket.
## Tests put a pretended network in its place, see tests/fake_net.gd.

var _socket := PacketPeerUDP.new()
var _in_use := false
var _asked := {}
## Only for this computer, for tests with two games on it.
var only_here := false


## Takes the first port that is free, or -1. Somebody who only calls does not need a fixed one.
func open(ports: Array) -> int:
	for port in ports:
		if _socket.bind(int(port), "127.0.0.1" if only_here else "0.0.0.0") == OK:
			_socket.set_broadcast_enabled(true)
			_in_use = true
			return int(port)
	return -1


func send(ip: String, port: int, bytes: PackedByteArray) -> void:
	if only_here and not ip.begins_with("127."):
		return
	_socket.set_broadcast_enabled(true)
	if _socket.set_dest_address(ip, port) == OK:
		_in_use = _socket.put_packet(bytes) == OK or _in_use


## The next packet as [ip, port, bytes], or an empty list.
func take() -> Array:
	if not _in_use or _socket.get_available_packet_count() <= 0:
		return []
	var bytes := _socket.get_packet()
	return [_socket.get_packet_ip(), _socket.get_packet_port(), bytes]


## The address of a server, or "" while it is still being looked up.
func look_up(name: String) -> String:
	if only_here:
		return ""
	if name.is_valid_ip_address():
		return name
	if not _asked.has(name):
		_asked[name] = IP.resolve_hostname_queue_item(name, IP.TYPE_IPV4)
	if _asked[name] is String:
		return _asked[name]
	if IP.get_resolve_item_status(_asked[name]) == IP.RESOLVER_STATUS_DONE:
		var ip := IP.get_resolve_item_address(_asked[name])
		IP.erase_resolve_item(_asked[name])
		_asked[name] = ip
		return ip
	return ""


## Milliseconds.
func now() -> int:
	return Time.get_ticks_msec()


func close() -> void:
	for name in _asked:
		if _asked[name] is int:
			IP.erase_resolve_item(_asked[name])
	_asked.clear()
	_in_use = false
	_socket.close()
