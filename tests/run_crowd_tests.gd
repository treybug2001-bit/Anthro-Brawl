extends "res://tests/base.gd"
## Matches for three and four: marks, who gets the credit, dropping out, places, and everything that can happen when
## somebody else gets in between.

const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const Keeper := preload("res://sim/keeper.gd")
const IDS := ["flak", "halvard", "talon", "yuzu"]
const HIT := Pad.ATTACK

var v
var all: Array = []


## A match that is under way. Rules given here replace the usual ones.
func start(ids: Array, rules := {}, stage := "airstrip", count := true) -> void:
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
	v = Versus.new(w, how)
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


# --- The match ---

func test_marks() -> void:
	for stage in ["airstrip", "springs", "rooftop"]:
		for count in [3, 4]:
			start(IDS.slice(0, count), {}, stage, false)
			var x := all.map(func(q): return q.x)
			var ground: Dictionary = w.surfaces[0]
			var name := "%s for %d" % [stage, count]
			check("%s: everyone stands on the main floor, from left to right" % name, all.all(func(q): return q.grounded and q.surface == 0) and range(1, count).all(func(i): return x[i] > x[i - 1]), x)
			check("%s: with room between them, and to the edge" % name, range(1, count).all(func(i): return x[i] - x[i - 1] >= 30.0) and x[-1] <= ground.right - 10.0, x)
			check("%s: the same on the left and on the right" % name, near(x[0], -x[-1]) and near(x[1], -x[-2]), x)
			check("%s: nobody looks away from the middle" % name, all.all(func(q): return q.x == 0.0 or q.facing == -signf(q.x)))
			var highest := 0.0
			for t in range(0, 4000, 20):
				w.frame = t
				w.place_platforms()
				for s in w.surfaces:
					highest = maxf(highest, s.y)
			var spots: Array = range(count).map(func(i): return v._way_back(i))
			check("%s: they come back above every platform, inside the lines, and apart" % name, spots.all(func(p): return p.y >= highest + 18.0 and p.y + c.revive_drop <= w.blast.top - 18.0 and absf(p.x) < w.blast.right - 60.0) \
				and range(1, count).all(func(i): return spots[i].x - spots[i - 1].x >= 30.0), spots)


func test_beginning() -> void:
	start(IDS, {}, "airstrip", false)
	check("everyone has three stocks", v.stocks == [3, 3, 3, 3], v.stocks)
	var x := all.map(func(q): return q.x)
	run(c.match_count_frames * 3, range(4).map(func(_i): return Pad.make(1, 0, HIT)))
	check("nobody moves before GO", all.map(func(q): return q.x) == x)
	run(1, range(4).map(func(_i): return Pad.make(1, 0)))
	check("then all of them can", v.phase == "play" and all.all(func(q): return q.state in ["dash", "turn"]), all.map(func(q): return q.state))


func test_dropping_out() -> void:
	start(IDS, {"stocks": 1})
	throw_out([all[1]])
	check("one is out, and the match goes on", v.phase == "play" and v.is_beaten(1) and v.places == [0, 4, 0, 0], [v.phase, v.places])
	check("it says so", w.events.any(func(e): return e.type == "beaten" and e.fighter == 1 and e.place == 4), w.events)
	run(400)
	check("he does not come back", all[1].state == "gone" and v.stocks == [1, 0, 1, 1], [all[1].state, v.stocks])
	check("the clock goes on", v.clock == 8 * 60 * 60 - v.played, [v.clock, v.played])
	throw_out([all[0]])
	check("the next one is third", v.places == [3, 4, 0, 0], v.places)
	throw_out([all[3]])
	check("the last one standing wins", v.phase == "over" and v.winner == 2 and v.ended_by == "stocks" and v.places == [3, 4, 1, 2], [v.phase, v.winner, v.places])


func test_a_stock_is_not_the_end() -> void:
	start(IDS.slice(0, 3))
	throw_out([all[2]])
	check("with stocks left he comes back", v.stocks == [3, 3, 2] and v.places == [0, 0, 0], [v.stocks, v.places])
	run(c.match_gone_frames + 5)
	check("...over a place of his own", all[2].state == "revive" and near(all[2].x, v._way_back(2).x), [all[2].state, all[2].x])


func test_two_at_once() -> void:
	start(IDS, {"stocks": 1})
	throw_out([all[0], all[3]])
	check("two who go on the same frame share the third place", v.phase == "play" and v.places == [3, 0, 0, 3], v.places)
	throw_out([all[1], all[2]])
	check("the last two at once play it out", v.sudden and v.phase == "count" and v.places == [3, 0, 0, 3] and v.stocks == [0, 1, 1, 0], [v.phase, v.places, v.stocks])
	check("...on the marks for two", all[1].x == -40.0 and all[2].x == 40.0 and all[1].percent == 300.0, [all[1].x, all[2].x])
	check("...while the others stay out", all[0].state == "gone" and all[3].state == "gone")
	run(c.match_count_frames * 3 + 200)
	check("...for good", all[0].state == "gone" and all[3].state == "gone" and v.phase == "play", [all[0].state, v.phase])
	throw_out([all[1]])
	check("and then there is a winner", v.winner == 2 and v.places == [3, 2, 1, 3] and v.ended_by == "sudden death", [v.winner, v.places])


func test_time() -> void:
	start(IDS, {"minutes": 1})
	throw_out([all[0]])
	throw_out([all[0]])
	throw_out([all[1]])
	run(c.match_gone_frames + 5)
	all[2].percent = 80.0
	all[3].percent = 30.0
	v.clock = 1
	run()
	check("when time runs out everyone gets his place", v.phase == "over" and v.winner == 3 and v.places == [4, 3, 2, 1] and v.ended_by == "time", [v.winner, v.places])
	start(IDS, {"minutes": 1, "tie": "sudden death"})
	throw_out([all[1]])
	v.clock = 1
	run()
	check("those who are level at the top play it out", v.sudden and v.places == [0, 4, 0, 0] and v.stocks == [1, 0, 1, 1], [v.places, v.stocks])
	check("...on the marks for three", [all[0].x, all[2].x, all[3].x] == [-50.0, 0.0, 50.0], [all[0].x, all[2].x, all[3].x])
	run(c.match_count_frames * 3 + 5)
	throw_out([all[2]])
	throw_out([all[0]])
	check("...until one is left", v.winner == 3 and v.places == [2, 4, 3, 1], [v.winner, v.places])


func test_endless() -> void:
	start(IDS.slice(0, 3), {"stocks": 0, "minutes": 2})
	for i in 3:
		all[1].hit_age = 5
		all[1].hit_by = 2
		throw_out([all[1]])
		run(c.match_gone_frames + 5)
	throw_out([all[0]])
	check("knockouts count up, falls count down", v.points(0) == -1 and v.points(1) == -3 and v.points(2) == 3, range(3).map(func(i): return v.points(i)))
	check("nobody runs out", v.phase == "play" and v.still_in().size() == 3)
	v.clock = 1
	run()
	check("most points win", v.winner == 2 and v.places == [2, 3, 1], [v.winner, v.places])


func test_the_deciding_stock() -> void:
	start(IDS.slice(0, 3), {"stocks": 1})
	check("with three left no knockout decides it", not v.on_last_stock(0) and not v.on_last_stock(1))
	throw_out([all[1]])
	check("with two left the next one does", v.on_last_stock(0) and v.on_last_stock(2) and not v.on_last_stock(1))


func test_ending_it_early() -> void:
	start(IDS)
	throw_out([all[3]])
	run(80)
	all[0].percent = 10.0
	all[1].percent = 5.0
	all[2].percent = 50.0
	v.called = true
	run()
	check("whoever is ahead wins", v.phase == "over" and v.winner == 1 and v.places == [2, 1, 3, 4] and v.ended_by == "called" and seen("game"), [v.winner, v.places])
	start(IDS)
	v.called = true
	run()
	check("...even if all are level", v.phase == "over" and v.winner == 0 and not v.sudden, [v.winner, v.places])


# --- Who did it ---

func test_credit() -> void:
	start(IDS)
	out_of_the_way([all[2], all[3]])
	stand(all[0], 0.0)
	stand(all[1], 7.0, -1)
	run()
	run(1, [Pad.make(0, 0, HIT)])
	run(20)
	check("the first one hits the second", all[1].hit_by == 0 and near(v.tally[0].dealt, all[1].percent) and all[1].percent > 0.0, [all[1].hit_by, v.tally])
	var first: float = all[1].percent
	run(40)
	stand(all[1], 0.0, 1)
	stand(all[2], -7.0, 1)
	stand(all[0], 40.0, -1)
	run()
	run(1, [null, null, Pad.make(0, 0, HIT)])
	run(20)
	check("the third one hits him too", all[1].hit_by == 2 and near(v.tally[2].dealt, all[1].percent - first) and near(v.tally[0].dealt, first), [all[1].hit_by, v.tally])
	throw_out([all[1]])
	check("the knockout goes to whoever hit him last", v.tally.map(func(t): return t.kos) == [0, 0, 1, 0] and v.tally[1].falls == 1 and v.tally[1].selfs == 0, v.tally)
	check("and the fire knows it as well", w.events.any(func(e): return e.type == "ko" and e.by == 2))
	run(c.match_gone_frames + 5)
	throw_out([all[1]])
	check("a new stock owes nobody anything", v.tally[1].selfs == 1 and v.tally[2].kos == 1, v.tally)
	all[3].hit_age = int(c.match_credit_frames) + 5
	all[3].hit_by = 0
	throw_out([all[3]])
	check("nor does somebody hit long ago", v.tally[3].selfs == 1 and v.tally[0].kos == 0, v.tally)


func test_combos_stay_apart() -> void:
	start(IDS)
	stand(all[0], -30.0)
	stand(all[1], -23.0, -1)
	stand(all[2], 30.0)
	stand(all[3], 37.0, -1)
	run()
	run(1, [Pad.make(0, 0, HIT), null, null, null])
	run(2)
	run(1, [null, null, Pad.make(0, 0, HIT)])
	run(12)
	check("two fights at once are told apart", w.reports[1].attacker == 0 and w.reports[3].attacker == 2, w.reports)
	check("...and both count for the results", v.tally[0].best_combo == 1 and v.tally[2].best_combo == 1, v.tally)
	check("the latest of them is the one on show", w.report.victim == 3, w.report)


# --- In between ---

## The first one has the second by the collar.
func hold() -> bool:
	start(["flak", "halvard", "talon", "yuzu"])
	out_of_the_way([all[3]])
	stand(all[2], -60.0)
	stand(all[0], 0.0)
	stand(all[1], 8.0, -1)
	run()
	run(1, [Pad.make(0, 0, Pad.GRAB)])
	return wait_for(func(): return all[0].state == "hold", 40)


func test_hitting_the_one_who_holds() -> void:
	check("one holds another", hold() and all[1].held_by == 0, [all[0].state, all[1].state])
	stand(all[2], all[0].x - 13.0)
	run(1, [null, null, Pad.make(0, 0, HIT)])
	check("a third one hits him from behind", wait_for(func(): return all[0].hit_by == 2, 12), all[0].state)
	check("...and the other is free", all[1].held_by < 0 and all[0].holding < 0 and all[1].state == "grab_release", [all[1].state, all[1].held_by])
	run(60)
	check("...and can go on", all[1].state == "wait", all[1].state)


func test_hitting_the_one_who_is_held() -> void:
	check("one holds another", hold())
	stand(all[2], all[1].x + 13.0, -1)
	run(1, [null, null, Pad.make(0, 0, HIT)])
	check("a third one hits the one who hangs there", wait_for(func(): return all[1].hit_by == 2, 12), [all[1].state, all[1].hit_by])
	check("...who is knocked out of his hands", all[1].held_by < 0 and all[0].holding < 0 and all[0].state in ["grab_release", "hurt_air"], [all[0].state, all[1].state])
	run(60)
	check("...and the hands are empty again", all[0].state == "wait", all[0].state)


## Bruno has the second one over his head, and the third gets at one of them.
func carry() -> bool:
	start(["bruno", "halvard", "talon"])
	stand(all[2], -60.0)
	stand(all[0], 0.0)
	stand(all[1], 8.0, -1)
	run()
	run(1, [Pad.make(0, 0, Pad.GRAB)])
	wait_for(func(): return all[0].state == "hold", 40)
	run(1, [Pad.make(1, 0)])
	return wait_for(func(): return all[0].state == "carry" and all[0].state_frame > 6, 40)


func test_hitting_the_one_who_carries() -> void:
	check("one carries another", carry() and all[1].state == "carried", [all[0].state, all[1].state])
	stand(all[2], all[0].x - 13.0)
	run(1, [null, null, Pad.make(0, 0, HIT)])
	check("a third one hits him from behind", wait_for(func(): return all[0].hit_by == 2, 12), all[0].state)
	check("...and the other falls out of his hands", all[1].held_by < 0 and all[0].holding < 0 and all[1].state == "fall" and all[1].y > 5.0, [all[1].state, all[1].y])
	run(70)
	check("...and can go on", all[1].state == "wait", all[1].state)


func test_hitting_the_one_who_is_carried() -> void:
	carry()
	stand(all[2], all[0].x - 12.0)
	run(1, [null, null, Pad.make(0, 1, HIT)])
	check("a third one reaches up to the one overhead", wait_for(func(): return all[1].hit_by == 2 or all[0].hit_by == 2, 30), [all[1].state, all[1].hit_by])
	check("...and nobody is left holding nobody", all[1].held_by < 0 and all[0].holding < 0, [all[0].state, all[1].state])
	run(120)
	check("...and all can go on", all.all(func(q): return q.held_by < 0 and q.holding < 0 and q.state in ["wait", "down", "getup"]), all.map(func(q): return q.state))


## He walks off with him, and never lets go.
func test_going_down_together() -> void:
	carry()
	all[1].percent = 300.0
	all[1].hold_left = 900
	all[0].x = w.surfaces[0].right - 4.0
	var gone := {}
	for i in 400:
		run(1, [Pad.make(1, 0)])
		for e in w.events:
			if e.type == "ko":
				gone[e.victim] = e.by
		if gone.size() == 2:
			break
	check("both are out", gone.size() == 2, gone)
	check("...and the one who was carried owes it to him", gone.get(1) == 0, gone)
	run(200)
	check("...and both come back", all[0].held_by < 0 and all[0].holding < 0 and all[1].held_by < 0 and not all[0].state in ["gone", "carry_air"] and not all[1].state in ["gone", "carried"], [all[0].state, all[1].state])


func test_a_throw_goes_on() -> void:
	for victim in [0, 1]:
		hold()
		run(1, [Pad.make(1, 0)])
		wait_for(func(): return all[0].info().get("throw", false), 10)
		stand(all[2], all[0].x - 9.0 if victim == 0 else all[1].x + 9.0, 1 if victim == 0 else -1)
		run(1, [null, null, Pad.make(0, 0, HIT)])
		wait_for(func(): return all[victim].hit_by == 2 and all[victim].hit_age < 3, 14)
		run(90)
		check("a hit in the middle of a throw leaves nobody hanging, %d" % victim, all.all(func(q): return q.held_by < 0 and q.holding < 0) and all[0].state in ["wait", "down", "getup"], all.map(func(q): return q.state))


func test_grabbing_the_closest() -> void:
	start(["flak", "halvard", "talon"])
	stand(all[0], 0.0)
	stand(all[1], 12.0, -1)
	stand(all[2], 6.0, -1)
	run()
	run(1, [Pad.make(0, 0, Pad.GRAB)])
	wait_for(func(): return all[0].holding >= 0, 20)
	check("a hand takes whoever is closest", all[0].holding == 2, all[0].holding)
	for near_one in [0, 2]:
		start(["flak", "halvard", "flak"])
		stand(all[1], 0.0, -1)
		stand(all[0], -6.0 if near_one == 0 else -8.0, 1)
		stand(all[2], 6.0 if near_one == 2 else 8.0, -1)
		run()
		run(1, [Pad.make(0, 0, Pad.GRAB), null, Pad.make(0, 0, Pad.GRAB)])
		wait_for(func(): return all[1].held_by >= 0, 20)
		check("of two hands the closer one gets him, %d" % near_one, all[1].held_by == near_one and all[2 - near_one].holding < 0, all[1].held_by)


func test_a_weak_hit_does_not_save_him() -> void:
	start(["halvard", "talon", "flak"])
	stand(all[0], 0.0)
	stand(all[1], 14.0, -1)
	stand(all[2], 21.0, -1)
	all[1].percent = 100.0
	run()
	var p := Pad.new()
	p.cx = 80
	run(1, [p])
	check("a strong blow lands", wait_for(func(): return not all[1].pending_launch.is_empty() and all[1].hit_by == 0, 60), all[1].state)
	var due: float = all[1].pending_launch.knockback
	var was: float = all[1].percent
	# In the freeze, somebody else gets a jab in.
	var hit := {"attacker": all[2], "victim": all[1], "box": all[2].character.moves.jab.hitboxes[0], "move": "jab", "damage": 3.0, "spot": Vector2(all[1].x, 8.0), "blocked": false}
	w._land_hit(hit)
	check("a jab from somebody else adds its damage", near(all[1].percent, was + 3.0), all[1].percent)
	check("...but does not stop the launch, nor take the credit", all[1].pending_launch.knockback == due and all[1].hit_by == 0, all[1].pending_launch)


# --- Machines ---

func test_random_inputs() -> void:
	for n in 6:
		var stage: String = ["airstrip", "springs", "rooftop"][n % 3]
		var ids := IDS if n % 2 == 0 else [IDS[n % 4], IDS[(n + 1) % 4], IDS[n % 4]]
		if n in [2, 5]:
			ids = [["bruno", "talon", "flak", "bruno"], ["halvard", "bruno", "yuzu"]][n % 2]
		var ends := []
		for turn in 2:
			start(ids, {"stocks": 2, "minutes": 1}, stage)
			var rng := RandomNumberGenerator.new()
			rng.seed = 100 + n
			var pads := ids.map(func(_i): return Pad.new())
			var keeper = Keeper.new(w)
			for i in 1500:
				for k in ids.size():
					if rng.randf() < 0.14:
						# Mostly toward each other, or nobody would ever meet.
						var toward := signf(all[(k + 1) % ids.size()].x - all[k].x)
						pads[k] = Pad.make(toward * rng.randf_range(-0.3, 1.0), rng.randf_range(-1, 1), [0, 0, 16, 32, 1, 4, 64, 64][rng.randi() % 8])
				if turn == 1 and i % 50 == 25:
					# There and back again, like online.
					var kept: Array = keeper.save()
					for back in 5:
						w.step(pads)
					keeper.restore(kept)
				w.step(pads)
			ends.append([w.state_hash(), v.stocks, v.places])
			check("%s on %s: nobody broke a rule" % [ids, stage], all.all(func(q): return q.errors.is_empty()), all.map(func(q): return q.errors))
			check("...and whoever is held is held by somebody", all.all(func(q): return (q.held_by < 0 or all[q.held_by].holding == q.index) and (q.holding < 0 or all[q.holding].held_by == q.index)))
		check("...the same inputs play the same match, also after going back", ends[0] == ends[1], ends)


func test_computers_in_a_crowd() -> void:
	for count in [3, 4]:
		start(IDS.slice(0, count), {"stocks": 2}, "airstrip", false)
		var minds := range(count).map(func(i): return Cpu.new(i, 7, 40 + i))
		var hits := {}
		var targets := {}
		var after_the_beaten := 0
		while v.phase != "over" and w.frame < 20000:
			w.step(minds.map(func(m): return m.think(w)))
			for e in w.events:
				if e.type == "hit":
					hits[[e.attacker, e.victim]] = true
			for m in minds:
				targets[[m.me, m.target]] = true
				after_the_beaten += int(v.phase == "play" and not v.is_beaten(m.me) and v.is_beaten(m.target) and all[m.target].state_frame > 2)
		check("%d computers play it to the end" % count, v.phase == "over" and v.winner >= 0 and v.places.count(1) == 1, [v.phase, v.places])
		check("...everybody goes after everybody at some time", targets.size() == count * (count - 1) and hits.size() >= count * (count - 1) - 1, [targets.size(), hits.size()])
		check("...but nobody after one who is out", after_the_beaten == 0, after_the_beaten)


func test_a_computer_minds_who_attacks_it() -> void:
	# One stands far away, the other comes up and swings.
	start(["flak", "halvard", "talon"])
	var mind := Cpu.new(0, 9, 3)
	var blocked := 0
	for turn in 12:
		stand(all[0], 0.0)
		stand(all[1], 60.0, -1)
		stand(all[2], -13.0)
		mind.target = 1
		mind._choose_at = 99999
		mind._ready_at = 99999
		run(8)
		for i in 40:
			var its = mind.think(w)
			w.step([its, Pad.new(), Pad.make(0.5, 0, HIT) if i == 0 else Pad.new()])
			if all[0].info().get("shield", false):
				blocked += 1
				break
	check("it blocks somebody it was not looking for", blocked >= 3, blocked)


# --- Somebody goes home, see net/rollback.gd ---

func gone_pad():
	var p = Pad.new()
	p.buttons = Pad.GONE
	return p


func test_going_home() -> void:
	start(IDS)
	run(1, [null, gone_pad()])
	check("whoever goes home is out at once, with all his stocks", v.stocks == [3, 0, 3, 3] and v.places == [0, 4, 0, 0] and all[1].state == "gone", [v.stocks, v.places, all[1].state])
	check("...which nobody gets anything for", v.tally.all(func(t): return t.kos == 0 and t.falls == 0 and t.selfs == 0), v.tally)
	check("...and is told", w.events.any(func(e): return e.type == "quit" and e.fighter == 1) and w.events.any(func(e): return e.type == "beaten" and e.place == 4), w.events)
	run(200, [null, gone_pad()])
	check("he does not come back", all[1].state == "gone" and v.phase == "play", all[1].state)
	run(1, [null, gone_pad(), gone_pad()])
	check("the next one is third", v.places == [0, 4, 3, 0], v.places)
	run(1, [null, gone_pad(), gone_pad(), gone_pad()])
	check("the one who stays wins", v.phase == "over" and v.winner == 0 and v.places == [1, 4, 3, 2] and v.ended_by == "left", [v.phase, v.places, v.ended_by])


func test_going_home_at_odd_times() -> void:
	start(IDS.slice(0, 3), {}, "airstrip", false)
	run(5, [null, null, gone_pad()])
	check("also during the count", v.places == [0, 0, 3] and v.phase == "count", [v.places, v.phase])
	run(200)
	check("...which goes on", v.phase == "play", v.phase)
	start(IDS.slice(0, 3), {"stocks": 0, "minutes": 5})
	run(1, [null, gone_pad()])
	check("also in an endless match", v.places == [0, 3, 0] and v.phase == "play" and v.is_beaten(1) and not v.is_beaten(0), v.places)
	run(200, [null, gone_pad()])
	check("...and does not come back there either", all[1].state == "gone", all[1].state)
	start(IDS.slice(0, 3))
	stand(all[0], 0.0)
	stand(all[1], 9.0, -1)
	stand(all[2], -60.0)
	run(30, [Pad.make(0, 0, Pad.GRAB)])
	check("a hold for the next one", all[0].holding == 1 and all[1].held_by == 0, [all[0].state, all[1].state])
	run(3, [null, gone_pad()])
	check("whoever held him lets go", all[0].holding == -1 and all[1].held_by == -1 and all[1].state == "gone", [all[0].state, all[1].state])
	run(60)
	check("...and can move again", all[0].state == "wait", all[0].state)
	start(IDS.slice(0, 3))
	stand(all[0], 0.0)
	stand(all[1], 9.0, -1)
	run(30, [Pad.make(0, 0, Pad.GRAB)])
	run(3, [gone_pad()])
	check("whoever is held by somebody who goes is free", all[1].held_by == -1 and all[1].state != "grabbed", all[1].state)
	start(IDS.slice(0, 3), {"stocks": 1})
	for q in [all[0], all[1]]:
		q._leave_ground()
		q._set_state("fall", 0)
		q.x = w.blast.right + 5.0
		q.y = 20.0
	run(1, [null, null, gone_pad()])
	check("if the last ones fall in the frame in which another one leaves, they play for it", v.sudden and v.places == [0, 0, 3], [v.places, v.sudden])
	start(IDS.slice(0, 2))
	run(1, [gone_pad(), gone_pad()])
	check("if everybody goes at once there is still a winner", v.phase == "over" and v.winner == 0, [v.phase, v.winner])
