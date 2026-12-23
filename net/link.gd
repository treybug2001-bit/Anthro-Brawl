extends RefCounted
## Two games that talk to each other directly, over UDP. Finds the way, keeps it open, and notices when it is gone.
##
## The host waits ("open"), and the other one calls this computer and everybody in the same house ("calling"). As soon
## as net/finder.gd knows where the other game can be reached from outside, each calls the other there as well: routers
## let nobody in who was not called first, and these calls make them expect the other. The first answer wins, and both
## are "joined".
##
## Then there are two ways to talk: say() for messages, which arrive once, whole and in order, and cast() for the
## inputs of a match, which are sent again and again anyway and must never wait for a lost one.

const MAGIC := 0xAB
const HEAD := 6
enum {HELLO, WELCOME, BUSY, KNOCK, PING, PONG, MESSAGE, ACK, CAST, BYE}
## The largest piece of a message, and how many may be under way at once.
const PIECE := 1000
const WINDOW := 24
const MOST_BYTES := 1 << 19
const MOST_FOUND := 6
const EVERYBODY := "255.255.255.255"
const HERE := "127.0.0.1"
const STUN_COOKIE := 0x2112A442

var wire
var how: Dictionary
## "off", "open", "calling", "joined" or "lost".
var state := "off"
## Why it is lost: "left", "silent", "full".
var why := ""
var is_host := false
## Where the other one is.
var ip := ""
var port := 0
var ping_ms := 0.0
## Messages that have arrived, as dictionaries, and the latest inputs, as bytes.
var inbox: Array = []
var casts: Array = []
## This game as the internet sees it, or "" and 0 while that is not known.
var outside_ip := ""
var outside_port := 0
## Two servers see two different ports: this router gives every call a new one, so nobody can call back.
var is_strict := false

var _key := 0
var _me := 0
var _session := 0
## Host: {id of a caller: session offered to him}
var _offers := {}
var _their_id := 0
## Addresses to call out to: [ip, port], and those found on the way, with the time until when: [ip, port, until]
var _targets: Array = []
var _found: Array = []
var _called_at := -99999
var _pinged_at := -99999
var _heard_at := 0
var _out: Array = []
var _next_out := 0
var _next_in := 0
var _early := {}
var _pieces := PackedByteArray()
var _servers: Array = []


func _init(through, settings: Dictionary) -> void:
	wire = through
	how = settings
	_me = randi() | 1
	for s in how.address_servers:
		_servers.append({"name": s[0], "port": int(s[1]), "id": Crypto.new().generate_random_bytes(12), "asked_at": -99999, "port_seen": 0})


## The host: from now on whoever knows the key may come in.
func wait_for(key: int) -> void:
	is_host = true
	_key = key
	state = "open"


func call_to(key: int, targets: Array) -> void:
	is_host = false
	_key = key
	_targets = targets
	state = "calling"


## Somewhere else where the other one may be. Not for ever, as it may also be wrong.
func also_call(target: Array) -> void:
	_found = _found.filter(func(t): return t[0] != target[0] or t[1] != target[1])
	if _found.size() >= MOST_FOUND:
		_found.pop_front()
	_found.append([target[0], target[1], wire.now() + how.call_found_ms])


func tick() -> void:
	if state == "off" or state == "lost":
		return
	var now: int = wire.now()
	while true:
		var got: Array = wire.take()
		if got.is_empty():
			break
		_hear(got[0], got[1], got[2], now)
		if state == "lost":
			return
	if state != "joined":
		_ask_for_address(now)
		if now - _called_at >= how.call_every_ms:
			_called_at = now
			_found = _found.filter(func(t): return t[2] > now)
			for t in _targets + _found:
				wire.send(t[0], t[1], _packet(KNOCK if is_host else HELLO, _key, _word(_me)))
		return
	if now - _heard_at > how.silent_ms:
		_lose("silent")
		return
	if now - _pinged_at >= how.ping_every_ms:
		_pinged_at = now
		_send(PING, _word(now))
	_send_messages(now)


## How long nothing has been heard from the other one, in milliseconds.
func quiet_for() -> int:
	return wire.now() - _heard_at if state == "joined" else 0


func close() -> void:
	if state == "joined":
		# Any of these may get lost. If all do, the silence says the same.
		for i in 4:
			_send(BYE, PackedByteArray())
	state = "off"
	wire.close()


func _lose(reason: String) -> void:
	why = reason
	state = "lost"
	wire.close()


# --- Packets ---

static func _word(v: int) -> PackedByteArray:
	var b := PackedByteArray([0, 0, 0, 0])
	b.encode_u32(0, v & 0xFFFFFFFF)
	return b


static func _packet(kind: int, tag: int, more: PackedByteArray) -> PackedByteArray:
	var b := PackedByteArray([MAGIC, kind])
	b.append_array(_word(tag))
	b.append_array(more)
	return b


func _send(kind: int, more: PackedByteArray) -> void:
	wire.send(ip, port, _packet(kind, _session, more))


func _hear(from: String, at: int, b: PackedByteArray, now: int) -> void:
	if b.size() >= 20 and b.decode_u8(0) == 1 and b.decode_u8(1) == 1:
		_hear_address(b)
		return
	if b.size() < HEAD or b.decode_u8(0) != MAGIC:
		return
	var kind := b.decode_u8(1)
	var tag := b.decode_u32(2)
	var more := b.slice(HEAD)
	if kind <= KNOCK:
		if tag == _key:
			_hear_call(kind, from, at, more, now)
		return
	if tag != _session or _session == 0:
		if state != "open" or not tag in _offers.values():
			return
		# The first word from somebody who got our welcome: he is in.
		_their_id = _offers.find_key(tag)
		_session = tag
	if state != "joined":
		_join(now)
	# He may come from another door from one moment to the next. His session tells him apart.
	ip = from
	port = at
	_heard_at = now
	match kind:
		PING:
			_send(PONG, more)
		PONG:
			if more.size() == 4:
				var took := float((now - more.decode_u32(0)) & 0xFFFFFFFF)
				if took < 5000.0:
					ping_ms = took if ping_ms == 0.0 else lerpf(ping_ms, took, 0.2)
		MESSAGE:
			_hear_piece(more)
		ACK:
			if more.size() == 4:
				var until := more.decode_u32(0)
				_out = _out.filter(func(p): return p.at >= until)
		CAST:
			casts.append(more)
		BYE:
			_lose("left")


func _hear_call(kind: int, from: String, at: int, more: PackedByteArray, now: int) -> void:
	match kind:
		HELLO:
			if not is_host or more.size() != 4:
				return
			var id := more.decode_u32(0)
			if state == "joined" and id != _their_id:
				wire.send(from, at, _packet(BUSY, _key, more))
				return
			if not _offers.has(id):
				if _offers.size() > 30:
					_offers.clear()
				_offers[id] = (randi() & 0xFFFFFFFE) + 1
			more.append_array(_word(_offers[id]))
			wire.send(from, at, _packet(WELCOME, _key, more))
		WELCOME:
			if state == "calling" and more.size() == 8 and more.decode_u32(0) == _me:
				_session = more.decode_u32(4)
				ip = from
				port = at
				_join(now)
				_send(PING, _word(now))
		KNOCK:
			# The host's call has got through to us. The door it came from may be another one than he knows of.
			if state == "calling" and not _found.any(func(t): return t[0] == from and t[1] == at):
				also_call([from, at])
		BUSY:
			if state == "calling" and more.size() == 4 and more.decode_u32(0) == _me:
				_lose("full")


func _join(now: int) -> void:
	state = "joined"
	_heard_at = now
	_targets = []
	_found = []


# --- Messages ---

## Arrives once and in order, however bad the line is. Plain values only.
func say(message: Dictionary) -> void:
	var raw := var_to_bytes(message)
	var all := _word(raw.size())
	all.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	var from := 0
	while from < all.size():
		var last := from + PIECE >= all.size()
		var b := _word(_next_out)
		b.append(int(last))
		b.append_array(all.slice(from, from + PIECE))
		_out.append({"at": _next_out, "bytes": b, "sent": -99999})
		_next_out += 1
		from += PIECE


func cast(bytes: PackedByteArray) -> void:
	if state == "joined":
		_send(CAST, bytes)


func _send_messages(now: int) -> void:
	var patience := maxf(60.0, ping_ms * 1.4 + 30.0)
	for i in mini(_out.size(), WINDOW):
		if now - _out[i].sent >= patience:
			_out[i].sent = now
			_send(MESSAGE, _out[i].bytes)


func _hear_piece(b: PackedByteArray) -> void:
	if b.size() < 5:
		return
	var at := b.decode_u32(0)
	if at >= _next_in and at < _next_in + WINDOW * 2:
		_early[at] = b
	while _early.has(_next_in):
		var piece: PackedByteArray = _early[_next_in]
		_early.erase(_next_in)
		_next_in += 1
		_pieces.append_array(piece.slice(5))
		if piece.decode_u8(4) == 1:
			_open_message(_pieces)
			_pieces = PackedByteArray()
		elif _pieces.size() > MOST_BYTES:
			_pieces = PackedByteArray()
	_send(ACK, _word(_next_in))


func _open_message(all: PackedByteArray) -> void:
	if all.size() < 5 or all.decode_u32(0) > MOST_BYTES:
		return
	var raw := all.slice(4).decompress(all.decode_u32(0), FileAccess.COMPRESSION_ZSTD)
	if raw.size() < 4:
		return
	# Never makes objects out of what somebody sent.
	var message = bytes_to_var(raw)
	if message is Dictionary and message.get("t") is String:
		inbox.append(message)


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
