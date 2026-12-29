extends "res://tests/crowd_base.gd"
## Team battles: marks, whom an attack reaches with and without team damage, how a team goes out, places, ties, and
## computers that fight side by side.

const Combat := preload("res://sim/combat.gd")
const SPLIT := [0, 1, 0, 1]
const TEAM_HIT := {"team_damage": true}


# --- The match ---

func test_marks() -> void:
	for stage in ["airstrip", "springs", "rooftop"]:
		for sides in [[0, 1], [1, 0], [0, 1, 1], [1, 0, 1], [0, 0, 1], SPLIT, [0, 0, 1, 1], [1, 1, 1, 0]]:
			start(IDS.slice(0, sides.size()), {}, stage, false, sides)
			var name := "%s %s" % [stage, sides]
			var red := all.filter(func(q): return sides[q.index] == 0)
			var blue := all.filter(func(q): return sides[q.index] == 1)
			check("%s: red stands on the left and blue on the right" % name, red.all(func(p): return blue.all(func(q): return q.x - p.x >= 30.0)), all.map(func(q): return q.x))
			check("...all on the main floor, face to face", all.all(func(q): return q.grounded and q.surface == 0 and q.facing == (1 if sides[q.index] == 0 else -1)), all.map(func(q): return q.facing))
			var gaps := all.map(func(q): return all.filter(func(k): return k != q).map(func(k): return absf(k.x - q.x)).min())
			check("...with room between them", gaps.min() >= 30.0, gaps)


func test_everyone_for_himself_has_no_mates() -> void:
	start(IDS)
	check("without teams everybody can hurt everybody", range(4).all(func(i): return range(4).all(func(k): return v.can_hurt(i, k) == (i != k) and not v.are_mates(i, k))))
	start(IDS, {"teams": true, "team_damage": true}, "airstrip", true, SPLIT)
	check("with teams there are mates", v.are_mates(0, 2) and v.are_mates(1, 3) and not v.are_mates(0, 1) and not v.are_mates(0, 0))
	check("...who can be hurt if the rules say so", v.can_hurt(0, 2) and v.can_hurt(0, 1) and not v.can_hurt(0, 0))
	start(IDS, {}, "airstrip", true, SPLIT)
	check("...and else not", not v.can_hurt(0, 2) and v.can_hurt(0, 1) and not v.can_hurt(0, 0))


func test_a_team_goes_out_together() -> void:
	start(IDS, {"stocks": 1}, "airstrip", true, SPLIT)
	check("with all of them left no knockout decides it", range(4).all(func(i): return not v.on_last_stock(i)))
	throw_out([all[0]])
	check("one is out, and his team fights on", v.phase == "play" and v.is_beaten(0) and v.places == [0, 0, 0, 0] and v.still_in() == [1, 2, 3], [v.phase, v.places, v.still_in()])
	check("it says so, once", w.events.filter(func(e): return e.type == "beaten").map(func(e): return [e.fighter, e.place]) == [[0, 0]], w.events)
	run()
	check("...and not again", not seen("beaten"))
	check("now his mate is all they have", v.on_last_stock(2) and not v.on_last_stock(1) and not v.on_last_stock(3))
	run(300)
	check("he does not come back", all[0].state == "gone")
	throw_out([all[1]])
	check("one against one", v.phase == "play" and v.still_in() == [2, 3] and v.on_last_stock(2) and v.on_last_stock(3), [v.phase, v.still_in()])
	throw_out([all[3]])
	check("the team with somebody left wins", v.phase == "over" and v.ended_by == "stocks" and v.places == [1, 2, 1, 2], [v.phase, v.ended_by, v.places])
	check("...for whoever stood last", v.winner == 2)
	check("...and for his mate as well", range(4).map(func(i): return v.has_won(i)) == [true, false, true, false])
	check("the game is over once", w.events.filter(func(e): return e.type == "game").size() == 1)


func test_stocks_are_not_shared() -> void:
	start(IDS, {"stocks": 2}, "airstrip", true, SPLIT)
	throw_out([all[0]])
	check("a stock is only his own", v.stocks == [1, 2, 2, 2], v.stocks)
	run(c.match_gone_frames + 5)
	check("...and he comes back", all[0].state == "revive")


func test_one_against_three() -> void:
	start(IDS, {"stocks": 1}, "airstrip", true, [0, 1, 1, 1])
	check("alone he is on his last stock at once", v.on_last_stock(0) and not v.on_last_stock(1))
	throw_out([all[1]])
	throw_out([all[3]])
	check("two of three are out", v.phase == "play" and v.on_last_stock(2), [v.phase, v.still_in()])
	throw_out([all[2]])
	check("he beats them all", v.phase == "over" and v.winner == 0 and v.places == [1, 2, 2, 2], [v.winner, v.places])


func test_both_teams_fall_at_once() -> void:
	start(IDS, {"stocks": 1}, "airstrip", true, SPLIT)
	throw_out([all[0]])
	throw_out([all[1], all[2], all[3]])
	check("the last ones of both teams at once: sudden death", v.sudden and v.phase == "count" and v.places == [0, 0, 0, 0] and v.stocks == [1, 1, 1, 1], [v.phase, v.places, v.stocks])
	check("...with everybody back on his mark, at 300%", all.all(func(q): return q.state == "wait" and q.percent == 300.0) and all[0].x < all[1].x and all[2].x < all[3].x, all.map(func(q): return [q.state, q.x]))
	run(c.match_count_frames * 3 + 5)
	throw_out([all[1]])
	check("one gone is not the end of it", v.phase == "play")
	throw_out([all[3]])
	check("...but the second is", v.phase == "over" and v.has_won(0) and v.has_won(2) and v.ended_by == "sudden death" and v.places == [1, 2, 1, 2], [v.phase, v.places, v.ended_by])


func test_time() -> void:
	start(IDS, {"minutes": 1}, "airstrip", true, SPLIT)
	throw_out([all[0]])
	throw_out([all[0]])
	throw_out([all[1]])
	run(c.match_gone_frames + 5)
	v.clock = 1
	run()
	check("the team with more stocks in all wins on time", v.phase == "over" and v.stocks == [1, 2, 3, 3] and v.places == [2, 1, 2, 1] and v.ended_by == "time", [v.stocks, v.places])
	check("...and stands there as the one who has done best", v.winner == 3, v.winner)
	start(IDS, {"minutes": 1}, "airstrip", true, SPLIT)
	all[0].percent = 90.0
	all[1].percent = 50.0
	all[3].percent = 30.0
	v.clock = 1
	run()
	check("on equal stocks the team with less damage in all", v.places == [2, 1, 2, 1] and v.winner == 3, [v.places, v.winner])
	start(IDS, {"minutes": 1, "tie": "sudden death", "stocks": 1}, "airstrip", true, SPLIT)
	throw_out([all[0], all[3]])
	v.clock = 1
	run()
	check("...or sudden death, and whoever was out is back for it", v.sudden and v.stocks == [1, 1, 1, 1] and all[0].state == "wait", [v.stocks, all[0].state])


func test_endless() -> void:
	start(IDS, {"stocks": 0, "minutes": 2}, "airstrip", true, SPLIT)
	for i in 2:
		all[1].hit_age = 5
		all[1].hit_by = 2
		throw_out([all[1]])
		run(c.match_gone_frames + 5)
	throw_out([all[0]])
	check("everybody has his own points", range(4).map(func(i): return v.points(i)) == [-1, -2, 2, 0], range(4).map(func(i): return v.points(i)))
	v.clock = 1
	run()
	check("the team with more in all wins", v.places == [1, 2, 1, 2] and v.winner == 2, [v.places, v.winner])


func test_ending_it_early() -> void:
	start(IDS, {}, "airstrip", true, SPLIT)
	throw_out([all[0]])
	run(80)
	v.called = true
	run()
	check("the team that is ahead wins", v.phase == "over" and v.places == [2, 1, 2, 1] and v.ended_by == "called", v.places)
	start(IDS, {}, "airstrip", true, SPLIT)
	v.called = true
	run()
	check("...and there is one even if both are level", v.phase == "over" and v.places == [1, 2, 1, 2] and not v.sudden, v.places)


func test_going_home() -> void:
	var gone = Pad.new()
	gone.buttons = Pad.GONE
	start(IDS, {}, "airstrip", true, SPLIT)
	run(1, [null, gone])
	check("one goes home, and his team fights on", v.phase == "play" and v.places == [0, 0, 0, 0] and v.still_in() == [0, 2, 3], [v.phase, v.places])
	run(1, [null, gone, null, gone])
	check("with the last of them the team has left", v.phase == "over" and v.ended_by == "left" and v.places == [1, 2, 1, 2], [v.phase, v.ended_by, v.places])
	start(IDS, {"stocks": 1}, "airstrip", true, SPLIT)
	run(1, [gone])
	throw_out([all[2], all[3], all[1]])
	check("sudden death without the one who went home", v.sudden and v.stocks == [0, 1, 1, 1] and all[0].state == "gone", [v.stocks, all[0].state])
	run(c.match_count_frames * 3 + 5, [gone])
	throw_out([all[1], all[3]])
	check("...who wins with his team all the same", v.phase == "over" and v.places == [1, 2, 1, 2] and v.winner == 2, [v.phase, v.places, v.winner])
	start(IDS, {}, "airstrip", true, SPLIT)
	run(1, [gone, gone, gone, gone])
	check("if everybody goes at once there is still a winner", v.phase == "over" and v.winner == 0, [v.phase, v.winner])


# --- Whom an attack reaches ---

## The first one in front of his mate, with the others far away. Then what he presses.
func beside(ids: Array, rules: Dictionary, gap: float, pads: Array, frames := 30) -> Array:
	start(ids, rules, "airstrip", true, SPLIT.slice(0, ids.size()))
	out_of_the_way(all.slice(3) + [all[1]])
	stand(all[0], -20.0)
	stand(all[2], -20.0 + gap, -1)
	run(3)
	var out := []
	for i in frames:
		run(1, pads[mini(i, pads.size() - 1)])
		out.append_array(w.events.duplicate(true))
	return out


func test_attacks() -> void:
	var jab := [[Pad.make(0, 0, HIT)], []]
	beside(IDS, {}, 7.0, jab)
	check("an attack goes right through a teammate", all[2].percent == 0.0 and all[2].state == "wait" and all[2].hit_by == -1, [all[2].percent, all[2].state])
	check("...and nobody has done any damage", v.tally[0].dealt == 0.0 and v.tally[0].own == 0.0, v.tally[0])
	beside(IDS, TEAM_HIT, 7.0, jab)
	check("with team damage it hits him", all[2].percent > 0.0 and all[2].hit_by == 0, all[2].percent)
	check("...which is no merit", v.tally[0].dealt == 0.0 and near(v.tally[0].own, all[2].percent) and v.tally[0].best_combo == 0, v.tally[0])
	throw_out([all[2]])
	check("...nor is a knockout. But the stock is gone", v.tally[0].kos == 0 and v.tally[2].selfs == 0 and v.tally[2].falls == 1 and v.stocks == [3, 3, 2, 3], [v.tally, v.stocks])


func test_an_attack_through_a_mate_hits_the_foe_behind_him() -> void:
	start(IDS, {}, "airstrip", true, SPLIT)
	out_of_the_way([all[3]])
	stand(all[0], 0.0)
	stand(all[2], 5.0, -1)
	stand(all[1], 8.0, -1)
	run()
	run(1, [Pad.make(0, 0, HIT)])
	run(12)
	check("somebody of the other team behind a mate is hit", all[1].percent > 0.0 and all[2].percent == 0.0, [all[1].percent, all[2].percent])
	check("...and that counts", near(v.tally[0].dealt, all[1].percent), v.tally[0])


func test_grabs() -> void:
	var grab := [[Pad.make(0, 0, Pad.GRAB)], []]
	beside(IDS, {}, 8.0, grab, 14)
	check("a hand does not take a teammate", all[0].holding < 0 and all[2].held_by < 0, all[0].state)
	beside(IDS, TEAM_HIT, 8.0, grab, 14)
	check("...but with team damage it does", all[0].holding == 2 and all[2].held_by == 0, all[0].state)
	start(IDS, {}, "airstrip", true, SPLIT)
	out_of_the_way([all[3]])
	stand(all[0], 0.0)
	stand(all[2], 5.0, -1)
	stand(all[1], 8.0, -1)
	run()
	run(1, [Pad.make(0, 0, Pad.GRAB)])
	check("past a mate it takes the one behind him", wait_for(func(): return all[0].holding == 1, 14), all[0].holding)


func test_attacks_do_not_clash() -> void:
	# The same two smashes on the same frame, once by mates and once by foes.
	for how in [["mates", {}, 2, false], ["mates with team damage", TEAM_HIT, 2, true], ["foes", {}, 1, true]]:
		start(["halvard", "halvard", "halvard", "halvard"], how[1], "airstrip", true, SPLIT)
		out_of_the_way(all.filter(func(q): return q.index != 0 and q.index != how[2]))
		stand(all[0], 0.0)
		stand(all[how[2]], 20.0, -1)
		run()
		var met := false
		var pads := [null, null, null, null]
		pads[0] = Pad.make(1, 0, HIT)
		pads[how[2]] = Pad.make(-1, 0, HIT)
		run(1, pads)
		for i in 40:
			run()
			met = met or seen("clash")
		check("two swords of %s %s" % [how[0], "meet" if how[3] else "pass each other"], met == how[3], met)


func test_needles() -> void:
	var throw := []
	for i in 30:
		throw.append([Pad.make(0, 0, Pad.SPECIAL)])
	throw.append([])
	beside(["yuzu", "flak", "talon", "halvard"], {}, 25.0, throw, 90)
	check("needles fly past a teammate", all[2].percent == 0.0, all[2].percent)
	beside(["yuzu", "flak", "talon", "halvard"], TEAM_HIT, 25.0, throw, 90)
	check("...or into him", all[2].percent > 0.0 and near(v.tally[0].own, all[2].percent), all[2].percent)
	# He waits with his Shine until they are there.
	for how in [["a mate lets them through", {}, false], ["with team damage he sends them back", TEAM_HIT, true]]:
		beside(["yuzu", "talon", "flak", "halvard"], how[1], 40.0, throw, 31)
		var back := false
		for i in 60:
			var near_him: bool = w.projectiles.list.any(func(p): return absf(p.x - all[2].x) < 14.0)
			run(1, [null, null, Pad.make(0, -1, Pad.SPECIAL) if near_him and all[2].state == "wait" else null])
			back = back or seen("reflect")
		check(how[0], back == how[2], back)
	# A jab swats them out of the air.
	for how in [["a mate's attack does not stop them", {}, false], ["with team damage it does", TEAM_HIT, true]]:
		beside(["yuzu", "talon", "halvard", "flak"], how[1], 40.0, throw, 31)
		var met := false
		for i in 60:
			var near_him: bool = w.projectiles.list.any(func(p): return absf(p.x - all[2].x) < 24.0)
			run(1, [null, null, Pad.make(0, 0, HIT) if near_him and all[2].state == "wait" else null])
			met = met or seen("clash")
		check(how[0], met == how[2], met)


func test_a_charge_runs_past_a_mate() -> void:
	var rush := [[Pad.make(1, 0, Pad.SPECIAL)], []]
	beside(["talon", "yuzu", "flak"], {}, 25.0, rush, 60)
	check("a charge does not stop at a teammate", all[2].percent == 0.0 and all[0].x > all[2].x, [all[0].x, all[2].x])
	beside(["talon", "yuzu", "flak"], TEAM_HIT, 25.0, rush, 60)
	check("...but with team damage it strikes him", all[2].percent > 0.0, all[2].percent)


# --- Computers ---

func test_computers_fight_side_by_side() -> void:
	for how in [["without team damage", {}], ["with team damage", TEAM_HIT]]:
		start(["flak", "bruno", "halvard", "yuzu"], {"stocks": 2}.merged(how[1]), "airstrip", false, SPLIT)
		var minds := range(4).map(func(i): return Cpu.new(i, 9, 40 + i))
		var after_a_mate := 0
		while v.phase != "over" and w.frame < 16000:
			w.step(minds.map(func(m): return m.think(w)))
			for m in minds:
				after_a_mate += int(m.target >= 0 and v.are_mates(m.me, m.target))
		var own: float = v.tally.reduce(func(sum, t): return sum + t.own, 0.0)
		var dealt: float = v.tally.reduce(func(sum, t): return sum + t.dealt, 0.0)
		check("%s four computers play it to the end" % how[0], v.phase == "over" and v.places.count(1) == 2 and v.places.count(2) == 2, [v.phase, v.places])
		check("...and nobody goes after his mate", after_a_mate == 0, after_a_mate)
		# Now and then a mate runs or flies into it.
		check("...whom they seldom hit" if how[1] else "...whom they cannot hit", own < dealt * 0.3 if how[1] else own == 0.0, [own, dealt])


func test_a_computer_spares_his_mate() -> void:
	# Attacks on the foe that went through the mate, or would have.
	var through := []
	for how in [{}, TEAM_HIT]:
		var hits := 0
		start(["halvard", "flak", "talon", "yuzu"], how, "airstrip", true, SPLIT)
		var mind := Cpu.new(0, 9, 5)
		for turn in 40:
			# The mate stands right behind the one he is after.
			stand(all[0], 0.0)
			stand(all[1], 13.0, -1)
			stand(all[2], 17.0, -1)
			stand(all[3], -62.0, 1)
			all[1].percent = 0.0
			mind._ready_at = 0
			for i in 26:
				w.step([mind.think(w), Pad.new(), Pad.new(), Pad.new()])
				if all[0].hitboxes.any(func(h): return all[2].hurtboxes.any(func(part): return Combat.touching(h.from, h.to, h.box.radius, part.from, part.to, part.radius))):
					hits += 1
					break
		through.append(hits)
	check("with a mate in the way he holds back, if that would hurt him", through[0] >= 15 and through[1] <= through[0] / 3, through)


func test_one_computer_against_a_team() -> void:
	for sides in [[0, 1, 1], [1, 1, 0], [0, 1, 1, 1]]:
		start(IDS.slice(0, sides.size()), {"stocks": 1}, "airstrip", false, sides)
		var minds := range(sides.size()).map(func(i): return Cpu.new(i, 5, 7 + i))
		while v.phase != "over" and w.frame < 9000:
			w.step(minds.map(func(m): return m.think(w)))
		check("%s is played to the end" % [sides], v.phase == "over" and v.places.min() == 1 and v.places.max() == 2, [v.phase, v.places])


# --- Going back in time, for online ---

func test_the_same_again() -> void:
	for how in [{}, TEAM_HIT]:
		var ends := []
		for turn in 2:
			start(["bruno", "yuzu", "talon", "flak"], {"stocks": 2}.merged(how), "airstrip", false, SPLIT)
			var keeper := Keeper.new(w)
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			var kept: Array = []
			var pads := []
			for i in 2400:
				if i % 8 == 0:
					pads = range(4).map(func(_k): return Pad.make([-1, 0, 0, 1][rng.randi() % 4], [-1, 0, 0, 1][rng.randi() % 4], [0, 0, HIT, Pad.SPECIAL, Pad.GRAB, Pad.JUMP_X][rng.randi() % 6]))
				if turn == 1 and i % 40 == 20:
					# Seven frames of something else, and back.
					kept = keeper.save()
					for k in 7:
						w.step(range(4).map(func(_n): return Pad.make(1, 0, HIT)))
					keeper.restore(kept)
				w.step(pads)
			ends.append([w.state_hash(), v.tally.duplicate(true), v.places.duplicate()])
		check("the same inputs play the same match, also after going back%s" % (" with team damage" if how else ""), ends[0] == ends[1], ends)
	start(IDS, {}, "airstrip", true, SPLIT)
	var one: int = w.state_hash()
	start(IDS, {}, "airstrip", true, [0, 0, 1, 1])
	check("who is on which team is part of the match", w.state_hash() != one)
