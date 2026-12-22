extends SceneTree
## Helpers shared by the test files.

const GameData := preload("res://sim/game_data.gd")
const World := preload("res://sim/world.gd")
const Pad := preload("res://sim/pad.gd")
const J := Pad.JUMP_X
const S := Pad.SHIELD_R

var w
var f
var a: Dictionary
var c: Dictionary
var passed := 0
var failed := 0
var rule_errors: Array = []
## Who the tests play as.
var who := "flak"


## Add "-- 1/3" to run only the first of three equal shares, so shares can run side by side.
func _initialize() -> void:
	var share := PackedInt32Array([1, 1])
	for arg in OS.get_cmdline_user_args():
		if "/" in arg:
			share = [int(arg.get_slice("/", 0)), int(arg.get_slice("/", 1))]
	var n := 0
	for m in get_method_list():
		if not m.name.begins_with("test_"):
			continue
		n += 1
		if n % share[1] == share[0] % share[1]:
			fresh()
			call(m.name)
			rule_errors.append_array(f.errors)
	check("no illegal state transitions in any test", rule_errors.is_empty(), rule_errors)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func check(what: String, ok: bool, got = "") -> void:
	if ok:
		passed += 1
		print("  ok    ", what)
	else:
		failed += 1
		print("  FAIL  ", what, "   got: ", got)


func near(p: float, q: float, within := 0.0001) -> bool:
	return absf(p - q) < within


func fresh(px := 0.0, surface := 0) -> void:
	if f:
		rule_errors.append_array(f.errors)
	var d = GameData.new()
	d.load_all()
	d.settings.input_buffer_frames = 0
	d.settings.tap_jump = true
	w = World.new(d)
	f = w.add_fighter(GameData.load_character(who))
	a = f.a
	c = f.c
	f.x = px
	f._stand_on(surface)
	f._set_state("wait", 0)
	f.history.clear()


## Put the fighter in the air.
func air(px: float, py: float, vx := 0.0, vy := 0.0) -> void:
	fresh()
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = px
	f.y = py
	f.vx = vx
	f.vy = vy


func go(x := 0.0, y := 0.0, held := 0, frames := 1) -> void:
	for i in frames:
		w.step([Pad.make(x, y, held)])


func until(state: String, limit := 300, x := 0.0, y := 0.0, held := 0) -> int:
	for i in limit:
		if f.state == state:
			return i
		go(x, y, held)
	return -1


