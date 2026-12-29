extends "res://tests/combat_base.gd"
## Dr. Trotter's specials: Megavitamins, Super Sheet, Super Jump Punch and Tornado. Run:
##   Godot --headless --path . --script res://tests/run_trotter_specials_tests.gd

const Keeper := preload("res://sim/keeper.gd")
const Cpu := preload("res://sim/cpu.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const WAYS := {"nspecial": Vector2(0, 0), "sspecial": Vector2(1, 0), "uspecial": Vector2(0, 1), "dspecial": Vector2(0, -1)}


func _init() -> void:
	who = "trotter"


## Up in the air with nothing below him for a while.
func aloft(q, px := 0.0, py := 90.0) -> void:
	q._leave_ground()
	q._set_state("fall", 0)
	q.x = px
	q.y = py
	q.vy = 0.0


func special(x := 0.0, y := 0.0) -> void:
	both(Pad.make(x, y, B))


## Every hit within so many frames, as [frame, damage].
func hits_within(limit: int, press := Callable(), q = null) -> Array:
	var got := []
	for i in limit:
		both(press.call(i) if press.is_valid() else null, q)
		for e in w.events:
			if e.type == "hit":
				got.append([f.state_frame, w.report.damage])
	return got


func events_within(kind: String, limit: int) -> Array:
	var got := []
	for i in limit:
		both()
		got.append_array(w.events.filter(func(e): return e.type == kind))
	return got


func test_inputs() -> void:
	for id in WAYS:
		versus(80.0)
		special(WAYS[id].x, WAYS[id].y)
		check("on the ground: %s" % id, f.move_id == id and f.state == "attack", f.label())
		versus(80.0)
		aloft(f)
		special(WAYS[id].x, WAYS[id].y)
		check("in the air: %s" % id, f.move_id == id and f.state == "air_attack", f.label())
	for id in ["sspecial", "uspecial"]:
		versus(80.0)
		special(-0.75, WAYS[id].y * 0.75)
		check("%s turns to the stick" % id, f.move_id == id and f.facing == -1, [f.label(), f.facing])


# --- Megavitamins ---

func test_capsule_hops_along() -> void:
	versus(-200.0)
	f.x = -40.0
	special()
	both(null, null, 14)
	check("nothing is thrown before its frame", w.projectiles.list.is_empty())
	var number: int = w.projectiles.next_id()
	both()
	both()
	check("then there is one capsule, the one he held", w.projectiles.list.size() == 1 and w.projectiles.list[0].id == number and w.projectiles.list[0].kind == "pill", w.projectiles.list)
	var hops := []
	var tops := []
	var top := 0.0
	var way := 0.0
	for i in 90:
		both()
		if w.projectiles.list.is_empty():
			break
		var p: Dictionary = w.projectiles.list[0]
		way = p.x - f.x
		top = maxf(top, p.y)
		if w.events.any(func(e): return e.type == "pill_bounce"):
			hops.append(p.y)
			tops.append(top)
			top = 0.0
	check("it touches the floor and comes up again, more than once", hops.size() >= 3 and hops.all(func(y): return y < 4.0), hops)
	check("...never higher than the hop before", tops.size() >= 3 and range(2, tops.size()).all(func(i): return tops[i] <= tops[i - 1] + 0.01), tops)
	check("...and gets well across the stage before it is gone", way > 60.0 and w.projectiles.list.is_empty(), way)


func test_capsule_hurts_once() -> void:
	for target in CAST:
		versus(34.0, target)
		special()
		var got := hits_within(90)
		check("it hits %s once, for 8" % target, got.size() == 1 and near(got[0][1], 8.0), got)
		check("...and is used up", w.projectiles.list.is_empty())


## Every press is one capsule, and the next one can follow before the first is gone.
func test_capsule_again() -> void:
	versus(-200.0)
	f.x = -60.0
	var thrown := 0
	var most := 0
	for i in 120:
		both(Pad.make(0, 0, B if i % 4 == 0 else 0))
		thrown += w.events.filter(func(e): return e.type == "pill_thrown").size()
		most = maxi(most, w.projectiles.list.size())
	check("two or three in two seconds", thrown in [2, 3], thrown)
	check("...with no more than two about", most <= 2, most)


func test_capsule_can_be_sent_back() -> void:
	versus(30.0, "trotter")
	special()
	both(null, null, 12)
	# The other one whips his sheet in time.
	both(null, Pad.make(-1, 0, B))
	var sent := events_within("reflect", 40)
	check("a sheet turns it round", sent.size() == 1, sent)
	both(null, null, 40)
	check("...and it hurts its owner half as much again", near(f.percent, 12.0, 0.1), f.percent)


# --- Super Sheet ---

func test_sheet_turns_them_round() -> void:
	for target in CAST:
		versus(11.0, target)
		special(1, 0)
		var got := hits_within(30)
		check("the sheet hits %s for 10 or 12" % target, got.size() == 1 and (near(got[0][1], 10.0) or near(got[0][1], 12.0)), got)
		check("...and leaves them looking the other way", g.facing == 1, g.facing)
	var seen := {}
	for gap in range(5, 22):
		versus(gap)
		special(1, 0)
		for h in hits_within(30):
			seen[h[1]] = true
	check("both strengths can happen", seen.size() == 2, seen)


func test_sheet_sends_needles_back() -> void:
	versus(60.0, "yuzu")
	var sent := 0
	both(null, Pad.make(0, 0, B), 3)
	for i in 120:
		both(Pad.make(1, 0, B) if f.state == "wait" else null)
		sent += w.events.filter(func(e): return e.type == "reflect").size()
	check("needles come back too", sent > 0, sent)


func test_sheet_holds_him_up_once() -> void:
	var got := []
	versus(-200.0)
	aloft(f)
	for time in 2:
		f.vy = -1.5
		both(null, null, 1)
		special(1, 0)
		var best := -INF
		for i in 9:
			both()
			best = maxf(best, f.vy)
		got.append(best)
		both(null, null, 40)
	check("the first one lifts him a little", got[0] > 0.0, got)
	check("...the second does not, before he has landed", got[1] < 0.0, got)


# --- Super Jump Punch ---

func test_punch_carries_them_up() -> void:
	for target in CAST:
		for gap in [3.0, 7.0]:
			for percent in [0.0, 60.0, 120.0]:
				versus(gap, target)
				g.percent = percent
				special(0, 1)
				var got := hits_within(60).map(func(h): return h[1])
				check("%s from %d at %d%%: five hits" % [target, gap, percent], got.size() == 5 and near(got[0], 5.0) and near(got[1], 2.0) and near(got[4], 3.0), got)
				check("...14 in all, and up they go", near(g.percent - percent, 14.0, 0.7) and w.report.combo, [g.percent - percent, w.report.combo])


func test_punch_as_a_way_back() -> void:
	var rises := {}
	for id in CAST:
		rises[id] = Cpu.learn(w.data, GameData.load_character(id)).rise
	check("nobody gets less height from it", CAST.all(func(id): return id == "trotter" or rises[id] > rises.trotter), rises)
	versus(-200.0)
	aloft(f)
	special(0, 1)
	both(null, null, 60)
	check("after it he falls helplessly", f.state == "helpless", f.state)
	versus(-200.0)
	aloft(f, -84.0, -30.0)
	f.facing = 1
	both(Pad.make(0.5, 1, B))
	for i in 60:
		both(Pad.make(0.5, 0))
		if f.grounded or f.state in ["ledge_catch", "ledge_hang"]:
			break
	check("it takes him back from 30 below the ledge", f.grounded or f.state in ["ledge_catch", "ledge_hang"], [f.label(), f.x, f.y])


# --- Tornado ---

func test_tornado_hits_seven_times() -> void:
	for target in CAST:
		for gap in [3.0, 8.0]:
			for percent in [0.0, 80.0]:
				versus(gap, target)
				g.percent = percent
				special(0, -1)
				var got := hits_within(90)
				check("%s from %d at %d%%: all seven" % [target, gap, percent], got.size() == 7, got)
				check("...on their frames", got.size() == 7 and got[0][0] in [10, 11] and got[6][0] in [40, 41], got.map(func(h): return h[0]))
				check("...about 14 in all", near(g.percent - percent, 14.3, 0.8), g.percent - percent)


func test_tornado_from_the_edge_pulls_in() -> void:
	versus(14.0)
	special(0, -1)
	var least := INF
	for i in 38:
		both()
		least = minf(least, absf(g.x - f.x))
	check("whoever is caught at the edge is drawn in", least < 9.0, least)


func test_tornado_armor() -> void:
	for q in [[10.0, true, true], [10.5, true, false], [10.0, false, false]]:
		versus(6.0)
		if not q[1]:
			aloft(f)
			aloft(g, 6.0, 90.0)
		# The other one strikes on a frame on which the tornado has only begun.
		var m := {"name": "Test", "clip": "idle", "frames": 30, "iasa": 20, "landing_lag": 0, "autocancel": [], "hitboxes": [
			{"id": 0, "active": [6, 7], "pos": [6.0, 6.0], "radius": 6.0, "damage": q[0], "angle": 45.0, "bkb": 40.0, "kbg": 100.0, "shield_damage": 0, "group": 0}]}
		g.character = g.character.duplicate()
		g.character.moves = g.character.moves.duplicate()
		g.character.moves.jab = m
		g.character.moves.nair = m
		both(Pad.make(0, -1, B), Pad.make(0, 0, A))
		for i in 12:
			both()
		check("%s of damage %s: %s" % [q[0], "on the ground" if q[1] else "in the air", "he spins on" if q[2] else "he is knocked away"], f.move_id == "dspecial" if q[2] else f.move_id == "", [f.label(), f.percent])
		check("...hurt all the same", near(f.percent, q[0]), f.percent)


func _climb(every: int) -> float:
	versus(-200.0)
	aloft(f)
	special(0, -1)
	var top: float = f.y
	for i in 70:
		both(Pad.make(0, 0, B if every > 0 and i % every == 0 else 0))
		top = maxf(top, f.y)
	return top - 90.0


func test_mashing_lifts_him() -> void:
	var still := _climb(0)
	var quick := _climb(5)
	check("in the air he sinks when nothing is pressed", still < 1.0, still)
	check("...and climbs with the button hammered", quick > 15.0 and quick < 30.0, quick)
	versus(-200.0)
	aloft(f)
	var tops := []
	for time in 2:
		special(0, -1)
		var from: float = f.y
		var top := from
		for i in 74:
			both(Pad.make(0, 0, B if i % 5 == 0 and i < 44 else 0))
			top = maxf(top, f.y)
		tops.append(top - from)
		f.y = 90.0
		both(null, null, 2)
	check("only once until he has landed", tops[0] > 15.0 and tops[1] < 3.0, tops)
	versus(-200.0)
	special(0, -1)
	for i in 50:
		both(Pad.make(0, 0, B if i % 5 == 0 else 0))
	check("on the ground he stays there", f.y == 0.0 and f.grounded, f.y)


func test_tornado_is_punished() -> void:
	versus(7.0)
	g.shield_lasts = true
	both(null, Pad.make(0, 0, S), 12)
	both(Pad.make(0, -1, B), Pad.make(0, 0, S))
	while f.move_id == "dspecial" and f.state_frame < 43:
		both(null, Pad.make(0, 0, S))
	var free := 0
	for i in 60:
		both()
		if f.state == "wait":
			break
		free += int(g.state in ["wait", "shield", "shield_drop"])
	check("blocked, he goes on for far longer than they are held", free >= 12 and g.percent == 0.0, [free, g.percent])
	versus(-200.0)
	aloft(f, 0.0, 12.0)
	special(0, -1)
	both(null, null, 30)
	check("coming down in the middle of it he spins on", f.grounded and f.move_id == "dspecial", f.label())


# --- All of them ---

func test_keeper_remembers() -> void:
	versus(-200.0)
	special()
	both(null, null, 30)
	aloft(f)
	special(0, -1)
	for i in 14:
		both(Pad.make(0, 0, B if i % 5 == 0 else 0))
	var keeper = Keeper.new(w)
	var then = keeper.save()
	var before: int = w.state_hash()
	var run := func() -> int:
		for i in 40:
			both(Pad.make(0, 0, B if i % 5 == 0 else 0))
		return w.state_hash()
	var first: int = run.call()
	keeper.restore(then)
	check("a saved moment is the same again", w.state_hash() == before)
	check("...and goes on in the same way, capsule and climb and all", run.call() == first)


func test_computer_knows_them() -> void:
	versus(80.0)
	var known: Dictionary = Cpu.learn(w.data, f.character)
	check("the computer knows the tornado and the sheet on the ground", known.ground.has("dspecial") and known.ground.has("sspecial"), known.ground.keys())
	check("...and the tornado in the air", known.air.has("dspecial"), known.air.keys())
	for y in [-6.0, -20.0, -34.0]:
		var back := 0
		for seed_ in 5:
			versus(-200.0)
			g.x = 0.0
			w.data.settings.training_dummy = true
			aloft(f, 112.0, y)
			f.jumps_used = int(f.a.max_jumps)
			var cpu = Cpu.new(0, 9, seed_)
			for i in 220:
				w.step([cpu.think(w), Pad.new()])
				if f.grounded or f.state.begins_with("ledge"):
					back += 1
					break
		check("...and gets back from far out, %d high" % y, back >= 4, back)
