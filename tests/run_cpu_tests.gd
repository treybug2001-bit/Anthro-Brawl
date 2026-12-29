extends "res://tests/base.gd"
## The computer player: it plays whole matches, gets better with its level, comes back to the stage, and never
## breaks a rule. Run with "-- 1/4" to "-- 4/4" side by side.

const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const LONGEST := 8 * 60 * 60 + 5000


## A whole match between two of them. Returns the match, and leaves the fighters in f and g.
func play(one: String, level_one: int, two: String, level_two: int, seed_ := 3):
	fresh()
	var d = GameData.new()
	d.load_all()
	w = World.new(d)
	f = w.add_fighter(GameData.load_character(one))
	var g = w.add_fighter(GameData.load_character(two))
	w.versus = Versus.new(w, d.rules)
	var minds := [Cpu.new(0, level_one, seed_), Cpu.new(1, level_two, seed_ + 50)]
	var worst := 0
	while w.versus.phase != "over" and w.frame < LONGEST:
		w.step([minds[0].think(w), minds[1].think(w)])
		if not is_finite(f.x) or not is_finite(g.x):
			worst += 1
	check("%s and %s break no rules" % [one, two], f.errors.is_empty() and g.errors.is_empty() and worst == 0, f.errors + g.errors)
	return w.versus


func test_level_nine_beats_level_one() -> void:
	for pair in [["flak", "halvard"], ["yuzu", "talon"]]:
		var v = play(pair[0], 9, pair[1], 1)
		check("level 9 beats level 1 with %s" % pair[0], v.winner == 0, v.stocks)


func test_the_other_way_round_too() -> void:
	for pair in [["talon", "flak"], ["yuzu", "halvard"]]:
		var v = play(pair[0], 1, pair[1], 9)
		check("level 9 beats level 1 with %s" % pair[1], v.winner == 1, v.stocks)
		check("and loses at most one stock on the way", v.stocks[1] >= 2, v.stocks)


func test_even_matches_are_real_ones() -> void:
	for pair in [["flak", "talon"], ["halvard", "yuzu"]]:
		var v = play(pair[0], 5, pair[1], 5)
		check("%s and %s settle it before time runs out" % pair, v.ended_by == "stocks", v.ended_by)
		check("both deal real damage", v.tally[0].dealt > 40.0 and v.tally[1].dealt > 40.0, [v.tally[0].dealt, v.tally[1].dealt])
		check("mostly by knockouts, not by falling off", v.tally[0].selfs + v.tally[1].selfs <= 2, v.tally)


func test_same_seed_same_match() -> void:
	var ends := []
	for i in 2:
		play("yuzu", 7, "yuzu", 7, 21)
		ends.append(w.state_hash())
	check("the same seeds play the same match again", ends[0] == ends[1], ends)


## Thrown off with his jump still left, he should nearly always make it back.
func test_comes_back() -> void:
	for id in ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]:
		var back := 0
		var tries := 10
		for n in tries:
			fresh()
			var d = GameData.new()
			d.load_all()
			w = World.new(d)
			f = w.add_fighter(GameData.load_character(id))
			var g = w.add_fighter(GameData.load_character("flak"))
			g.x = 0.0
			g._stand_on(0)
			g._set_state("wait", 0)
			f._leave_ground()
			f._set_state("fall", 0)
			f.x = (95.0 + n * 3.0) * (1 if n % 2 else -1)
			f.y = 6.0 - n * 2.0
			var mind = Cpu.new(0, 7, n)
			var out := false
			for i in 400:
				w.step([mind.think(w), Pad.new()])
				out = out or w.events.any(func(e): return e.type == "ko" and e.victim == 0)
				if out or f.ledge >= 0 or f.grounded:
					break
			back += int(not out and (f.ledge >= 0 or f.grounded))
		check("%s makes it back from off the stage" % id, back >= (7 if f.character.moves.has("uspecial") else 5), "%d of %d" % [back, tries])


## A leaping kick at somebody by the edge would take him over it, and he could not stop.
func test_does_not_leap_off() -> void:
	var leaps := 0
	var off := 0
	for n in 24:
		fresh()
		var d = GameData.new()
		d.load_all()
		w = World.new(d)
		f = w.add_fighter(GameData.load_character("yuzu"))
		var g = w.add_fighter(GameData.load_character("flak"))
		var side := 1 if n % 2 else -1
		f.x = (n - 12.0) * 2.0 * side
		f._stand_on(0)
		f._set_state("wait", 0)
		g.x = (30.0 + n) * side
		g._stand_on(0)
		g._set_state("wait", 0)
		var mind = Cpu.new(0, 9, 700 + n)
		var before := ""
		var from_ground := false
		for i in 240:
			var stood: bool = f.grounded
			w.step([mind.think(w), Pad.new()])
			if f.move_id == "dspecial" and before != "dspecial":
				from_ground = stood
				leaps += int(stood)
			if from_ground and f.move_id.begins_with("dspecial") and absf(f.x) > w.surfaces[0].right:
				off += 1
				break
			before = f.move_id
	check("he leaps at somebody now and then, but never over the edge", leaps > 0 and off == 0, [leaps, off])
