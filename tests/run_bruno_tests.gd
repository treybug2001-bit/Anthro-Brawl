extends "res://tests/moveset_base.gd"
## Bruno's moves: weight, reach, armor, the grab, and carrying people about. Run:
##   Godot --headless --path . --script res://tests/run_bruno_tests.gd


const Keeper := preload("res://sim/keeper.gd")


func _init() -> void:
	who = "bruno"
	clear_by = 5.5
	specials = ["cfthrow", "cbthrow", "cuthrow", "cdthrow", "nspecial", "nspecial_hit", "sspecial", "sspecial_slam", "uspecial", "dspecial", "dspecial_drop", "dspecial_land"]


# --- What he is ---

func test_the_heaviest_and_slowest() -> void:
	for other in ["flak", "halvard", "talon", "yuzu"]:
		var b: Dictionary = GameData.load_character(other).flat
		check("he is heavier than %s" % other, a.weight > b.weight, [a.weight, b.weight])
		check("...runs slower", a.run_speed < b.run_speed, [a.run_speed, b.run_speed])
		check("...and is a bigger target", _broad("bruno") > _broad(other), [_broad("bruno"), _broad(other)])


func _broad(id: String) -> float:
	fresh()
	var q = w.add_fighter(GameData.load_character(id))
	q.update_shapes()
	var sum := 0.0
	for b in q.hurtboxes:
		sum += b.radius
	return sum


## The furthest gap at which he takes hold of a target.
func _grab_reach(id: String, target: String) -> int:
	who = id
	var best := 0
	for gap in range(4, 36):
		versus(gap, target)
		both(Pad.make(0, 0, G))
		both(null, null, 12)
		if g.held_by == 0:
			best = gap
	who = "bruno"
	return best


func test_grabs_from_further_away() -> void:
	for target in ["flak", "talon"]:
		var mine := _grab_reach("bruno", target)
		for other in ["flak", "halvard", "talon"]:
			var theirs := _grab_reach(other, target)
			check("he takes hold of %s from further away than %s does" % [target, other], mine > theirs, [mine, theirs])


func test_no_holes_in_his_reach() -> void:
	for id in GROUND:
		for target in CAST:
			var hits := []
			for gap in range(3, 36):
				versus(gap, target)
				if swing(GROUND[id]) > 0:
					hits.append(gap)
			check("%s on %s: no holes in its reach" % [id, target], hits.size() > 0 and hits[-1] - hits[0] + 1 == hits.size() and hits[0] <= 4, hits)


## His hands may lie on the floor, never in it.
func test_hands_above_the_floor() -> void:
	for id in f.character.moves:
		if id in AERIALS:
			continue
		var m: Dictionary = f.character.moves[id]
		var least := INF
		for i in int(m.frames) - 1:
			for hand in ["hand.L", "hand.R"]:
				least = minf(least, pose_at(m.get("clip", id), i, hand).y)
		check("%s keeps his hands above the floor" % id, least > 0.4, least)


# --- A bat, a steel chair and a sledgehammer ---

const TOOLS := {"usmash": ["bat", "bat_mid"], "fsmash": ["chair", "chair_mid"], "dsmash": ["hammer", "haft"]}


func test_tools_do_the_hitting() -> void:
	for id in TOOLS:
		var m: Dictionary = f.character.moves[id]
		var on_it: Array = m.hitboxes.filter(func(b): return b.at == TOOLS[id][0])
		check("%s hits with the %s" % [id, m.weapon.is], not on_it.is_empty() and m.weapon.is == TOOLS[id][0])
		check("...hardest with the end of it", on_it[0].damage == m.hitboxes.map(func(b): return b.damage).max(), on_it[0].damage)
		check("...which is out before it hits and away before he is free", m.weapon.out < m.charge_frame and m.weapon.away > m.hitboxes.map(func(b): return b.active[1]).max() and m.weapon.away <= m.iasa, m.weapon)
		var low := INF
		var feet := INF
		for i in range(m.weapon.out, m.weapon.away):
			low = minf(low, minf(pose_at(id, i, TOOLS[id][0]).y, pose_at(id, i, TOOLS[id][1]).y))
			for part in ["toe.L", "toe.R", "ankle.L", "ankle.R"]:
				feet = minf(feet, pose_at(id, i, part).y)
		check("...and never goes through the floor", low > 0.4, low)
		check("...nor do his feet", feet > 0.4, feet)


func test_hammer_and_bat_reach_both_sides() -> void:
	for id in ["dsmash", "usmash"]:
		for target in CAST:
			for side in [1.0, -1.0]:
				versus(11.0 * side, target)
				# Behind him the bat is over his head, for somebody in the air.
				if id == "usmash" and side < 0.0:
					g._leave_ground()
					g._set_state("fall", 0)
					g.y = 17.0
					g.a = g.a.duplicate()
					g.a.gravity = 0.0
				f._chosen_move = id
				f._chosen_facing = 1
				f.change_state("attack")
				for i in 40:
					both(null, null)
				check("%s hits %s %s him" % [id, target, "in front of" if side > 0.0 else "behind"], g.percent > 10.0, g.percent)


## Somebody hit in the first turn is gone before the second. Nobody is hit twice by one swing.
func test_hammer_hits_once() -> void:
	for target in CAST:
		for gap in [-14.0, -8.0, 8.0, 14.0]:
			versus(gap, target)
			f._chosen_move = "dsmash"
			f._chosen_facing = 1
			f.change_state("attack")
			for i in 60:
				both(null, null)
			check("one hammer blow for %s at %d" % [target, gap], g.percent <= 17.0, g.percent)


# --- Armor ---

## Hits him on this frame of the move with this much knockback, and gives back what happened.
func _hit_during(id: String, on: int, box: Dictionary) -> Dictionary:
	versus(9.0, "flak")
	g.character.moves.jab = {"name": "Test", "clip": "idle", "frames": 30, "iasa": 20, "landing_lag": 0, "autocancel": [], "hitboxes": [
		{"id": 0, "active": [2, 3], "pos": [9.0, 8.0], "radius": 7.0, "damage": 10.0, "angle": 45.0, "bkb": 0.0, "kbg": 0.0, "shield_damage": 0, "group": 0}.merged(box, true)]}
	if id != "":
		f._chosen_move = id
		f._chosen_facing = 1
		f.change_state("attack")
		both(null, null, on - 3)
	both(null, Pad.make(0, 0, A))
	var out := {"armor": 0, "hit": 0}
	for i in 3:
		for e in w.events:
			if out.has(e.type) and e.get("victim", 0) == 0:
				out[e.type] += 1
		both()
	out.state = f.state
	out.percent = f.percent
	out.move = f.move_id
	return out


func test_armor() -> void:
	for id in f.character.moves:
		var m: Dictionary = GameData.load_character("bruno").moves[id]
		for r in m.get("armor", []):
			# Before his own blow is out, or the two would clash.
			var on := int(r.active[0]) + 1
			var light := _hit_during(id, on, {"bkb": r.holds - 5.0})
			check("%s goes through a blow of %d" % [id, r.holds - 5], light.armor == 1 and light.hit == 0 and light.state == "attack" and light.move == id, light)
			check("...but it still hurts", near(light.percent, 10.0), light.percent)
			var hard := _hit_during(id, on, {"bkb": r.holds + 5.0})
			check("...and a harder one stops him", hard.hit == 1 and hard.armor == 0 and hard.state != "attack", hard)
	var plain := _hit_during("", 0, {"bkb": 10.0})
	check("without an attack he has no armor", plain.hit == 1 and plain.armor == 0, plain)


func test_armor_freezes_both_and_goes_on() -> void:
	versus(9.0, "flak")
	g.character.moves.jab = {"name": "Test", "clip": "idle", "frames": 30, "iasa": 20, "landing_lag": 0, "autocancel": [], "hitboxes": [
		{"id": 0, "active": [2, 2], "pos": [9.0, 8.0], "radius": 7.0, "damage": 9.0, "angle": 45.0, "bkb": 40.0, "kbg": 0.0, "shield_damage": 0, "group": 0}]}
	both(Pad.make(0, 1, A))
	both(null, null, 8)
	both(null, Pad.make(0, 0, A))
	both()
	check("both freeze when it bounces off", f.hitlag > 0 and g.hitlag > 0 and near(f.vy, 0.0), [f.hitlag, g.hitlag])
	check("the readout says armor, and how hard it was", w.report.get("armor", 0.0) > 30.0 and w.report.knockback == 0.0, w.report)
	var at: int = f.state_frame
	both(null, null, f.hitlag)
	both()
	check("...and the attack goes on from there", f.state == "attack" and f.state_frame > at, [at, f.state_frame])
	check("...and lands", until_hit() and w.fighters[1].percent > 10.0, g.percent)


func test_a_grab_beats_armor() -> void:
	versus(9.0, "flak")
	f._chosen_move = "usmash"
	f._chosen_facing = 1
	f.change_state("attack")
	both(null, null, 3)
	both(null, Pad.make(0, 0, G))
	both(null, null, 9)
	check("a grab takes him out of his armor", f.held_by == 1, [f.state, g.state])


# --- The carry ---

## Takes hold of somebody and lifts them.
func lift(id := "flak", percent := 0.0, side := 1) -> void:
	hold(id, percent, side)
	both(Pad.make(side, 0))
	for i in 30:
		if f.state == "carry":
			return
		both()


func test_lift() -> void:
	for side in [1, -1]:
		for target in CAST:
			hold(target, 0.0, side)
			both(Pad.make(side, 0))
			check("forward lifts %s facing %d" % [target, side], f.state == "throw" and f.move_id == "fthrow" and g.state == "thrown", [f.state, g.state])
			var low := INF
			var last := Vector2(g.x, g.y)
			var jump := 0.0
			for i in 15:
				both()
				low = minf(low, g.y + g.pose.lowest())
				jump = maxf(jump, last.distance_to(Vector2(g.x, g.y)))
				last = Vector2(g.x, g.y)
			check("...over his head, without a throw", f.state == "carry" and g.state == "carried" and g.held_by == 0 and f.holding == 1 and g.percent == 0.0, [f.state, g.state, g.percent])
			check("...never through the floor, and without a leap", low > 0.4 and jump < 7.0, [low, jump])
			both(null, null, 6)
			var over: float = g.y + g.pose.lowest() - (f.y + f.pose.point("skull").y)
			check("...where they lie above his skull", over > -2.5 and over < 10.0, over)


func test_walks_about_with_them() -> void:
	lift("halvard")
	both(null, null, 6)
	var from: float = f.x
	both(Pad.make(1, 0), null, 30)
	var rule: Dictionary = f.lift()
	check("the stick walks", f.state == "carry_walk" and f.x > from + 12.0, [f.state, f.x - from])
	check("...at the speed of a heavy load", f.vx <= rule.walk_speed + 0.001 and f.vx > 0.4, f.vx)
	check("...and they come along", absf(g.x - f.x) < 8.0 and g.state == "carried", g.x - f.x)
	both(Pad.make(-1, 0), null, 14)
	check("the other way turns both around", f.facing == -1 and g.facing == 1 and f.state == "carry_walk", [f.facing, g.facing])
	both(null, null, 3)
	check("letting go stops", f.state == "carry", f.state)


func test_jumps_with_them() -> void:
	lift("talon")
	both(null, null, 6)
	both(Pad.make(1, 0, J))
	check("a jump crouches first", f.state == "carry_squat", f.state)
	both(Pad.make(1, 0), null, 8)
	check("...and leaves the ground with them", f.state == "carry_jump" and not f.grounded and g.held_by == 0, f.state)
	var top := 0.0
	for i in 80:
		both(Pad.make(1, 0))
		top = maxf(top, f.y)
		if f.grounded:
			break
	check("...not very high", top > 12.0 and top < 30.0, top)
	check("...and lands with them", f.state == "carry_land" and g.held_by == 0, [f.state, g.held_by])


func test_carries_them_off_the_edge() -> void:
	lift("flak", 60.0)
	f.x = w.surfaces[0].right - 6.0
	both(null, null, 6)
	for i in 40:
		both(Pad.make(1, 0))
		if not f.grounded:
			break
	check("he walks off the edge with them", f.state == "carry_air" and g.held_by == 0, [f.state, g.held_by])
	both(Pad.make(1, 0, A))
	check("...and throws them out from there", f.state == "carry_throw" and f.move_id == "cfthrow", f.label())
	for i in 20:
		both()
		if g.held_by < 0:
			break
	check("...away from the stage", g.launch_velocity().x > 0.0 if not g.pending_launch.is_empty() else g.kx > 0.0, g.kx)
	both(null, null, 40)
	check("...and is free to come back", f.state in ["fall", "carry_throw"] and f.holding < 0, f.state)


func test_carry_throws() -> void:
	for side in [1, -1]:
		for t in THROWS:
			for target in CAST:
				lift(target, 0.0, side)
				both(null, null, 6)
				both(Pad.make(t[1] * side, t[2], A))
				var id: String = f.lift().throws[t[0]]
				var rule: Dictionary = f.character.moves[id].throw
				check("%s of %s facing %d" % [id, target, side], f.state == "throw" and f.move_id == id and g.state == "thrown", [f.label(), g.state])
				var low := INF
				var n := 1
				while w.report.get("kind", "") != "hit" and n < 60:
					low = minf(low, g.y + g.pose.lowest())
					both()
					n += 1
				check("...lets go on its frame with its damage", n == int(rule.frame) and near(g.percent, rule.damage), [n, g.percent])
				var way: int = -side if rule.back else side
				check("...the right way", signf(g.launch_velocity().x) == way or t[0] == "uthrow", g.launch_velocity())
				check("...never through the floor", low > 0.4 and g.y >= 0.0, [low, g.y])
				both(null, null, 50)
				check("...and he is free again", f.state == "wait" and f.holding < 0, f.state)


func test_other_buttons_throw_too() -> void:
	lift()
	both(null, null, 6)
	both(Pad.make(0, 0, A))
	check("attack alone throws forward", f.move_id == "cfthrow", f.label())
	lift()
	both(null, null, 6)
	both(Pad.make(0, 0, G))
	check("...and so does grab", f.move_id == "cfthrow", f.label())
	lift()
	both(null, null, 6)
	var p = Pad.new()
	p.cx = -80
	both(p)
	check("the right stick throws its way", f.move_id == "cbthrow", f.label())


func test_a_throw_begun_in_the_air_ends_on_the_floor() -> void:
	lift("yuzu")
	both(null, null, 6)
	both(Pad.make(0, 0, J))
	both(null, null, 30)
	while f.vy > 0.0 or f.y > 6.0:
		both()
	both(Pad.make(0, -1, A))
	check("begun just above the floor", f.state == "carry_throw", f.state)
	var frame: int = f.state_frame
	while not f.grounded:
		frame = f.state_frame
		both()
	check("...it goes on over it", f.state == "throw" and f.move_id == "cdthrow" and f.state_frame >= frame, [f.label(), frame, f.state_frame])
	both(null, null, 14)
	check("...and is a throw like any other", w.report.get("kind", "") == "hit" and near(g.percent, 8.0), g.percent)


## How long he can carry somebody who does this.
func _carried_for(percent: float, mash: bool) -> int:
	lift("flak", percent)
	for i in 400:
		if g.held_by < 0:
			return i
		both(null, Pad.make(0, 0, A) if mash and i % 4 == 0 else null)
	return 400


func test_struggling_free() -> void:
	var calm := _carried_for(0.0, false)
	check("he cannot hold them up for ever", calm > 50 and calm < 120, calm)
	check("they drop, and both can act again soon", g.state == "fall" and g.vy > 0.0, [g.state, g.vy])
	check("...he is pushed off balance", f.state == "grab_release", f.state)
	var mashed := _carried_for(0.0, true)
	check("struggling shortens it", mashed < calm - 10, [mashed, calm])
	var hurt := _carried_for(100.0, false)
	check("being hurt already makes it longer", hurt > calm + 40, [hurt, calm])


## Somebody else hits him while he carries: they are let go, up there, and fall.
func test_hit_while_carrying() -> void:
	lift("flak")
	both(null, null, 6)
	f.take_hit(60.0, 45.0, -1, 5)
	both()
	check("they fall out of his hands", g.state == "fall" and g.held_by < 0 and f.holding < 0, [g.state, g.held_by])
	check("...from up there", g.y > 5.0, g.y)


func test_restores_mid_carry() -> void:
	lift("halvard", 20.0)
	both(Pad.make(1, 0), null, 12)
	var keeper = Keeper.new(w)
	var kept: Array = keeper.save()
	var go_on := func() -> Array:
		both(Pad.make(1, 0), null, 20)
		both(Pad.make(1, 0, A))
		both(null, null, 30)
		return [keeper.save(), g.percent]
	var first: Array = go_on.call()
	check("he throws them", first.size() == 2 and first[1] > 20.0)
	keeper.restore(kept)
	check("put back, he carries them again", f.state == "carry_walk" and g.state == "carried" and g.percent == 20.0, [f.state, g.state, g.percent])
	check("...and the same happens once more", go_on.call() == first)


## The dummy can do it to the player.
func test_dummy_lifts_too() -> void:
	who = "flak"
	versus(8.0, "bruno")
	who = "bruno"
	w.training = {"attack": "fthrow", "percent": 0.0, "weight": 0.0, "reset": false, "reset_frames": 45}
	var lifted := false
	for i in 300:
		w.step([Pad.new(), Pad.new()])
		lifted = lifted or f.state == "carried"
		if lifted and f.held_by < 0:
			break
	check("the training dummy lifts whoever stands there", lifted, [f.state, g.state])
	check("...and throws him", w.report.get("move", "") == "Carry throw, forward", w.report.get("move"))
