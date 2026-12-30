extends "res://tests/moveset_base.gd"
## Halvard's moves: reach, the sweetspot at the tip of the sword, and how he swings it. Run:
##   Godot --headless --path . --script res://tests/run_halvard_tests.gd


func _init() -> void:
	who = "halvard"
	# What they do beyond hitting is looked after by run_halvard_specials_tests.gd.
	specials = ["nspecial", "nspecial_cut", "sspecial", "sspecial_2", "sspecial_2_up", "sspecial_3", "sspecial_3_up", "sspecial_3_down",
		"sspecial_4", "sspecial_4_up", "sspecial_4_down", "uspecial", "dspecial", "dspecial_hit"]


# --- Reach and the tip ---

## From touching to the end of the sword there is no gap where a swing passes a standing target by,
## and the far end of the reach belongs to the tip.
func test_reach() -> void:
	for id in GROUND:
		for target in CAST:
			var hits := []
			var tips := []
			for gap in range(3, 36):
				versus(gap, target)
				if swing(GROUND[id]) > 0:
					hits.append(gap)
					if w.report.sweet:
						tips.append(gap)
			check("%s on %s: no holes in its reach" % [id, target], hits.size() > 0 and hits[-1] - hits[0] + 1 == hits.size() and hits[0] <= 4, hits)
			if id == "usmash":
				check("...the up smash reaches in front of him too", hits[-1] >= 9, hits)
				continue
			check("...reaches as far as a sword should", hits[-1] >= 17 and hits[-1] <= 30, hits[-1])
			# Yuzu stands low with both arms spread, so the rising up tilt meets a hand of his a little sooner.
			# Flak's open palm, held out ahead of him, does the same.
			# Bruno is tall, and holds both hands far out in front of him, where the blade of the forward smash comes down first.
			var least := 1 if target == "bruno" and id == "fsmash" else 2
			var most := 16 if target in ["yuzu", "bruno", "trotter"] and id == "utilt" else (14 if target == "yuzu" or (target == "flak" and id == "utilt") else 12)
			check("...the tip of %s on %s is at the far end only" % [id, target], tips.size() >= least and tips[-1] == hits[-1] and tips[0] >= 9 and tips.size() <= most, tips)


func test_reaches_further_than_flak() -> void:
	for id in GROUND:
		if id == "usmash":
			continue
		var far := {}
		for name in ["flak", "halvard"]:
			who = name
			far[name] = 0
			for gap in range(3, 36):
				versus(gap, "talon")
				if swing(GROUND[id]) > 0:
					far[name] = gap
		who = "halvard"
		check("%s reaches further than Flak's" % id, far.halvard > far.flak, far)


func test_tip_is_the_strong_part() -> void:
	for id in f.character.moves:
		var groups := {}
		for h in f.character.moves[id].hitboxes:
			if h.has("sweet"):
				check("%s: the sweetspot is the tip of the sword" % id, h.at == "tip", h.at)
				groups[h.group] = h
		for h in f.character.moves[id].hitboxes:
			if groups.has(h.group) and not h.has("sweet"):
				var tip: Dictionary = groups[h.group]
				check("%s: box %d is weaker and comes after the tip" % [id, h.id], h.damage < tip.damage and h.id > tip.id, h)
	versus(12.0, "talon")
	swing(GROUND.fsmash)
	var close: Dictionary = w.report
	versus(25.0, "talon")
	swing(GROUND.fsmash)
	check("forward smash: 15 up close, 20 with the tip", near(close.damage, 15.0) and not close.sweet and near(w.report.damage, 20.0) and w.report.sweet, [close.damage, w.report.damage])
	check("...and the tip launches much harder", w.report.knockback > close.knockback * 1.2, [close.knockback, w.report.knockback])


# --- In the air ---


func test_aerial_sides() -> void:
	for q in [["fair", Vector2(16, 0), 1], ["bair", Vector2(-16, 0), -1], ["uair", Vector2(0, 20), 0], ["dair", Vector2(0, -18), 0], ["nair", Vector2(14, 0), 1], ["nair", Vector2(-14, 0), -1]]:
		for target in CAST:
			# A short one is also narrower: 2 less from beside him.
			var at: Vector2 = q[1] - Vector2(2.0 * signf(q[1].x) if short_by(target) > 0.0 else 0.0, 0.0)
			hover(target, q[0], at)
			var hit := until_hit()
			check("%s hits %s at %s" % [q[0], target, at], hit and w.report.move == f.move.name, w.report)
			if hit and q[2] != 0:
				check("...and sends it away", signf(g.launch_velocity().x) == q[2], g.launch_velocity())


## Out of a short hop, at every distance the first cut reaches.
func test_neutral_air_links() -> void:
	for target in CAST:
		for pc in [0.0, 120.0]:
			var got := []
			for gap in [6.0, 10.0, 14.0]:
				versus(gap, target)
				g.percent = pc
				both(Pad.make(0, 0, Pad.JUMP_X), null, 2)
				while f.grounded:
					both()
				both(Pad.make(0, 0, A))
				both(null, null, 40)
				# On his way up he passes over the head of a short one right in front of him.
				if short_by(target) == 0.0 or not w.report.is_empty():
					got.append(w.report.get("hits", 0) == 2 and w.report.combo)
			check("neutral air on %s at %d%%: both cuts connect" % [target, pc], got.size() >= 2 and not false in got, got)


func test_down_air_spikes() -> void:
	for target in CAST:
		hover(target, "dair", Vector2(3, -22), 40.0)
		check("the point of the down air drives %s straight down" % target, until_hit() and w.report.sweet and g.launch_velocity().y < -1.0 and absf(g.launch_velocity().x) < 0.5, w.report)
		check("...and it cannot be canceled like a meteor", not f.move.get("meteor_cancel", false))
		hover(target, "dair", Vector2(3, 3), 40.0)
		check("...but next to him the blade sends up and away", until_hit() and not w.report.sweet and g.launch_velocity().y > 0.5, w.report)


## The look of the swings, as far as it can be measured.
func test_how_he_swings() -> void:
	var moves: Dictionary = f.character.moves
	for frame in range(moves.bair.hitboxes[0].active[0], moves.bair.hitboxes[0].active[1] + 1):
		check("back air, frame %d: he looks behind him, where he swings" % frame, pose_at("bair", frame, "snout").x < pose_at("bair", frame, "skull").x - 1.0)
	for h in [moves.nair.hitboxes[0], moves.nair.hitboxes[3]]:
		for frame in range(h.active[0], h.active[1] + 1):
			check("neutral air, frame %d: his body tilts forward" % frame, pose_at("nair", frame, "skull").x - pose_at("nair", frame, "hips").x > 2.5)
	var first := pose_at("dair", moves.dair.hitboxes[0].active[0], "tip")
	var last := pose_at("dair", moves.dair.hitboxes[0].active[1], "tip")
	var low := 0.0
	for frame in range(moves.dair.hitboxes[0].active[0], moves.dair.hitboxes[0].active[1] + 1):
		low = minf(low, pose_at("dair", frame, "tip").y)
	check("down air swipes from up in front, down under him, to behind", first.x > 12.0 and first.y > 12.0 and low < -8.0 and last.x < 0.0, [first, low, last])
	for id in ["jab", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair"]:
		var way := 0.0
		var h: Dictionary = moves[id].hitboxes[0]
		for frame in range(h.active[0] - 1, h.active[1]):
			way += pose_at(id, frame, "tip").distance_to(pose_at(id, frame + 1, "tip"))
		# The two low sweeps go round him, and only part of that shows from the side.
		check("%s is a wide cut, not a poke" % id, way > (7.0 if id in ["dtilt", "dsmash"] else 14.0), way)
	# Even in a wind-up with his back turned. Up air is a flip, back air looks behind, the spins go all the way round.
	for id in ["jab", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "fair", "grab"]:
		var least := INF
		for frame in int(moves[id].hitboxes[0].active[1]) + 1:
			least = minf(least, pose_at(id, frame, "snout").x - pose_at(id, frame, "skull").x)
		check("%s: he keeps his eyes on the target until the last hitting frame" % id, least > 1.2, least)

## Up tilt and up air guard him in front and behind alike: same reach, same height, same time on each side, and all of him in it.
func test_even_on_both_sides() -> void:
	for id in ["utilt", "uair"]:
		var active: Array = f.character.moves[id].hitboxes[0].active
		var middle: int = (active[0] + active[1]) / 2
		for step in middle - active[0] + 1:
			var ahead := pose_at(id, middle - step, "tip")
			var back := pose_at(id, middle + step, "tip")
			check("%s: %d frames either side of the top, the sword is as far behind him as in front" % [id, step], absf(ahead.x + back.x) < 3.0 and absf(ahead.y - back.y) < 2.0, [ahead, back])
	for target in CAST:
		for spot in [["utilt", 0.0], ["uair", 0.0], ["uair", 12.0], ["uair", 20.0]]:
			var far := {1: 0, -1: 0}
			for side in far:
				for gap in range(8, 32):
					if spot[0] == "uair":
						hover(target, "uair", Vector2(gap * side, spot[1]))
					else:
						versus(gap * side, target)
					g.facing = -side
					g.update_shapes()
					if (swing(GROUND.utilt) > 0) if spot[0] == "utilt" else until_hit(20):
						far[side] = gap
			check("%s on %s, %d up: reaches as far behind as in front" % [spot[0], target, spot[1]], far[1] >= 15 and absi(far[1] - far[-1]) <= 2, far)
	check("up tilt: he comes up from a crouch with all of him", pose_at("utilt", 9, "hips").y - pose_at("utilt", 3, "hips").y > 4.0 and pose_at("utilt", 9, "skull").y - pose_at("utilt", 3, "skull").y > 5.0)
	check("up air: he goes over backward after the sword", pose_at("uair", 9, "skull").y < pose_at("uair", 9, "hips").y and pose_at("uair", 5, "skull").y > pose_at("uair", 5, "hips").y + 4.0)


func test_two_sided_moves() -> void:
	for gap in [15.0, -15.0]:
		versus(gap, "talon")
		check("down smash hits at %d" % gap, swing(GROUND.dsmash) > 0 and signf(g.launch_velocity().x) == signf(gap), w.report)
		versus(gap, "talon")
		f._set_state("down", 0)
		f.state_frame = 5
		both(Pad.make(0, 0, A))
		check("attack from the floor is his getup attack", f.state == "getup_attack", f.state)
		check("...which cuts at %d" % gap, until_hit() and signf(g.launch_velocity().x) == signf(gap), w.report)
