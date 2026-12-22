extends RefCounted
## Reads the keyboard and gamepads into Pad frames, once per simulation frame.

const Pad := preload("res://sim/pad.gd")

const PAD_BUTTONS := {
	JOY_BUTTON_X: Pad.JUMP_X,
	JOY_BUTTON_Y: Pad.JUMP_Y,
	JOY_BUTTON_LEFT_SHOULDER: Pad.SHIELD_L,
	JOY_BUTTON_RIGHT_SHOULDER: Pad.GRAB,
	JOY_BUTTON_A: Pad.ATTACK,
	JOY_BUTTON_B: Pad.SPECIAL,
}
const KEY_BUTTONS := {
	KEY_SPACE: Pad.JUMP_X,
	KEY_K: Pad.JUMP_Y,
	KEY_J: Pad.SHIELD_L,
	KEY_L: Pad.SHIELD_R,
	KEY_U: Pad.ATTACK,
	KEY_I: Pad.SPECIAL,
	KEY_O: Pad.GRAB,
}

## Presses seen since the last frame, so a tap shorter than 1/60 s still counts.
var _latched := {}
## Held with a direction, this key stands in for the right stick.
const SMASH_KEY := KEY_SEMICOLON
var _smash_tapped := false
var _last_side := 1
## Newest key wins when two opposite directions are held.
var _key_order: Array = []
## In a match, what each player holds: KEYS or the number of a gamepad. Empty for the usual arrangement.
const KEYS := -1
var seats: Array = []
## Buttons still down from a menu. They count for nothing until they are let go: {source: bits}
var _spent := {}


func handle(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var k: int = event.physical_keycode
		_key_order.erase(k)
		if event.pressed:
			_key_order.append(k)
			if k == SMASH_KEY:
				_smash_tapped = true
			if KEY_BUTTONS.has(k):
				_latch(-1, KEY_BUTTONS[k])
	elif event is InputEventJoypadButton and event.pressed and PAD_BUTTONS.has(event.button_index):
		_latch(event.device, PAD_BUTTONS[event.button_index])


func _latch(device: int, bit: int) -> void:
	_latched[device] = _latched.get(device, 0) | bit


func clear_latched() -> void:
	_smash_tapped = false
	_latched.clear()


## Unless the players have picked seats, player 0 uses the keyboard and the first gamepad, and player 1
## the second gamepad.
func read(player: int, settings: Dictionary, keyboard_free: bool):
	var pad = Pad.new()
	var pads := Input.get_connected_joypads()
	var held: Array = []
	if player < seats.size():
		held = seats[player]
	else:
		held = [pads[player]] if player < pads.size() else []
		if player == 0:
			held.append(KEYS)
	for source in held:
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


func _read_gamepad(pad, device: int, settings: Dictionary) -> void:
	pad.set_stick(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), -Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	pad.cx = roundi(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X) * 80.0)
	pad.cy = roundi(-Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y) * 80.0)
	for b in PAD_BUTTONS:
		if Input.is_joy_button_pressed(device, b):
			pad.buttons |= PAD_BUTTONS[b]
	if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) >= settings.trigger_press:
		pad.buttons |= Pad.SHIELD_L
	if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) >= settings.trigger_press:
		pad.buttons |= Pad.SHIELD_R
	pad.buttons |= _latched.get(device, 0)


func _read_keyboard(pad) -> void:
	var h := _axis([KEY_A, KEY_LEFT], [KEY_D, KEY_RIGHT])
	var v := _axis([KEY_S, KEY_DOWN], [KEY_W, KEY_UP])
	if h != 0:
		_last_side = h
	if _smash_tapped or Input.is_physical_key_pressed(SMASH_KEY):
		pad.cy = v * 80
		pad.cx = _last_side * 80 if v == 0 else 0
	if h != 0 or v != 0:
		if Input.is_physical_key_pressed(KEY_SHIFT):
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
	for k in KEY_BUTTONS:
		if Input.is_physical_key_pressed(k):
			pad.buttons |= KEY_BUTTONS[k]
	pad.buttons |= _latched.get(-1, 0)


func _axis(negative: Array, positive: Array) -> int:
	for i in range(_key_order.size() - 1, -1, -1):
		var k: int = _key_order[i]
		if not Input.is_physical_key_pressed(k):
			continue
		if k in negative:
			return -1
		if k in positive:
			return 1
	return 0
