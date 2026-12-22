extends RefCounted
## Which key or button does what. The usual arrangement is in data/controls.json. The players change it in
## the menu, and main.gd remembers it with their other choices.
##
## A set is a page of that menu: "keyboard" to play with, "training" for the keys that test things, and one for
## each of two controllers. In a set every action has a row of slots, each with the name of a key ("Space") or
## button ("lt"), or "" for nothing. One key never does two things.

const SETS := ["keyboard", "controller_1", "controller_2", "training"]
const BUTTONS := {"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y,
	"lb": JOY_BUTTON_LEFT_SHOULDER, "rb": JOY_BUTTON_RIGHT_SHOULDER, "l3": JOY_BUTTON_LEFT_STICK, "r3": JOY_BUTTON_RIGHT_STICK,
	"back": JOY_BUTTON_BACK, "start": JOY_BUTTON_START, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
	"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"p1": JOY_BUTTON_PADDLE1, "p2": JOY_BUTTON_PADDLE2, "p3": JOY_BUTTON_PADDLE3, "p4": JOY_BUTTON_PADDLE4}
const TRIGGERS := {"lt": JOY_AXIS_TRIGGER_LEFT, "rt": JOY_AXIS_TRIGGER_RIGHT}
## Escape always opens the menu, and the Windows key belongs to Windows.
const RESERVED := ["Escape", "Meta", "Windows"]
## Without this one there is no way to stop.
const NEEDED := ["pause"]

## {set: {action: [name, ...]}}
var sets := {}
var _usual := {}
## {set: {name: [action, slot]}}
var _where := {}
var _codes := {}


func _init(usual: Dictionary) -> void:
	_usual = {"keyboard": usual.keyboard, "controller_1": usual.controller, "controller_2": usual.controller, "training": usual.training}
	sets = _usual.duplicate(true)
	_look_up()


static func key_name(code: int) -> String:
	return OS.get_keycode_string(code)


func key_code(name: String) -> int:
	if not _codes.has(name):
		_codes[name] = OS.find_keycode_from_string(name)
	return _codes[name]


static func is_controller(set_: String) -> bool:
	return set_.begins_with("controller")


func is_known(set_: String, name: String) -> bool:
	if is_controller(set_):
		return BUTTONS.has(name) or TRIGGERS.has(name)
	return not name in RESERVED and name != "" and key_code(name) != KEY_NONE


## Everything that does this, without the empty slots.
func names(set_: String, action: String) -> Array:
	return sets[set_].get(action, []).filter(func(n): return n != "")


## What this key or button does in this set, as [action, slot], or nothing.
func at(set_: String, name: String) -> Array:
	return _where[set_].get(name, [])


func action(set_: String, name: String) -> String:
	var spot := at(set_, name)
	return spot[0] if spot else ""


## The set that shares its keys with this one, or "".
func _beside(set_: String) -> String:
	return {"keyboard": "training", "training": "keyboard"}.get(set_, "")


## Gives this slot a new key or button. Whatever had it before gets the one that was here, so nothing is lost.
## Returns {done}, with {other, other_set, now} for the action that had to trade, or {done: false, why}.
func bind(set_: String, action_: String, slot: int, name: String) -> Dictionary:
	if not is_known(set_, name):
		return {"done": false, "why": "reserved"}
	var home := set_
	var had := at(set_, name)
	if had.is_empty() and _beside(set_) != "":
		home = _beside(set_)
		had = at(home, name)
	var old: String = sets[set_][action_][slot]
	var out := {"done": true}
	if had:
		if had[0] == action_ and had[1] == slot and home == set_:
			return out
		if home == "keyboard" and set_ == "training":
			# Testing something must never cost a key that is needed to play.
			return {"done": false, "why": "taken", "other": had[0]}
		if old == "" and had[0] != action_ and had[0] in NEEDED and names(home, had[0]).size() == 1:
			return {"done": false, "why": "needed", "other": had[0]}
		sets[home][had[0]][had[1]] = old
		if had[0] != action_:
			out.merge({"other": had[0], "other_set": home, "now": old})
	sets[set_][action_][slot] = name
	_look_up()
	return out


## Empties a slot. The last way to pause stays.
func clear(set_: String, action_: String, slot: int) -> bool:
	if action_ in NEEDED and names(set_, action_).size() == 1 and sets[set_][action_][slot] != "":
		return false
	sets[set_][action_][slot] = ""
	_look_up()
	return true


func is_usual(set_: String) -> bool:
	return sets[set_] == _usual[set_]


func reset(set_: String) -> void:
	sets[set_] = _usual[set_].duplicate(true)
	_settle()


## Takes over what was saved, as far as it still makes sense.
func recall(kept: Variant) -> void:
	if not kept is Dictionary:
		return
	for set_ in SETS:
		if not kept.get(set_) is Dictionary:
			continue
		var seen := {}
		for action_ in sets[set_]:
			var row: Variant = kept[set_].get(action_)
			if not row is Array:
				# Newer than the saved file.
				row = sets[set_][action_]
			for slot in sets[set_][action_].size():
				var name: Variant = row[slot] if slot < row.size() else ""
				var good: bool = name is String and is_known(set_, name) and not seen.has(name)
				sets[set_][action_][slot] = name if good else ""
				if good:
					seen[name] = true
		for action_ in NEEDED:
			if sets[set_].has(action_) and names(set_, action_).is_empty():
				sets[set_] = _usual[set_].duplicate(true)
	_settle()


## The keys for testing give way to the ones for playing.
func _settle() -> void:
	_look_up()
	for action_ in sets.training:
		for slot in sets.training[action_].size():
			var usual: String = _usual.training[action_][slot]
			if _where.keyboard.has(sets.training[action_][slot]):
				sets.training[action_][slot] = ""
			if sets.training[action_][slot] == "" and not _where.keyboard.has(usual) and not _where.training.has(usual):
				sets.training[action_][slot] = usual
	_look_up()


func _look_up() -> void:
	for set_ in SETS:
		_where[set_] = {}
		for action_ in sets[set_]:
			for slot in sets[set_][action_].size():
				if sets[set_][action_][slot] != "":
					_where[set_][sets[set_][action_][slot]] = [action_, slot]
