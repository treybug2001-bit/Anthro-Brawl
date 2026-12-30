extends "res://tests/moveset_base.gd"
## Yuzu's moves: Sheik's numbers, reach, both sides, the two kicks, the windmill, the claws and how he moves. Run:
##   Godot --headless --path . --script res://tests/run_yuzu_tests.gd


func _init() -> void:
	who = "yuzu"
	# Feet, one flat hand and three short claws.
	clear_by = 5.5
	specials = ["nspecial", "nspecial_throw", "nspecial_air", "sspecial", "sspecial_pull", "uspecial", "dspecial", "dspecial_kick", "dspecial_bounce", "dspecial_kick2", "dspecial_bounce2"]


# --- Taken from Sheik in Melee ---

## How high he gets, in Melee units.
func test_jump_heights() -> void:
	for q in [["full_hop_speed", 34.08], ["short_hop_speed", 20.16], ["air_jump_speed", 38.0]]:
		var a: Dictionary = f.character.flat
		var v: float = a[q[0]]
		var y := 0.0
		while v > 0.0:
			y += v
			v -= a.gravity
		check("%s takes him as high as Sheik" % q[0], absf(y - q[1]) < 0.3, y)


## First hitting frame, and frame of the first free action, move by move. The balance pass lets some end sooner.
func test_timing() -> void:
	var sheik := {"jab": [2, 16], "ftilt": [5, 27], "dtilt": [5, 28], "dash_attack": [6, 36], "fsmash": [12, 46], "dsmash": [5, 46], "usmash": [12, -1],
		"nair": [3, 42], "fair": [5, 33], "bair": [4, -1], "uair": [5, 37], "dair": [15, 48], "grab": [7, 30]}
	for id in sheik:
		var m: Dictionary = f.character.moves[id]
		check("%s starts on Sheik's frame" % id, m.hitboxes[0].active[0] == sheik[id][0], m.hitboxes[0].active)
		if sheik[id][1] > 0:
			check("...and frees him on hers, or a little sooner", m.iasa <= sheik[id][1] and m.iasa >= sheik[id][1] - 5, m.iasa)


## Between Flak and Talon in weight, but nobody has quicker aerials.
func test_quick_in_the_air() -> void:
	var first := func(moves: Dictionary) -> int:
		var sum := 0
		for id in ["nair", "fair", "bair", "uair"]:
			sum += int(moves[id].hitboxes[0].active[0])
		return sum
	for other in ["flak", "halvard", "talon"]:
		check("his aerials come out sooner than those of %s" % other, first.call(f.character.moves) < first.call(GameData.load_character(other).moves))


# --- Reach ---

## The furthest gap at which each ground attack of this fighter hits, and whether anything closer is missed.
func reach_of(name: String, id: String, target: String) -> Array:
	who = name
	var hits := []
	for gap in range(3, 36):
		versus(gap, target)
		if swing(GROUND[id]) > 0:
			hits.append(gap)
	who = "yuzu"
	return hits


func test_reach() -> void:
	for id in GROUND:
		for target in CAST:
			var hits := reach_of("yuzu", id, target)
			check("%s on %s: no holes in its reach" % [id, target], hits.size() > 0 and hits[-1] - hits[0] + 1 == hits.size() and hits[0] <= 4, hits)
			check("...reaches as far as a long leg should", hits[-1] >= 13 and hits[-1] <= (28 if target == "bruno" else 25), hits[-1])


func test_less_reach_than_the_sword() -> void:
	for id in ["jab", "ftilt", "utilt", "dtilt", "fsmash", "dsmash"]:
		var mine: int = reach_of("yuzu", id, "flak")[-1]
		var sword: int = reach_of("halvard", id, "flak")[-1]
		check("%s reaches less far than the sword" % id, mine < sword, [mine, sword])


func test_dash_attack() -> void:
	for target in CAST:
		for gap in [30.0, 42.0]:
			versus(gap, target)
			both(Pad.make(1, 0), null, 9)
			both(Pad.make(1, 0, A))
			var hit: bool = f.move_id == "dash_attack" and until_hit() and w.report.move == f.move.name
			check("dash attack from %d hits %s" % [gap, target], hit, [f.label(), w.report])
			check("...and lifts it", hit and g.launch_velocity().y > 0.5 and g.launch_velocity().x > 0.0)


# --- Moves with more than one part ---

## The first kick has to hold them for the second one, whoever and wherever they are.
func test_two_kicks() -> void:
	for target in CAST:
		for pc in [0.0, 60.0, 150.0]:
			var got := []
			for gap in range(4, 18):
				versus(gap, target)
				g.percent = pc
				both(GROUND.fsmash)
				# From the very edge of his reach only the longer second kick arrives.
				if until_hit() and near(w.report.damage, 5.0):
					both(null, null, 60)
					got.append(w.report.get("hits", 0) == 2 and w.report.combo and w.report.move == f.character.moves.fsmash.name)
			check("forward smash on %s at %d%%: whenever the first kick lands, so does the second" % [target, pc], got.size() >= 11 and not false in got, got)


func test_windmill() -> void:
	var m: Dictionary = f.character.moves.dsmash
	var groups := {}
	for h in m.hitboxes:
		groups[int(h.group)] = h.active
	check("down smash comes round three times", groups.size() == 3, groups)
	for gap in [13.0, -13.0]:
		for target in CAST:
			versus(gap, target)
			check("down smash hits %s at %d" % [target, gap], swing(GROUND.dsmash) > 0 and signf(g.launch_velocity().x) == signf(gap), w.report)
			versus(gap, target)
			f._set_state("down", 0)
			f.state_frame = 5
			both(Pad.make(0, 0, A))
			check("...and so does his attack from the floor", f.state == "getup_attack" and until_hit() and signf(g.launch_velocity().x) == signf(gap), [f.state, w.report])
	for frame in [7, 17, 23]:
		var a := pose_at("dsmash", frame, "toe.L")
		var b := pose_at("dsmash", frame, "toe.R")
		check("on frame %d one leg is in front of him and the other behind" % frame, a.x * b.x < 0.0 and minf(absf(a.x), absf(b.x)) > 5.0, [a, b])


## Up smash is strongest right over his head.
func test_up_smash_sweetspot() -> void:
	for target in CAST:
		versus(0.0, target)
		g._leave_ground()
		g._set_state("fall", 0)
		g.a = g.a.duplicate()
		g.a.gravity = 0.0
		g.y = 21.0
		g.vy = 0.0
		both(GROUND.usmash)
		check("up smash: both hands catch %s overhead" % target, until_hit() and w.report.sweet and near(w.report.damage, 17.0), w.report)
		versus(12.0, target)
		check("...and beside him it is the weaker cut", swing(GROUND.usmash) > 0 and not w.report.sweet and near(w.report.damage, 14.0), w.report)


func test_long_kicks() -> void:
	for q in [["nair", Vector2(14, -4), 14.0, 9.0], ["bair", Vector2(-14, 0), 14.0, 11.0], ["uair", Vector2(0, 18), 13.0, 10.0]]:
		hover("halvard", q[0], q[1])
		check("%s is strongest as it comes out" % q[0], until_hit() and near(w.report.damage, q[2]), w.report)
		hover("halvard", q[0], Vector2(60, 0))
		while f.state_frame < 11:
			both()
		g.x = f.x + q[1].x
		g.y = f.y + q[1].y
		check("...and lingers weaker", until_hit(6) and near(w.report.damage, q[3]), w.report)


# --- In the air ---

func test_aerial_sides() -> void:
	for q in [["nair", Vector2(14, -4), 1], ["fair", Vector2(14, 0), 1], ["bair", Vector2(-14, 0), -1], ["uair", Vector2(0, 18), 0], ["dair", Vector2(1, -16), 0]]:
		for target in CAST:
			hover(target, q[0], q[1])
			var hit := until_hit()
			check("%s hits %s at %s" % [q[0], target, q[1]], hit and w.report.move == f.move.name, w.report)
			if hit and q[2] != 0:
				check("...and sends it away", signf(g.launch_velocity().x) == q[2], g.launch_velocity())


## Out of a short hop, against every size of target standing on the floor.
func test_aerials_reach_the_floor() -> void:
	for q in [["nair", 10.0, 0, 0], ["fair", 11.0, 1, 0], ["bair", -11.0, -1, 0], ["dair", 3.0, 0, -1]]:
		for target in CAST:
			versus(q[1], target)
			both(Pad.make(0, 0, Pad.JUMP_X), null, 2)
			while f.grounded:
				both()
			# He jumps higher than the rest, so he waits longer before he strikes.
			while f.vy > 0.0 or (f.y > 12.0 and q[0] != "dair"):
				both()
			var p = Pad.make(0, 0, A if q[0] == "nair" else 0)
			p.cx = q[2] * 80
			p.cy = q[3] * 80
			both(p)
			both(null, null, 30)
			check("a falling %s out of a short hop hits a standing %s" % [q[0], target], w.report.get("move", "") == f.character.moves[q[0]].name, w.report.get("move", "-"))


# --- Both sides ---

## Up tilt, up smash and up air guard him in front and behind alike.
func test_even_on_both_sides() -> void:
	for target in CAST:
		for spot in [["utilt", 0.0], ["usmash", 0.0], ["uair", 8.0], ["uair", 14.0]]:
			var far := {1: 0, -1: 0}
			for side in far:
				for gap in range(1, 28):
					if spot[0] == "uair":
						hover(target, "uair", Vector2(gap * side, spot[1]))
					else:
						versus(gap * side, target)
					g.facing = -side
					g.update_shapes()
					if (swing(GROUND[spot[0]]) > 0) if spot[0] in GROUND else until_hit(24):
						far[side] = gap
			check("%s on %s, %d up: reaches as far behind as in front" % [spot[0], target, spot[1]], far[1] >= (8 if spot[0] == "uair" else 11) and absi(far[1] - far[-1]) <= (3 if short_by(target) == 0.0 else 4), far)
	# The foot itself goes as far back as it comes forward, on the way over and on the way home.
	for turn in [[5, 10], [19, 24]]:
		var front := -INF
		var back := INF
		var top := 0.0
		for frame in range(turn[0], turn[1] + 1):
			var foot := pose_at("utilt", frame, "toe.R")
			front = maxf(front, foot.x)
			back = minf(back, foot.x)
			top = maxf(top, foot.y)
		check("up tilt, frames %s: the kick goes right over his head" % [turn], front > 7.0 and back < -4.5 and top > pose_at("utilt", 7, "skull").y + 3.0, [front, back, top])


# --- How he moves ---

## Eyes on the target from the first frame to the last hit, whichever way the body is turned.
func test_eyes_on_the_target() -> void:
	for id in ["jab", "ftilt", "utilt", "dtilt", "dash_attack", "usmash", "nair", "fair", "dair", "grab"]:
		var least := INF
		for frame in int(f.character.moves[id].hitboxes[-1].active[1]) + 1:
			least = minf(least, pose_at(id, frame, "snout").x - pose_at(id, frame, "skull").x)
		check("%s: he never looks away from the target" % id, least > 0.7, least)
	for frame in [9, 12, 14, 27, 28, 29, 30]:
		check("forward smash, frame %d: he looks where he kicks" % frame, pose_at("fsmash", frame, "snout").x > pose_at("fsmash", frame, "skull").x + 0.7)
	for frame in range(4, 13):
		check("back air, frame %d: he looks behind him, where he hits" % frame, pose_at("bair", frame, "snout").x < pose_at("bair", frame, "skull").x - 0.7)
	for frame in range(8, 20):
		check("up air, frame %d: upside down, both feet at the sky" % frame, pose_at("uair", frame, "skull").y < pose_at("uair", frame, "hips").y - 3.0 and pose_at("uair", frame, "toe.L").y > pose_at("uair", frame, "hips").y + 6.0)


## Whole body, not just an arm or a leg: how far the hips and head travel from the wind-up to the blow.
func test_whole_body() -> void:
	for id in GROUND.keys() + ["dash_attack"] + AERIALS:
		var first: int = f.character.moves[id].hitboxes[0].active[0]
		var most := 0.0
		for part in ["hips", "skull"]:
			for frame in first:
				most = maxf(most, pose_at(id, frame, part).distance_to(pose_at(id, first, part)))
		check("%s: his body goes with it" % id, most > 2.5, most)


## The claws are the longest thing about him whenever he uses them.
func test_claws() -> void:
	for q in [["fair", 5, 7], ["dash_attack", 6, 8]]:
		for frame in range(q[1], q[2] + 1):
			var hips := pose_at(q[0], frame, "hips")
			check("%s, frame %d: the claws reach past the hand" % [q[0], frame], pose_at(q[0], frame, "claw.R").distance_to(hips) > pose_at(q[0], frame, "hand.R").distance_to(hips) + 1.0)
