extends "res://tests/moveset_base.gd"
## Talon's moves: reach, both sides, the eagle strike, the one-two and how he moves. Run:
##   Godot --headless --path . --script res://tests/run_talon_tests.gd


func _init() -> void:
	who = "talon"
	# Gloves and boots, not a sword.
	clear_by = 5.5
	# What they do beyond hitting is looked after by run_talon_specials_tests.gd.
	specials = ["nspecial", "sspecial", "sspecial_hit", "sspecial_spike", "uspecial", "uspecial_throw", "dspecial", "dspecial_land"]


# --- Reach ---

## The furthest gap at which each ground attack of this fighter hits, and whether anything closer is missed.
func reach_of(name: String, id: String, target: String) -> Array:
	who = name
	var hits := []
	for gap in range(3, 36):
		versus(gap, target)
		if swing(GROUND[id]) > 0:
			hits.append(gap)
	who = "talon"
	return hits


func test_reach() -> void:
	for id in GROUND:
		for target in CAST:
			var hits := reach_of("talon", id, target)
			check("%s on %s: no holes in its reach" % [id, target], hits.size() > 0 and hits[-1] - hits[0] + 1 == hits.size() and hits[0] <= 4, hits)
			if id != "usmash":
				check("...reaches as far as a long arm should", hits[-1] >= 15 and hits[-1] <= 25, hits[-1])


## Longer arms than Flak, but no sword.
func test_reach_between_the_others() -> void:
	for id in ["jab", "ftilt", "utilt", "dtilt", "fsmash", "dsmash"]:
		var mine: int = reach_of("talon", id, "talon")[-1]
		var flak: int = reach_of("flak", id, "talon")[-1]
		var sword: int = reach_of("halvard", id, "talon")[-1]
		check("%s reaches at least as far as Flak's, and less far than the sword" % id, mine >= flak and mine < sword, [flak, mine, sword])


func test_dash_attack() -> void:
	for target in CAST:
		for gap in [35.0, 50.0]:
			versus(gap, target)
			both(Pad.make(1, 0), null, 9)
			both(Pad.make(1, 0, A))
			var hit: bool = f.move_id == "dash_attack" and until_hit() and w.report.move == f.move.name
			check("dash attack from %d hits %s" % [gap, target], hit, [f.label(), w.report])
			check("...and carries it ahead of him", hit and g.launch_velocity().x > 0.5)


# --- What makes him the heavy ---

func test_heavier_and_slower_than_flak() -> void:
	var flak: Dictionary = GameData.load_character("flak").moves
	var mine: Dictionary = f.character.moves
	for id in ["fsmash", "ftilt", "jab"]:
		check("%s comes out later than Flak's" % id, mine[id].hitboxes[0].active[0] > flak[id].hitboxes[0].active[0], [mine[id].hitboxes[0].active[0], flak[id].hitboxes[0].active[0]])
		check("...and hurts more", mine[id].hitboxes[0].damage > flak[id].hitboxes[0].damage, [mine[id].hitboxes[0].damage, flak[id].hitboxes[0].damage])
	var left := []
	for box in [6, 0]:
		versus(12.0)
		g._set_state("shield", 0)
		g.shield_lasts = true
		for h in f.character.moves.fsmash.hitboxes:
			h.shield_damage = box
		both(GROUND.fsmash, Pad.make(0, 0, S))
		both(null, Pad.make(0, 0, S), 25)
		left.append(g.shield_hp)
	check("the door breaker takes more out of a shield than its damage alone", mine.fsmash.hitboxes[0].shield_damage == 6 and left[0] < left[1] - 3.0, left)


func test_eagle_strike() -> void:
	for target in CAST:
		hover(target, "fair", Vector2(15, 0), 60.0)
		check("forward air: both heels catch %s at their full stretch" % target, until_hit() and w.report.sweet and near(w.report.damage, 17.0), w.report)
		var strong: float = w.report.knockback
		hover(target, "fair", Vector2(40, 0), 60.0)
		while f.state_frame < 14:
			both()
		g.x = f.x + 14.0
		check("...late, they only nudge it", until_hit() and not w.report.sweet and near(w.report.damage, 8.0) and w.report.knockback < strong * 0.6, w.report)


# --- In the air ---

func test_aerial_sides() -> void:
	for q in [["nair", Vector2(14, 0), 1], ["fair", Vector2(14, 0), 1], ["bair", Vector2(-14, 0), -1], ["uair", Vector2(0, 18), 0], ["dair", Vector2(2, -16), 0]]:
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
			while f.vy > 0.0:
				both()
			var p = Pad.make(0, 0, A if q[0] == "nair" else 0)
			p.cx = q[2] * 80
			p.cy = q[3] * 80
			both(p)
			both(null, null, 30)
			check("a falling %s out of a short hop hits a standing %s" % [q[0], target], w.report.get("move", "") == f.character.moves[q[0]].name, w.report.get("move", "-"))


## On the way down from a short hop. Down there only one fist reaches a short one, but level with him both do.
func test_one_two() -> void:
	for target in CAST.filter(func(id): return short_by(id) > 0.0):
		for x in [4.0, 6.0]:
			hover(target, "nair", Vector2(x, -4))
			both(null, null, 40)
			check("neutral air on %s in the air, %d away: the left sets up the right" % [target, x], w.report.get("hits", 0) == 2 and w.report.combo, w.report)
	for target in CAST.filter(func(id): return short_by(id) == 0.0):
		for pc in [0.0, 120.0]:
			var got := []
			for gap in [6.0, 10.0, 14.0]:
				versus(gap, target)
				g.percent = pc
				both(Pad.make(0, 0, Pad.JUMP_X), null, 2)
				while f.grounded:
					both()
				both(null, null, 17)
				both(Pad.make(0, 0, A))
				both(null, null, 40)
				got.append(w.report.get("hits", 0) == 2 and w.report.combo)
			check("neutral air on %s at %d%%: the left sets up the right" % [target, pc], not false in got, got)


func test_hammer_dive() -> void:
	for target in CAST:
		hover(target, "dair", Vector2(3, -20), 40.0)
		check("down air drives %s straight down" % target, until_hit() and g.launch_velocity().y < -1.0 and absf(g.launch_velocity().x) < 0.5, w.report)
		check("...as a meteor, which can be canceled", f.move.get("meteor_cancel", false))


# --- Both sides ---

## Up tilt, up smash and up air guard him in front and behind alike.
func test_even_on_both_sides() -> void:
	for frame in range(6, 12):
		var ahead := pose_at("utilt", frame, "hand.L")
		var back := pose_at("utilt", frame, "hand.R")
		check("up tilt, frame %d: one fist is as far behind him as the other is in front" % frame, absf(ahead.x + back.x) < 1.5 and absf(ahead.y - back.y) < 1.5, [ahead, back])
	check("...and they meet over his head", pose_at("utilt", 11, "hand.L").distance_to(pose_at("utilt", 11, "hand.R")) < 3.0 and pose_at("utilt", 11, "hand.L").y > pose_at("utilt", 11, "skull").y + 4.0)
	for target in CAST:
		for spot in [["utilt", 0.0], ["usmash", 0.0], ["uair", 6.0], ["uair", 14.0]]:
			var far := {1: 0, -1: 0}
			for side in far:
				for gap in range(5, 28):
					if spot[0] == "uair":
						hover(target, "uair", Vector2(gap * side, spot[1]))
					else:
						versus(gap * side, target)
					g.facing = -side
					g.update_shapes()
					if (swing(GROUND[spot[0]]) > 0) if spot[0] in GROUND else until_hit(20):
						far[side] = gap
			check("%s on %s, %d up: reaches as far behind as in front" % [spot[0], target, spot[1]], far[1] >= 11 and absi(far[1] - far[-1]) <= 3, far)


func test_two_sided_moves() -> void:
	for gap in [13.0, -13.0]:
		for target in CAST:
			versus(gap, target)
			check("down smash hits %s at %d" % [target, gap], swing(GROUND.dsmash) > 0 and signf(g.launch_velocity().x) == signf(gap), w.report)
			versus(gap, target)
			f._set_state("down", 0)
			f.state_frame = 5
			both(Pad.make(0, 0, A))
			check("...and so does his attack from the floor", f.state == "getup_attack" and until_hit() and signf(g.launch_velocity().x) == signf(gap), [f.state, w.report])


# --- How he moves ---

## Eyes on the target from the first frame to the last hit, whichever way the body is turned.
func test_eyes_on_the_target() -> void:
	for id in ["jab", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "dsmash", "nair", "fair", "grab"]:
		var least := INF
		for frame in int(f.character.moves[id].hitboxes[-1].active[1]) + 1:
			least = minf(least, pose_at(id, frame, "snout").x - pose_at(id, frame, "skull").x)
		check("%s: he never looks away from the target" % id, least > 0.7, least)
	for frame in range(7, 11):
		check("back air, frame %d: he looks behind him, where he hits" % frame, pose_at("bair", frame, "snout").x < pose_at("bair", frame, "skull").x - 0.7)


## Whole body, not just an arm: how far the hips and head travel from the wind-up to the blow.
func test_whole_body() -> void:
	for id in GROUND.keys() + ["dash_attack"] + AERIALS:
		var first: int = f.character.moves[id].hitboxes[0].active[0]
		var most := 0.0
		for part in ["hips", "skull"]:
			for frame in first:
				most = maxf(most, pose_at(id, frame, part).distance_to(pose_at(id, first, part)))
		check("%s: his body goes with it" % id, most > 2.5, most)
