extends RefCounted
## A small internet on this computer, for tests with real connections: a meeting place that speaks like ntfy
## (net/meeting.gd), and an address server that tells everybody how they look from outside (net/link.gd).

const COOKIE := 0x2112A442

var port := 0
var address_port := 0
## Everything that was said: [place, text, headers]
var said: Array = []
## What to answer instead of listening, to see how trouble is borne.
var refuse := false

var _door := TCPServer.new()
var _udp := PacketPeerUDP.new()
var _guests: Array = []


## Tests that run side by side begin at different doors, or one moves in where another has just closed and is taken for it.
func open() -> void:
	for i in 60:
		var p := 47700 + (OS.get_process_id() / 4 + i) % 60
		if _door.listen(p, "127.0.0.1") == OK:
			port = p
			break
	for p in range(47760, 47800):
		if _udp.bind(p, "127.0.0.1") == OK:
			address_port = p
			break


func address() -> String:
	return "http://127.0.0.1:%d" % port


func tick() -> void:
	while _door.is_connection_available():
		_guests.append({"line": _door.take_connection(), "in": PackedByteArray(), "place": ""})
	for g in _guests:
		g.line.poll()
		if g.line.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			continue
		var n: int = g.line.get_available_bytes()
		if n > 0:
			g["in"].append_array(g.line.get_data(n)[1])
			_read(g)
	_guests = _guests.filter(func(g): return g.line.get_status() == StreamPeerTCP.STATUS_CONNECTED)
	while _udp.get_available_packet_count() > 0:
		var b := _udp.get_packet()
		if b.size() >= 20:
			var door := _udp.get_packet_port() ^ (COOKIE >> 16)
			var n := 0x7F000001 ^ COOKIE
			_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
			_udp.put_packet(PackedByteArray([1, 1, 0, 12]) + b.slice(4, 20) + PackedByteArray([0, 0x20, 0, 8, 0, 1, door >> 8, door & 255, n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255]))


func _read(g: Dictionary) -> void:
	var text: String = g["in"].get_string_from_utf8()
	var end := text.find("\r\n\r\n")
	if end < 0:
		return
	var head := text.left(end)
	var where := head.get_slice(" ", 1).trim_prefix("/")
	if refuse:
		_answer(g, "HTTP/1.1 429 Too Many Requests\r\nContent-Length: 0\r\n\r\n")
	elif head.begins_with("GET"):
		g.place = where.trim_suffix("/json")
		_answer(g, "HTTP/1.1 200 OK\r\nContent-Type: application/x-ndjson\r\nTransfer-Encoding: chunked\r\n\r\n")
		_tell(g, {"id": "a", "event": "open", "topic": g.place})
	else:
		var body := text.substr(end + 4)
		var long := 0
		for line in head.split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				long = int(line.get_slice(":", 1))
		if body.length() < long:
			return
		said.append([where, body, head])
		_answer(g, "HTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\n{}\n")
		for other in _guests:
			if other.place == where:
				_tell(other, {"id": "b", "event": "message", "topic": where, "message": body})
	g["in"].clear()


func _answer(g: Dictionary, text: String) -> void:
	g.line.put_data(text.to_utf8_buffer())


func _tell(g: Dictionary, what: Dictionary) -> void:
	var line := JSON.stringify(what) + "\n"
	_answer(g, "%x\r\n%s\r\n" % [line.to_utf8_buffer().size(), line])


## Everybody who listens is cut off.
func hang_up() -> void:
	for g in _guests:
		g.line.disconnect_from_host()
	_guests.clear()


func close() -> void:
	hang_up()
	_door.stop()
	_udp.close()
