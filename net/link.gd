extends RefCounted
## Games that talk to each other directly, over UDP. Finds the way, keeps it open, and notices when it is gone.
##
## The host waits ("open"), and the others call this computer and everybody in the same house ("calling"). As soon as
## net/finder.gd knows where the other game can be reached from outside, each calls the other there as well: routers let
## nobody in who was not called first, and these calls make them expect the other. The first answer wins, and he who
## called is "joined".
##
## The host stays open for up to three others. They all talk to him and never to each other, so everybody needs only one
## way that works, and nobody but the host learns their addresses. Each talk is a net/peer.gd in peers.

const Packet := preload("res://net/packet.gd")
const Peer := preload("res://net/peer.gd")

const MOST_FOUND := 6
const EVERYBODY := "255.255.255.255"
const HERE := "127.0.0.1"
const STUN_COOKIE := 0x2112A442

var wire
var how: Dictionary
## "off", for the host "open", for the others "calling", "joined" or "lost".
var state := "off"
## Why it is lost: "left", "silent", "full".
var why := ""
var is_host := false
## Everybody we talk to, in the order they came. For a guest only the host. Those who are lost stay in here until
## somebody takes them out with remove().
var peers: Array = []
## The host lets this many in.
var room := 1
## This long may somebody be silent, in milliseconds.
var patience := 9000
## Who we are to the others.
var my_id := 0
## This game as the internet sees it, or "" and 0 while that is not known.
var outside_ip := ""
var outside_port := 0
## Two servers see two different ports: this router gives every call a new one, so nobody can call back.
var is_strict := false

var _key := 0
## Host: {id of a caller: session offered to him}
var _offers := {}
## Addresses to call out to: [ip, port], and those found on the way: [ip, port, until when, whose]
var _targets: Array = []
var _found: Array = []
var _called_at := -99999
var _servers: Array = []


func _init(through, settings: Dictionary) -> void:
	wire = through
	how = settings
	patience = int(how.silent_ms)
	my_id = randi() | 1
	for s in how.address_servers:
		_servers.append({"name": s[0], "port": int(s[1]), "id": Crypto.new().generate_random_bytes(12), "asked_at": -99999, "port_seen": 0})


## The host: from now on whoever knows the key may come in, as long as there is room.
func wait_for(key: int, how_many := 1) -> void:
	is_host = true
	room = how_many
	_key = key
	state = "open"


func call_to(key: int, targets: Array) -> void:
	is_host = false
	_key = key
	_targets = targets
	state = "calling"


## Somewhere else where another one may be. Not for ever, as it may also be wrong. who is the number he calls himself.
func also_call(target: Array, who := 0) -> void:
	_found = _found.filter(func(t): return t[0] != target[0] or t[1] != target[1])
	if _found.size() >= MOST_FOUND:
		_found.pop_front()
	_found.append([target[0], target[1], wire.now() + how.call_found_ms, who])


## Has somebody with this number come in?
func knows(who: int) -> bool:
	return peers.any(func(p): return p.id == who)


## Forgets somebody. What he still sends is not heard any more.
func remove(peer) -> void:
	peer.say_goodbye()
	peers.erase(peer)


func tick() -> void:
	if state == "off" or state == "lost":
		return
	var now: int = wire.now()
	while true:
		var got: Array = wire.take()
		if got.is_empty():
			break
		_hear(got[0], got[1], got[2], now)
	if state != "joined":
		_ask_for_address(now)
		if now - _called_at >= how.call_every_ms:
			_called_at = now
			_found = _found.filter(func(t): return t[2] > now)
			for t in _targets + _found:
				wire.send(t[0], t[1], Packet.make(Packet.KNOCK if is_host else Packet.HELLO, _key, Packet.word(my_id)))
	for p in peers:
		p.tick(patience)
	if state == "joined" and peers[0].state == "lost":
		_lose(peers[0].why)


func close() -> void:
	for p in peers:
		p.say_goodbye()
	state = "off"
	wire.close()


func _lose(reason: String) -> void:
	why = reason
	state = "lost"
	wire.close()


# --- Packets ---

func _hear(from: String, at: int, b: PackedByteArray, now: int) -> void:
	if b.size() >= 20 and b.decode_u8(0) == 1 and b.decode_u8(1) == 1:
		_hear_address(b)
		return
	if b.size() < Packet.HEAD or b.decode_u8(0) != Packet.MAGIC:
		return
	var kind := b.decode_u8(1)
	var tag := b.decode_u32(2)
	var more := b.slice(Packet.HEAD)
	if kind <= Packet.KNOCK:
		if tag == _key:
			_hear_call(kind, from, at, more, now)
		return
	var who: int = peers.find_custom(func(p): return p.session == tag)
	if who < 0:
		if not is_host or not tag in _offers.values():
			return
		# The first word from somebody who got our welcome: he is in, unless others were quicker.
		var id: int = _offers.find_key(tag)
		_offers.erase(id)
		if peers.size() >= room:
			wire.send(from, at, Packet.make(Packet.BYE, tag, PackedByteArray([1])))
			return
		_join(id, tag, from, at)
		who = peers.size() - 1
	peers[who].hear(kind, from, at, more)


func _hear_call(kind: int, from: String, at: int, more: PackedByteArray, _now: int) -> void:
	match kind:
		Packet.HELLO:
			if not is_host or more.size() != 4:
				return
			var id := more.decode_u32(0)
			var known: int = peers.find_custom(func(p): return p.id == id)
			if known < 0 and peers.size() >= room:
				wire.send(from, at, Packet.make(Packet.BUSY, _key, more))
				return
			if known < 0 and not _offers.has(id):
				if _offers.size() > 30:
					_offers.clear()
				_offers[id] = _new_session()
			more.append_array(Packet.word(peers[known].session if known >= 0 else _offers[id]))
			wire.send(from, at, Packet.make(Packet.WELCOME, _key, more))
		Packet.WELCOME:
			if state == "calling" and more.size() == 8 and more.decode_u32(0) == my_id:
				_join(0, more.decode_u32(4), from, at)
				state = "joined"
				_targets = []
				_found = []
		Packet.KNOCK:
			# The host's call has got through to us. The door it came from may be another one than he knows of.
			if state == "calling" and not _found.any(func(t): return t[0] == from and t[1] == at):
				also_call([from, at])
		Packet.BUSY:
			if state == "calling" and more.size() == 4 and more.decode_u32(0) == my_id:
				_lose("full")


func _new_session() -> int:
	while true:
		var n := (randi() & 0xFFFFFFFE) + 1
		if not n in _offers.values() and not peers.any(func(p): return p.session == n):
			return n
	return 0


func _join(id: int, session: int, from: String, at: int) -> void:
	peers.append(Peer.new(wire, how, id, session, from, at))
	# He need not be called any more, wherever else he may be.
	_found = _found.filter(func(t): return t[3] != id)


# --- How the internet sees us ---

## A router gives every game a door of its own to the outside. Servers for phone calls tell which one it is, if asked
## through the same door (STUN, RFC 5389). They learn our address and nothing else.
func _ask_for_address(now: int) -> void:
	for s in _servers:
		if now - s.asked_at < (how.ask_address_every_ms if s.port_seen == 0 else how.keep_address_every_ms):
			continue
		var there: String = wire.look_up(s.name)
		if there == "":
			continue
		s.asked_at = now
		var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
		b.append_array(s.id)
		wire.send(there, s.port, b)


func _hear_address(b: PackedByteArray) -> void:
	var at: int = _servers.find_custom(func(s): return s.id == b.slice(8, 20))
	if at < 0:
		return
	var p := 20
	while p + 4 <= b.size():
		var kind := b.decode_u8(p) << 8 | b.decode_u8(p + 1)
		var length := b.decode_u8(p + 2) << 8 | b.decode_u8(p + 3)
		if kind in [0x0001, 0x0020] and length >= 8 and p + 12 <= b.size() and b.decode_u8(p + 5) == 1:
			var door := b.decode_u8(p + 6) << 8 | b.decode_u8(p + 7)
			var there := b.decode_u8(p + 8) << 24 | b.decode_u8(p + 9) << 16 | b.decode_u8(p + 10) << 8 | b.decode_u8(p + 11)
			if kind == 0x0020:
				door ^= STUN_COOKIE >> 16
				there ^= STUN_COOKIE
			_servers[at].port_seen = door
			outside_ip = "%d.%d.%d.%d" % [there >> 24 & 255, there >> 16 & 255, there >> 8 & 255, there & 255]
			outside_port = door
			var doors := _servers.map(func(s): return s.port_seen).filter(func(d): return d != 0)
			is_strict = doors.any(func(d): return d != doors[0])
			return
		p += 4 + (length + 3) / 4 * 4
