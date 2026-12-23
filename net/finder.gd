extends RefCounted
## Brings two games together that only share a code. Both go to the same meeting place on the internet. The friend asks
## there who has the lobby, and says where their own game can be reached. The host answers with the same. Then each calls
## the other directly (net/link.gd): that is what opens the usual router, which only lets in who was called before.
## From the first answer on that way, the meeting place is not needed any more.
##
##   ask  <who asks> <address> <port>       the friend, a few times, more and more rarely
##   here <who asked> <address> <port>      the host, once for each

const Code := preload("res://net/code.gd")

const NOWHERE := "0.0.0.0"
const MOST_WAITING := 4
## A friend who has not asked again for this long has given up.
const GONE_MS := 45000

## The other game has been heard at the meeting place, and when that was.
var is_found := false
var found_at := 0

var _link
var _places: Array
var _lock: PackedByteArray
var _is_host := false
var _how: Dictionary
## Gives [address, port] as the internet sees us, or [] while there is hope to find out.
var _my_address: Callable
var _me := str(randi() | 1)
var _asked := 0
var _ask_at := 0
var _first_ask_at := 0
var _to_answer: Array = []
var _heard_at := 0
var _who := ""


func _init(link, places: Array, code: Dictionary, is_host: bool, settings: Dictionary, my_address: Callable) -> void:
	_link = link
	_places = places
	_lock = code.lock
	_is_host = is_host
	_how = settings
	_my_address = my_address
	for p in _places:
		p.open(code.place)


func is_open() -> bool:
	return _places.any(func(p): return p.state == "open")


## No meeting place can be reached: only a lobby in the same house can be found.
func is_shut() -> bool:
	return _places.all(func(p): return p.state == "shut")


## We have asked for long enough, and there is no lobby.
func is_in_vain() -> bool:
	return not is_found and _asked > 1 and _link.wire.now() - _first_ask_at > _how.nobody_after_ms


## The other game is there, but the direct way to it is not to be found.
func is_blocked() -> bool:
	return is_found and _link.state != "joined" and _link.wire.now() - found_at > _how.blocked_after_ms


func tick() -> void:
	var now: int = _link.wire.now()
	for p in _places:
		p.tick(now)
		while not p.heard.is_empty():
			_hear(Code.unseal(p.heard.pop_front(), _lock).split(" "), now)
	if _is_host and is_found and now - _heard_at > GONE_MS:
		is_found = false
	if not is_open():
		return
	var me: Array = _my_address.call()
	if me.is_empty():
		return
	if _is_host:
		for who in _to_answer:
			_say("here", who, me)
		_to_answer.clear()
	elif now >= _ask_at and _asked < _how.most_asks:
		if _asked == 0:
			_first_ask_at = now
		_asked += 1
		_ask_at = now + int(_how.ask_every_ms) * _asked
		_say("ask", _me, me)


func close() -> void:
	for p in _places:
		p.close()
	_places = []


func _say(what: String, who: String, me: Array) -> void:
	for p in _places:
		if p.state == "open":
			p.say(Code.seal("%s %s %s %d" % [what, who, me[0], me[1]], _lock))


## We hear ourselves too. The first word tells whether it is meant for us.
func _hear(words: PackedStringArray, now: int) -> void:
	if words.size() != 4 or words[0] != ("ask" if _is_host else "here"):
		return
	if _is_host:
		if not words[1] in _to_answer and _to_answer.size() < MOST_WAITING:
			_to_answer.append(words[1].left(12))
	elif words[1] != _me:
		return
	_heard_at = now
	if not is_found or words[1] != _who:
		is_found = true
		found_at = now
		_who = words[1]
	if is_address(words[2], words[3]):
		_link.also_call([words[2], int(words[3])])


## Somewhere a single game can be, not a whole network.
static func is_address(ip: String, port: String) -> bool:
	if not port.is_valid_int() or int(port) < 1 or int(port) > 65535:
		return false
	var parts := ip.split(".")
	return parts.size() == 4 and ip.is_valid_ip_address() and int(parts[0]) > 0 and int(parts[0]) < 224
