extends RefCounted
## Brings games together that only share a code. All go to the same meeting place on the internet. A friend asks there
## who has the lobby, and says where their own game can be reached. The host answers with the same. Then each calls the
## other directly (net/link.gd): that is what opens the usual router, which only lets in who was called before. From the
## first answer on that way, the friend does not need the meeting place any more. The host stays there as long as the
## lobby is open, so that more friends can come, or come back.
##
##   ask  <who asks> <address> <port>       a friend, a few times, more and more rarely
##   here <who asked> <address> <port>      the host, once for each

const Code := preload("res://net/code.gd")

const NOWHERE := "0.0.0.0"
const MOST_WAITING := 4
## A friend who has not asked again for this long has given up.
const GONE_MS := 45000

## The other game has been heard at the meeting place. For the host: somebody is on his way, and not in yet.
var is_found := false

var _link
var _places: Array
var _lock: PackedByteArray
var _is_host := false
var _how: Dictionary
## Gives [address, port] as the internet sees us, or [] while there is hope to find out.
var _my_address: Callable
var _me := ""
var _asked := 0
var _ask_at := 0
var _first_ask_at := 0
var _to_answer: Array = []
var _found_at := 0
## Host: everybody who has asked and is not in yet: {who: {"since", "heard"}}
var _askers := {}


func _init(link, places: Array, code: Dictionary, is_host: bool, settings: Dictionary, my_address: Callable) -> void:
	_link = link
	_me = str(link.my_id)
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


## The other game is there, but the direct way to it is not to be found. For the host: that of somebody who asked.
func is_blocked() -> bool:
	var now: int = _link.wire.now()
	if _is_host:
		return _askers.values().any(func(a): return now - a.since > _how.blocked_after_ms)
	return is_found and _link.state == "calling" and now - _found_at > _how.blocked_after_ms


func tick() -> void:
	var now: int = _link.wire.now()
	for p in _places:
		p.tick(now)
		while not p.heard.is_empty():
			_hear(Code.unseal(p.heard.pop_front(), _lock).split(" "), now)
	if _is_host:
		for who in _askers.keys():
			if _link.knows(int(who)) or now - _askers[who].heard > GONE_MS:
				_askers.erase(who)
		is_found = not _askers.is_empty()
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
	var who := words[1]
	if _is_host:
		if not who.is_valid_int() or who.length() > 10 or _link.knows(int(who)):
			return
		if not who in _to_answer and _to_answer.size() < MOST_WAITING:
			_to_answer.append(who)
		if _askers.has(who):
			_askers[who].heard = now
		elif _askers.size() < MOST_WAITING:
			_askers[who] = {"since": now, "heard": now}
	elif who != _me:
		return
	elif not is_found:
		_found_at = now
	is_found = true
	if is_address(words[2], words[3]):
		_link.also_call([words[2], int(words[3])], int(who))


## Somewhere a single game can be, not a whole network.
static func is_address(ip: String, port: String) -> bool:
	if not port.is_valid_int() or int(port) < 1 or int(port) > 65535:
		return false
	var parts := ip.split(".")
	return parts.size() == 4 and ip.is_valid_ip_address() and int(parts[0]) > 0 and int(parts[0]) < 224
