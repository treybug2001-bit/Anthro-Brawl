extends "res://tests/base.gd"
## Random play: replays exactly, breaks no rules, reaches every state. Run:
##   Godot --headless --path . --script res://tests/run_random_tests.gd [-- flak|halvard|talon|yuzu|bruno|trotter]


## Moments random play hardly ever finds: [state, place, launch, stick and buttons to hold].
const SCENES := {
	441: ["launched", Vector2(-76, -14), Vector2(2, 0), Vector2.ZERO, S],
	541: ["launched", Vector2(76, -14), Vector2(-2, 0), Vector2(0, 1), S],
	641: ["launched", Vector2(0, -50), Vector2(0, 3), Vector2.ZERO, S],
	741: ["launched", Vector2(0, 5), Vector2(0, -1), Vector2(-1, 0), S],
	841: ["down", Vector2(0, 0), Vector2.ZERO, Vector2(0, 1), S],
	941: ["down", Vector2(0, 0), Vector2.ZERO, Vector2.ZERO, Pad.ATTACK],
}


## Random pads for a minute of play, run twice. Also a broad fuzz of the state
## machine: no illegal transitions, NaNs, or positions inside the stage.
func test_determinism_and_fuzz() -> void:
	var rivals := OS.get_cmdline_user_args()
	if rivals.is_empty():
		rivals = ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
	for rival in rivals:
		_fuzz_against(rival)


func _fuzz_against(rival: String) -> void:
	var hashes: Array = []
	var ok := true
	var seen := {}
	var moves_seen := {}
	var most_needles := 0
	# The same seed twice has to replay exactly. More seeds follow only until every state was seen.
	for seed_ in [12345, 12345, 1, 2, 3, 4]:
		if hashes.size() >= 2 and (rival != "flak" or _missing(seen).is_empty()):
			break
		fresh()
		var g = w.add_fighter(GameData.load_character(rival))
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		var pads := [Pad.new(), Pad.new()]
		var log := []
		for i in 20000:
			for k in 2:
				if rng.randf() < 0.12:
					var ang := rng.randf() * TAU
					var mag: float = [0.0, 0.5, 1.0, 1.0][rng.randi() % 4]
					pads[k] = Pad.make(cos(ang) * mag, sin(ang) * mag, 0)
					if rng.randf() < 0.4:
						pads[k] = Pad.make([-1.0, 1.0][rng.randi() % 2], 0.0, 0)
					if rng.randf() < 0.35:
						pads[k].buttons |= J
					if rng.randf() < 0.2:
						pads[k].buttons |= S
					if rng.randf() < 0.3:
						pads[k].buttons |= Pad.ATTACK
					if rng.randf() < 0.15:
						pads[k] = Pad.make(0.0, -1.0, Pad.SPECIAL)
						if k == 1 and g.character.moves.has("nspecial"):
							# All four of his specials, held for as long as the pad stays the same.
							var way: Vector2 = [Vector2(0, -1), Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0.7, 0.7)][rng.randi() % 6]
							pads[k] = Pad.make(way.x, way.y, Pad.SPECIAL)
					if rng.randf() < 0.12:
						pads[k].buttons |= Pad.GRAB
					if rng.randf() < 0.05:
						pads[k].cx = [-80, 80][rng.randi() % 2]
			if i % 1000 >= 98 and i % 1000 <= 100:
				pads = [Pad.new(), Pad.new()]
			if i % 200 == 100:
				# Side by side on the ground, so attacks meet.
				for q in [f, g]:
					q.respawn()
					q.x = -7.0 if q == f else 7.0
					q.facing = 1 if q == f else -1
					q._stand_on(0)
					q._set_state("wait", 0)
			if i % 1000 == 101:
				# The same smash from both sides, to be sure of a clash now and then.
				pads = [Pad.make(1, 0, Pad.ATTACK), Pad.make(-1, 0, Pad.ATTACK)]
			if i % 1000 >= 301 and i % 1000 <= 340:
				# A run that ends in a skid and turns around, now and then.
				var t: int = i % 1000 - 301
				pads = [Pad.make(1.0 if t < 26 else 0.0 if t < 30 else -1.0, 0), Pad.new()]
			if i % 1000 == 341:
				# Worn down shields now and then, so that one breaks.
				f.shield_hp = 1.0
				g.shield_hp = 1.0
			if i % 1000 == 141:
				# A drop through a platform.
				g.respawn()
				g.x = -40.0
				g._stand_on(1)
				g._set_state("wait", 0)
			if i % 1000 >= 141 and i % 1000 <= 150:
				pads[1] = Pad.new() if i % 1000 == 141 else Pad.make(0, -1)
			if i % 1000 == 901:
				# Two grabs at once, which push both back.
				f.x = -4.0
				g.x = 4.0
			if i % 1000 >= 901 and i % 1000 <= 910:
				pads = [Pad.make(0, 0, Pad.GRAB), Pad.make(0, 0, Pad.GRAB)] if i % 1000 == 901 else [Pad.new(), Pad.new()]
			if i % 1000 == 601:
				# Launched high up now and then, so the stun can run out before the landing.
				g.respawn()
				g.x = 0.0
				g.y = 70.0
				g._leave_ground()
				g._set_state("launched", 0)
				g.hitstun = 10
			if i % 1000 >= 210 and i % 1000 < 298 and not g.lift().is_empty():
				# Somebody is taken hold of and lifted, and each time something else is done with him.
				pads = _carry_scene(g, i % 1000 - 210, i / 1000 % 4)
			for at in SCENES:
				if i % 1000 == at:
					_set_scene(g, SCENES[at])
					pads[1] = Pad.new()
				elif i % 1000 > at and i % 1000 < at + 12:
					pads[1] = Pad.make(SCENES[at][3].x, SCENES[at][3].y, SCENES[at][4])
			if i % 200 == 0 and f.ledge < 0:
				# Random play rarely recovers, so start some stretches at the ledge.
				f.respawn()
				f.x = 73.0
				f.y = 0.0
				f.facing = -1
			w.step(pads)
			seen[f.state] = true
			seen[g.state] = true
			moves_seen[g.move_id] = true
			most_needles = maxi(most_needles, w.projectiles.list.size())
			for q in [f, g]:
				if not is_finite(q.x) or not is_finite(q.y) or (absf(q.x) < 66.0 and q.y < -0.001 and q.y > -26.0 and q.ledge < 0 and q.held_by < 0):
					ok = false
			log.append(w.state_hash())
		hashes.append(hash(log))
		rule_errors.append_array(g.errors)
	check("20000 random frames replay identically with " + rival, hashes[0] == hashes[1], hashes)
	check("nobody ends up inside the stage", ok)
	if g_moves(rival).has("nspecial"):
		# Some only follow from others at the right moment. The tests of each fighter's specials look after those.
		var rare := ["dspecial_bounce", "dspecial_kick2", "dspecial_bounce2", "dspecial_hit", "dspecial_land", "dspecial_drop", "uspecial_throw"]
		var unused: Array = g_moves(rival).keys().filter(func(id): return id.contains("special") and not id in rare and not id.begins_with("sspecial_") and not moves_seen.has(id))
		check("random play uses every special of %s" % rival, unused.is_empty(), unused)
		var throws: bool = g_moves(rival).values().any(func(m): return m.has("needles") or m.has("shots"))
		check("...and something is thrown, if he has anything to throw", (most_needles > 0) == throws and most_needles < 20, most_needles)
	if rival == "talon":
		check("random play reaches the throw in the air", seen.has("air_throw"))
	if rival == "bruno":
		var unseen: Array = w.data.states.keys().filter(func(s): return (s.begins_with("carr")) and not seen.has(s))
		check("random play reaches all of the carry", unseen.is_empty(), unseen)
	if rival != "flak":
		return
	check("random play reaches every state", _missing(seen).is_empty(), _missing(seen))


## Walk and stop, jump and throw up there, jump and land again, or walk off the edge.
func _carry_scene(g, t: int, which: int) -> Array:
	if t == 0:
		for q in [f, g]:
			q.respawn()
			q.x = (52.0 if which == 3 else 0.0) + (8.0 if q == f else 0.0)
			q.facing = -1 if q == f else 1
			q._stand_on(0)
			q._set_state("wait", 0)
	var pad = Pad.new()
	if t == 0:
		pad = Pad.make(0, 0, Pad.GRAB)
	elif t >= 14 and t < 20 or t >= 44 and (t < 60 and which == 0 or t < 80 and which == 3):
		pad = Pad.make(1, 0)
	elif t == 44:
		pad = Pad.make(0, 0, J)
	elif t == 58 and which == 1:
		pad = Pad.make(1, 0, Pad.ATTACK)
	return [Pad.new(), pad]


func g_moves(id: String) -> Dictionary:
	return GameData.load_character(id).moves


## The two states between stocks only come up in matches, which run_match_tests.gd looks after, only Talon throws in the air, and only Bruno carries people about.
func _missing(seen: Dictionary) -> Array:
	return w.data.states.keys().filter(func(s): return not seen.has(s) and s != "air_throw" and not s.begins_with("carr") and not w.data.states[s].get("out_of_play", false))


func _set_scene(g, scene: Array) -> void:
	g.respawn()
	g.facing = 1
	g.x = scene[1].x
	g.y = scene[1].y
	if scene[0] == "down":
		g._stand_on(0)
	g.kx = scene[2].x
	g.ky = scene[2].y
	g._set_state(scene[0], 0)
	g.hitstun = 30
