extends RefCounted
## The talk with one other game, once the two have found each other (net/link.gd). Two ways to talk: say() for messages,
## which arrive once, whole and in order, and cast() for the inputs of a match, which are sent again and again anyway and
## must never wait for a lost one.

const Packet := preload("res://net/packet.gd")
## The largest piece of a message, and how many may be under way at once.
const PIECE := 1000
const WINDOW := 24
const MOST_BYTES := 1 << 19

## Who it is, by the number he called with. 0 for the host.
var id := 0
## "joined" or "lost".
var state := "joined"
## Why it is lost: "left", "silent", "full".
var why := ""
## Where the other one is.
var ip := ""
var port := 0
var session := 0
var ping_ms := 0.0
## Messages that have arrived, as dictionaries, and the latest inputs, as bytes.
var inbox: Array = []
var casts: Array = []
## For view/online.gd: he has got our hello. And if he cannot stay, until when he may.
var is_greeted := false
var until := 0

var _wire
var _how: Dictionary
var _pinged_at := -99999
var _heard_at := 0
var _out: Array = []
var _next_out := 0
var _next_in := 0
var _early := {}
var _pieces := PackedByteArray()


func _init(wire, settings: Dictionary, who: int, number: int, from: String, at: int) -> void:
	_wire = wire
	_how = settings
	id = who
	session = number
	ip = from
	port = at
	_heard_at = wire.now()


## After this long without a word, in milliseconds, he counts as gone.
func tick(patience: int) -> void:
	if state != "joined":
		return
	var now: int = _wire.now()
	if now - _heard_at > patience:
		lose("silent")
		return
	if now - _pinged_at >= _how.ping_every_ms:
		_pinged_at = now
		_send(Packet.PING, Packet.word(now))
	_send_messages(now)


## How long nothing has been heard from him, in milliseconds.
func quiet_for() -> int:
	return _wire.now() - _heard_at if state == "joined" else 0


func lose(reason: String) -> void:
	why = reason
	state = "lost"


## Any of these may get lost. If all do, the silence says the same.
func say_goodbye() -> void:
	if state == "joined":
		for i in 4:
			_send(Packet.BYE, PackedByteArray())


func _send(kind: int, more: PackedByteArray) -> void:
	_wire.send(ip, port, Packet.make(kind, session, more))


func hear(kind: int, from: String, at: int, more: PackedByteArray) -> void:
	if state != "joined":
		return
	var now: int = _wire.now()
	# He may come from another door from one moment to the next. His session tells him apart.
	ip = from
	port = at
	_heard_at = now
	match kind:
		Packet.PING:
			_send(Packet.PONG, more)
		Packet.PONG:
			if more.size() == 4:
				var took := float((now - more.decode_u32(0)) & 0xFFFFFFFF)
				if took < 5000.0:
					ping_ms = took if ping_ms == 0.0 else lerpf(ping_ms, took, 0.2)
		Packet.MESSAGE:
			_hear_piece(more)
		Packet.ACK:
			if more.size() == 4:
				var until := more.decode_u32(0)
				_out = _out.filter(func(p): return p.at >= until)
		Packet.CAST:
			casts.append(more)
		Packet.BYE:
			lose("full" if more.size() == 1 else "left")


# --- Messages ---

## Arrives once and in order, however bad the line is. Plain values only.
func say(message: Dictionary) -> void:
	var raw := var_to_bytes(message)
	var all := Packet.word(raw.size())
	all.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	var from := 0
	while from < all.size():
		var last := from + PIECE >= all.size()
		var b := Packet.word(_next_out)
		b.append(int(last))
		b.append_array(all.slice(from, from + PIECE))
		_out.append({"at": _next_out, "bytes": b, "sent": -99999})
		_next_out += 1
		from += PIECE


func cast(bytes: PackedByteArray) -> void:
	if state == "joined":
		_send(Packet.CAST, bytes)


func _send_messages(now: int) -> void:
	var patience := maxf(60.0, ping_ms * 1.4 + 30.0)
	for i in mini(_out.size(), WINDOW):
		if now - _out[i].sent >= patience:
			_out[i].sent = now
			_send(Packet.MESSAGE, _out[i].bytes)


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
	_send(Packet.ACK, Packet.word(_next_in))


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
