extends "res://tests/base.gd"
## A match for two to four without any pictures, for tests that put everybody where they need him.

const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const Keeper := preload("res://sim/keeper.gd")
const IDS := ["flak", "halvard", "talon", "yuzu"]
const HIT := Pad.ATTACK

var v
var all: Array = []


## A match that is under way. Rules given here replace the usual ones, and sides says who is on which team.
func start(ids: Array, rules := {}, stage := "airstrip", count := true, sides := []) -> void:
	for q in all:
		rule_errors.append_array(q.errors)
	var d = GameData.new()
	d.load_all()
	d.settings.input_buffer_frames = 0
	d.use_stage(stage)
	w = World.new(d)
	all = ids.map(func(id): return w.add_fighter(GameData.load_character(id)))
	f = all[0]
	c = f.c
	var how: Dictionary = d.rules.duplicate()
	how.merge(rules, true)
	how.teams = not sides.is_empty()
	v = Versus.new(w, how, sides)
	w.versus = v
	if count:
		run(c.match_count_frames * 3 + 1)


## Steps with these pads, for the first ones in the match. The others hold nothing.
func run(frames := 1, pads := []) -> void:
	for i in frames:
		w.step(all.map(func(q): return pads[q.index] if q.index < pads.size() and pads[q.index] else Pad.new()))


func stand(who_, x: float, facing := 1) -> void:
	who_._set_state("fall", 0)
	who_.x = x
	who_.y = 0.0
	who_.prev_x = x
	who_.prev_y = 0.0
	who_.facing = facing
	who_.vx = 0.0
	who_.vy = 0.0
	who_._stand_on(0)
	who_._set_state("wait", 0)
	who_.invincible = 0
	who_.update_shapes()


## Everybody who is not needed waits at the far end.
func out_of_the_way(who_: Array) -> void:
	for i in who_.size():
		stand(who_[i], 62.0 - i * 12.0, -1)


func throw_out(these: Array) -> void:
	for q in these:
		q._leave_ground()
		q._set_state("fall", 0)
		q.x = w.blast.right + 5.0
		q.y = 20.0
	run()


func seen(type: String) -> bool:
	return w.events.any(func(e): return e.type == type)


func wait_for(what: Callable, most := 120, pads := []) -> bool:
	for i in most:
		if what.call():
			return true
		run(1, pads)
	return what.call()

