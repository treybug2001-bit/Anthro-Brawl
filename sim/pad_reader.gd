extends RefCounted
## Turns raw Pad frames into held / pressed / flicked, using whole-frame timers.
## A "smash" is a stick that reaches the threshold within N frames of leaving
## neutral. The same position reached slowly is a "tilt".

const Pad := preload("res://sim/pad.gd")
const NEVER := 254

var raw = Pad.new()
var x := 0.0
var y := 0.0
var buttons := 0
var x_timer := NEVER
var y_timer := NEVER
var x_sign := 0
var y_sign := 0
var jump_age := NEVER
var shield_age := NEVER
var attack_age := NEVER
var special_age := NEVER
var grab_age := NEVER
## Any button or stick push this frame, for mashing out of grabs.
var mashed := false
## Counts from the frame a jump button and attack were both down for the first
## time, when the two presses were at most a few frames apart.
var both_age := NEVER
var _jump_press := NEVER
var _attack_press := NEVER
## The right stick counts once per push. Its direction is the longer axis.
var c_age := NEVER
var c_x := 0
var c_y := 0
var _c_pushed := false


func update(p, common: Dictionary) -> void:
	raw = p
	var dz: float = common.axis_deadzone
	x = p.sx / 80.0
	y = p.sy / 80.0
	if absf(x) < dz:
		x = 0.0
	if absf(y) < dz:
		y = 0.0

	var s := signi(p.sx) if x != 0.0 else 0
	if s == 0:
		x_timer = NEVER
	elif s != x_sign:
		x_timer = 0
	else:
		x_timer = mini(x_timer + 1, NEVER)
	x_sign = s

	s = signi(p.sy) if y != 0.0 else 0
	if s == 0:
		y_timer = NEVER
	elif s != y_sign:
		y_timer = 0
	else:
		y_timer = mini(y_timer + 1, NEVER)
	y_sign = s

	var fresh: int = p.buttons & ~buttons
	jump_age = 0 if fresh & Pad.JUMP_MASK else mini(jump_age + 1, NEVER)
	shield_age = 0 if fresh & Pad.SHIELD_MASK else mini(shield_age + 1, NEVER)
	attack_age = 0 if fresh & Pad.ATTACK else mini(attack_age + 1, NEVER)
	special_age = 0 if fresh & Pad.SPECIAL else mini(special_age + 1, NEVER)
	grab_age = 0 if fresh & Pad.GRAB else mini(grab_age + 1, NEVER)
	_jump_press = 0 if fresh & Pad.JUMP_MASK else mini(_jump_press + 1, NEVER)
	_attack_press = 0 if fresh & Pad.ATTACK else mini(_attack_press + 1, NEVER)
	var met: bool = mini(_jump_press, _attack_press) == 0 and maxi(_jump_press, _attack_press) <= common.hop_attack_window_frames
	both_age = 0 if met else mini(both_age + 1, NEVER)
	var pushed: bool = maxi(absi(p.cx), absi(p.cy)) >= common.c_stick * 80.0
	c_age = 0 if pushed and not _c_pushed else mini(c_age + 1, NEVER)
	_c_pushed = pushed
	if c_age == 0:
		c_x = signi(p.cx) if absi(p.cx) >= absi(p.cy) else 0
		c_y = signi(p.cy) if c_x == 0 else 0
	mashed = fresh != 0 or x_timer == 0 or y_timer == 0 or c_age == 0
	buttons = p.buttons


## Uses up the pair, so neither press does anything else.
func take_both() -> void:
	for age in ["both_age", "_jump_press", "_attack_press", "jump_age", "attack_age"]:
		set(age, NEVER)


func jump_held() -> bool:
	return buttons & Pad.JUMP_MASK != 0


func shield_held() -> bool:
	return buttons & Pad.SHIELD_MASK != 0


func attack_held() -> bool:
	return buttons & Pad.ATTACK != 0


func special_held() -> bool:
	return buttons & Pad.SPECIAL != 0


func smash_x(common: Dictionary) -> bool:
	return absf(x) >= common.smash_x and x_timer < common.smash_x_window_frames


func flick_up(common: Dictionary) -> bool:
	return y >= common.tap_jump_y and y_timer < common.tap_jump_window_frames


func flick_down(threshold: float, window: int) -> bool:
	return y <= -threshold and y_timer < window


func snapshot() -> Array:
	return [x, y, buttons, x_timer, y_timer, jump_age, shield_age, attack_age, special_age, grab_age, both_age, _jump_press, _attack_press, c_age, c_x, c_y, _c_pushed]
