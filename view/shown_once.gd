extends RefCounted
## Rollback plays some frames twice. This sees to it that every flash and sound still comes once: what comes up again
## on about the same frame has been shown already, and only what is new is let through. Knockouts and the end of a
## match cannot be taken back once they are on screen, so those wait until the frame is certain.

const CERTAIN := ["ko", "stock", "revive", "time", "sudden", "game", "beaten", "quit"]
## The same thing may move by this many frames when it is played again.
const ABOUT := 3
const KEPT := 40

var _shown := {}
## Shown on frames that are now being played again, and not come up again yet: [frame, key]
var _loose: Array = []
## Waiting to be shown: [frame, key, what]
var _fresh: Array = []
var _held: Array = []


## Frames from this one on are about to be played again.
func before(frame: int) -> void:
	for f in _shown.keys():
		if f >= frame:
			for key in _shown[f]:
				_loose.append([f, key])
			_shown.erase(f)
	_fresh = _fresh.filter(func(n): return n[0] < frame)
	_held = _held.filter(func(n): return n[0] < frame)


static func key_of(e: Dictionary) -> String:
	return "%s %s %s %s" % [e.type, e.get("victim", ""), e.get("attacker", e.get("fighter", "")), e.get("move", "")]


## Something happened on this frame: an event, or a sound as [name, loudness, pitch].
func note(frame: int, what: Variant) -> void:
	var key: String = key_of(what) if what is Dictionary else "~" + what[0]
	if what is Dictionary and what.type in CERTAIN:
		_held.append([frame, key, what])
		return
	for n in _loose:
		if n[1] == key and absi(n[0] - frame) <= ABOUT:
			_loose.erase(n)
			_keep(frame, key)
			return
	_fresh.append([frame, key, what])


## What to show now. Everything up to the frame known is certain.
func take(known: int) -> Array:
	var out := []
	for n in _held:
		if n[0] <= known:
			out.append(n[2])
	_held = _held.filter(func(n): return n[0] > known)
	for n in _fresh:
		out.append(n[2])
		_keep(n[0], n[1])
	_fresh.clear()
	_loose.clear()
	for f in _shown.keys():
		if f < known - KEPT:
			_shown.erase(f)
	return out


func _keep(frame: int, key: String) -> void:
	if not _shown.has(frame):
		_shown[frame] = []
	_shown[frame].append(key)
