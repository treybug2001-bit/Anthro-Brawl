extends RefCounted
## Reads the keyboard and gamepads into Pad frames, once per simulation frame. What each key and button
## does is in view/controls.gd.

const Pad := preload("res://sim/pad.gd")
const Controls := preload("res://view/controls.gd")

## The bit each slot of an action sets. Two different ones let a second button count as a new press while the first is held.
const BITS := {
	"attack": [Pad.ATTACK, Pad.ATTACK, Pad.ATTACK], "special": [Pad.SPECIAL, Pad.SPECIAL, Pad.SPECIAL],
	"jump": [Pad.JUMP_X, Pad.JUMP_Y, Pad.JUMP_X], "shield": [Pad.SHIELD_L, Pad.SHIELD_R, Pad.SHIELD_L],
	"grab": [Pad.GRAB, Pad.GRAB, Pad.GRAB],
}
const KEYS := -1
## No device at all, for a player who has none.
const NOBODY := -9
## Pushing a stick this far makes its controller the one that is in use.
const STICK_IN_USE := 0.5
## With the smash button held, the stick picks a direction from here on.
const STICK_AIMS := 0.4

var controls
## The keyboard (KEYS) or the number of the gamepad that was touched last. Icons on screen follow it.
var last_source := KEYS
## What the event of this moment has just pressed: the name of a key or button, or "".
var fresh := ""
## When each keyboard or gamepad was touched last, as a running number: {source: number}
var _touched := {}
var _touches := 0

## Presses seen since the last frame, so a tap shorter than 1/60 s still counts: {source: bits}
var _latched := {}
## The same for the smash key. Held with a direction, it stands in for the right stick.
var _smash_tapped := {}
## The way each player went last, for a smash without a direction.
var _last_side := {}
## Newest key wins when two opposite directions are held.
var _key_order: Array = []
## In a match, what each player holds: KEYS or the number of a gamepad. Empty for the usual arrangement.
var seats: Array = []
## Buttons still down from a menu. They count for nothing until they are let go: {source: bits}
var _spent := {}
## Triggers past the point where they count as pressed: {[device, name]: true}
var _squeezed := {}


## Every event comes through here first, in menus as well as in play.
func take(event: InputEvent, trigger_press: float) -> void:
	fresh = ""
	if event is InputEventKey:
		if event.pressed and not event.echo:
			fresh = Controls.key_name(event.physical_keycode)
			_touch(KEYS)
	elif event is InputEventJoypadButton:
		_touch(event.device)
		if event.pressed:
			for name in Controls.BUTTONS:
				if Controls.BUTTONS[name] == event.button_index:
					fresh = name
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) >= STICK_IN_USE:
			_touch(event.device)
		for name in Controls.TRIGGERS:
			if Controls.TRIGGERS[name] == event.axis:
				var spot := [event.device, name]
				if event.axis_value < trigger_press:
					_squeezed.erase(spot)
				elif not _squeezed.has(spot):
					_squeezed[spot] = true
					fresh = name


func _touch(source: int) -> void:
	last_source = source
	_touches += 1
	_touched[source] = _touches


## The page of the controls this keyboard or gamepad follows.
static func set_of(source: int) -> String:
	return "keyboard" if source == KEYS else "controller_1" if source == 0 else "controller_2"


## What was pressed just now does this, or "". The keys for testing count too.
func fresh_action() -> String:
	if fresh == "":
		return ""
	var out: String = controls.action(set_of(last_source), fresh)
	return controls.action("training", fresh) if out == "" and last_source == KEYS else out


## While playing: remembers presses until the next frame reads them.
func handle(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		_key_order.erase(event.physical_keycode)
		if event.pressed:
			_key_order.append(event.physical_keycode)
	if fresh == "":
		return
	var spot: Array = controls.at(set_of(last_source), fresh)
	if spot.is_empty():
		return
	if spot[0] == "smash":
		_smash_tapped[last_source] = true
	elif BITS.has(spot[0]):
		_latched[last_source] = _latched.get(last_source, 0) | BITS[spot[0]][spot[1]]


func clear_latched() -> void:
	_smash_tapped.clear()
	_latched.clear()


## Is this key or button down?
func is_down(source: int, name: String, trigger_press := 0.35) -> bool:
	if source == KEYS:
		return Input.is_physical_key_pressed(controls.key_code(name))
	if Controls.TRIGGERS.has(name):
		return Input.get_joy_axis(source, Controls.TRIGGERS[name]) >= trigger_press
	return Input.is_joy_button_pressed(source, Controls.BUTTONS[name])


## Does this keyboard or gamepad hold down anything that does this?
func holds(source: int, action: String, set_ := "") -> bool:
	return controls.names(set_ if set_ != "" else set_of(source), action).any(func(n): return is_down(source, n))


## Unless the players have picked seats, player 0 uses the keyboard and the first gamepad, and player 1
## the second gamepad.
func held_by(player: int) -> Array:
	if player < seats.size():
		return seats[player]
	var pads := Input.get_connected_joypads()
	return ([pads[player]] if player < pads.size() else []) + ([KEYS] if player == 0 else [])


## The one of them this player has touched last, or NOBODY if he has not touched any.
func in_use(player: int) -> int:
	var out := NOBODY
	for source in held_by(player):
		if _touched.get(source, 0) > _touched.get(out, 0):
			out = source
	return out


func read(player: int, settings: Dictionary, keyboard_free: bool):
	var pad = Pad.new()
	var pads := Input.get_connected_joypads()
	for source in held_by(player):
		var before: int = pad.buttons
		pad.buttons = 0
		if source == KEYS and keyboard_free:
			_read_keyboard(pad)
		elif source in pads:
			_read_gamepad(pad, source, settings)
		if _spent.get(source, 0) != 0:
			_spent[source] &= pad.buttons
			pad.buttons &= ~_spent[source]
		pad.buttons |= before
	return pad


## A menu has closed. Whatever is down right now was meant for it.
func hold_off() -> void:
	clear_latched()
	for source in Input.get_connected_joypads() + [KEYS]:
		_spent[source] = 0xFFFF


func _read_buttons(pad, source: int, trigger_press: float) -> void:
	var row: Dictionary = controls.sets[set_of(source)]
	for action in BITS:
		for slot in row[action].size():
			if row[action][slot] != "" and is_down(source, row[action][slot], trigger_press):
				pad.buttons |= BITS[action][slot]
	pad.buttons |= _latched.get(source, 0)


## With the smash key down, the direction held is a push of the right stick. Up and down come before the sides.
func _read_smash(pad, source: int, h: int, v: int) -> void:
	if h != 0:
		_last_side[source] = h
	if _smash_tapped.has(source) or holds(source, "smash"):
		pad.cy = v * 80
		pad.cx = _last_side.get(source, 1) * 80 if v == 0 else 0


func _read_gamepad(pad, device: int, settings: Dictionary) -> void:
	var x := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
	var y := -Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
	pad.set_stick(x, y)
	pad.cx = roundi(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X) * 80.0)
	pad.cy = roundi(-Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y) * 80.0)
	var upright := absf(y) > absf(x)
	_read_smash(pad, device, 0 if upright or absf(x) < STICK_AIMS else int(signf(x)), int(signf(y)) if upright and absf(y) >= STICK_AIMS else 0)
	_read_buttons(pad, device, settings.trigger_press)


func _read_keyboard(pad) -> void:
	var h := _axis("left", "right")
	var v := _axis("down", "up")
	_read_smash(pad, KEYS, h, v)
	if h != 0 or v != 0:
		if holds(KEYS, "half"):
			# Tilt modifier: half tilt on one axis. Diagonals are shallow downward for
			# wavedashes, and steep upward so up and behind is an up tilt, not a dash.
			if h != 0 and v < 0:
				pad.set_stick(h * 0.95, v * 0.3)
			elif h != 0 and v > 0:
				pad.set_stick(h * 0.4, v * 0.6)
			else:
				pad.set_stick(h * 0.5, v * 0.5)
		else:
			pad.set_stick(h, v)
	_read_buttons(pad, KEYS, 0.0)


func _axis(negative: String, positive: String) -> int:
	for i in range(_key_order.size() - 1, -1, -1):
		var k: int = _key_order[i]
		if not Input.is_physical_key_pressed(k):
			continue
		var action: String = controls.action("keyboard", Controls.key_name(k))
		if action == negative:
			return -1
		if action == positive:
			return 1
	return 0
