extends RefCounted
## A pretended internet for the tests, with its own clock: delay, jitter, lost and doubled packets, homes with several
## computers, and routers of different kinds. The same seed always gives the same weather.
##
## Routers:  "open"    no router at all, or one that lets everybody in through this door
##           "home"    the usual one: lets in whoever was called from the same door before
##           "strict"  as "home", but every call gets a door of its own, so nobody else can use it

const COOKIE := 0x2112A442

var time := 0
var delay := 0.0
var jitter := 0.0
var loss := 0.0
var doubled := 0.0
var rng := RandomNumberGenerator.new()
## Nothing gets through while this is set.
var cut := false
var sent := 0

var _wires: Array = []
var _flying: Array = []
const SERVERS := {"stun.cloudflare.com": "9.9.9.1", "stun.l.google.com": "9.9.9.2"}


func _init(seed_ := 1) -> void:
	rng.seed = seed_


func wire(home: String, inside: String, router: String) -> Wire:
	var w := Wire.new()
	w.net = self
	w.home = home
	w.inside = inside
	w.router = router
	_wires.append(w)
	return w


func pass_time(ms: int) -> void:
	time += ms


func _post(from_ip: String, from_port: int, to_ip: String, to_port: int, bytes: PackedByteArray) -> void:
	sent += 1
	if cut or rng.randf() < loss:
		return
	for i in 1 + int(rng.randf() < doubled):
		_flying.append({"at": time + delay + rng.randf() * jitter, "from": from_ip, "from_port": from_port, "to": to_ip, "to_port": to_port, "bytes": bytes})


func _deliver() -> void:
	var left := []
	var due := _flying.filter(func(p): return p.at <= time)
	left = _flying.filter(func(p): return p.at > time)
	_flying = left
	due.sort_custom(func(p, q): return p.at < q.at)
	for p in due:
		if p.to in SERVERS.values():
			_answer(p)
			continue
		for w in _wires:
			w._maybe_take(p)


## What an address server says.
func _answer(p: Dictionary) -> void:
	var n := 0
	for part in p.from.split("."):
		n = n << 8 | int(part)
	n ^= COOKIE
	var door: int = p.from_port ^ (COOKIE >> 16)
	var b: PackedByteArray = PackedByteArray([1, 1, 0, 12]) + p.bytes.slice(4, 20) + PackedByteArray([0, 0x20, 0, 8, 0, 1, door >> 8, door & 255, n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255])
	_post(p.to, p.to_port, p.from, p.from_port, b)


class Wire extends RefCounted:
	var net
	var home := ""
	var inside := ""
	var router := ""
	var port := 0
	var _doors := {}
	var _called := {}
	var _inbox: Array = []
	var closed := false

	func open(ports: Array) -> int:
		for p in ports:
			if not net._wires.any(func(w): return w != self and w.inside == inside and w.home == home and w.port == p and not w.closed):
				port = p
				return p
		return -1

	func _door(to: String, to_port: int) -> int:
		if router == "open":
			return port
		var spot: String = "%s:%d" % [to, to_port] if router == "strict" else "all"
		if not _doors.has(spot):
			_doors[spot] = net.rng.randi_range(20000, 60000)
		return _doors[spot]

	func send(ip: String, to_port: int, bytes: PackedByteArray) -> void:
		if closed:
			return
		if port == 0:
			port = net.rng.randi_range(50000, 60000)
		if ip == "255.255.255.255" or ip.begins_with("192.168."):
			# Stays in the house.
			for w in net._wires:
				if w != self and w.home == home and w.port == to_port and (ip == w.inside or ip == "255.255.255.255"):
					w._inbox.append([net.time + 1, inside, port, bytes])
			return
		if ip.begins_with("127."):
			return
		_called["%s:%d" % [ip, to_port]] = true
		net._post(home, _door(ip, to_port), ip, to_port, bytes)

	func _maybe_take(p: Dictionary) -> void:
		if closed or p.to != home:
			return
		if router == "open":
			if p.to_port == port:
				_inbox.append([p.at, p.from, p.from_port, p.bytes])
			return
		var from := "%s:%d" % [p.from, p.from_port]
		for spot in _doors:
			if _doors[spot] == p.to_port and _called.has(from) and (router == "home" or spot == from):
				_inbox.append([p.at, p.from, p.from_port, p.bytes])
				return

	func take() -> Array:
		net._deliver()
		for i in _inbox.size():
			if _inbox[i][0] <= net.time:
				var got: Array = _inbox.pop_at(i)
				return got.slice(1)
		return []

	func look_up(name: String) -> String:
		return SERVERS.get(name, "")

	func now() -> int:
		return net.time

	func close() -> void:
		closed = true
