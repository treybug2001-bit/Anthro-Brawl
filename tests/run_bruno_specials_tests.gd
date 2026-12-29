extends "res://tests/combat_base.gd"
## Bruno's specials: Haymaker, Stampede, Twister and Top Rope. Run:
##   Godot --headless --path . --script res://tests/run_bruno_specials_tests.gd

const Keeper := preload("res://sim/keeper.gd")
const Cpu := preload("res://sim/cpu.gd")
const Face := preload("res://view/face.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const WAYS := {"nspecial": Vector2(0, 0), "sspecial": Vector2(1, 0), "uspecial": Vector2(0, 1), "dspecial": Vector2(0, -1)}
const FULL := 96


func _init() -> void:
	who = "bruno"


## Up in the air with nothing below him for a while.
func aloft(px := 0.0, py := 90.0) -> void:
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = px
	f.y = py
	f.vy = 0.0


## Runs on until this kind of event, and returns it, or nothing.
func await_event(kind: String, limit := 90, p = null, q = null) -> Dictionary:
	for i in limit:
		both(p, q)
		for e in w.events:
			if e.type == kind:
				return e
	return {}


## Presses special with the stick this way.
func special(x := 0.0, y := 0.0) -> void:
	both(Pad.make(x, y, B))


## Does it knock out from the middle of the stage at this percent?
func finishes(id: String, percent: float, gap: float, x: float, y: float, before := Callable()) -> bool:
	versus(gap, id)
	g.percent = percent
	if before.is_valid():
		before.call()
	special(x, y)
	for i in 260:
		both()
		for e in w.events:
			if e.type == "ko" and e.victim == 1 and e.y > -10.0:
				return true
	return false


# --- Choosing one ---

func test_inputs() -> void:
	for id in WAYS:
		versus(80.0)
		special(WAYS[id].x, WAYS[id].y)
		check("on the ground: %s" % id, f.move_id == id and f.state == "attack", f.label())
		versus(80.0)
		aloft()
		special(WAYS[id].x, WAYS[id].y)
		var there: String = "dspecial_drop" if id == "dspecial" else id
		check("in the air: %s" % there, f.move_id == there and f.state == "air_attack", f.label())
	for id in ["sspecial", "uspecial"]:
		versus(80.0)
		special(-0.75, WAYS[id].y * 0.75)
		check("%s turns to the stick" % id, f.move_id == id and f.facing == -1, [f.label(), f.facing])


# --- Haymaker ---

func test_haymaker_tap() -> void:
	for id in CAST:
		for side in [1, -1]:
			versus(11.0 * side, id)
			f.facing = side
			special()
			var e := await_event("hit", 40)
			check("a tap hits %s, side %d" % [id, side], not e.is_empty() and e.side == side and e.damage < 12.0, e)
	check("nothing is left in his arm", f.special.kept == 0)


func test_haymaker_grows() -> void:
	var before := 0.0
	var frozen := 0
	for level in 9:
		versus(11.0)
		f.special.kept = level * 12
		special()
		var e := await_event("hit", 40)
		check("level %d does more than the one before" % level, not e.is_empty() and e.damage > before, [e.get("damage", 0), before])
		before = e.get("damage", 0.0)
		frozen = f.hitlag
	check("full it does 26 to 28", before >= 26.0 and before <= 28.0, before)
	check("...and both freeze for longer", frozen >= 10, frozen)


func test_haymaker_is_held() -> void:
	versus(80.0)
	var hold = Pad.make(0, 0, B)
	both(hold, null, 40)
	check("he winds up for as long as special is held", f.move_id == "nspecial" and f.special.wound > 24, [f.label(), f.special.wound])
	both()
	check("...and lets go of it with the button", f.move_id == "nspecial_hit", f.label())
	versus(80.0)
	var flashes := 0
	for i in 120:
		both(hold)
		flashes += w.events.filter(func(e): return e.type == "wound").size()
	check("full, he puts it away by himself", f.state == "wait" and f.special.kept == FULL and f.special.fully_wound(), [f.label(), f.special.kept])
	check("...after eight steps", flashes == 8, flashes)
	both()
	both(hold)
	both()
	both(null, null, 8)
	check("...and the next tap throws it at once", f.move_id == "nspecial_hit" and f.special.kept == 0 and f.special.wound == FULL, [f.label(), f.special.wound])


func test_haymaker_is_put_away() -> void:
	versus(80.0)
	var hold = Pad.make(0, 0, B)
	both(hold, null, 45)
	both(Pad.make(0, 0, B | S))
	var kept: int = f.special.kept
	check("shield puts it away", f.state == "shield_on" and kept > 20 and kept < FULL, [f.label(), kept])
	both(null, null, 40)
	f.percent = 0.0
	g.x = f.x + 9.0
	both(null, Pad.make(0, 0, A))
	await_event("hit", 20)
	both(null, null, 50)
	check("a hit does not cost him what he has put away", f.special.kept == kept, f.special.kept)
	g.x = f.x + 80.0
	both(null, null, 20)
	both(hold, null, 10)
	check("the next time he goes on from there", f.special.wound >= kept, [f.special.wound, kept])
	both(Pad.make(0, 0, B | S))
	f._knock_out() if f.has_method("_knock_out") else f.respawn()
	check("a knockout does", f.special.kept == 0, f.special.kept)
	# Struck while he winds up.
	versus(9.0)
	both(hold, null, 40)
	both(hold, Pad.make(0, 0, A))
	for i in 30:
		both(hold)
	check("struck while winding up he loses it", f.special.kept == 0 and f.special.wound < 40, [f.special.kept, f.special.wound])


func test_haymaker_in_the_air() -> void:
	versus(80.0)
	aloft(90.0, 90.0)
	var hold = Pad.make(0, 0, B)
	both(hold, null, 30)
	both(Pad.make(0, 0, B | S))
	check("in the air shield puts it away without a dodge", f.state == "fall" and f.special.kept > 0, [f.label(), f.special.kept])
	versus(80.0)
	aloft(0.0, 30.0)
	special()
	both(null, null, 40)
	check("he goes on with it on the floor", f.grounded and f.move_id in ["nspecial_hit", ""], f.label())


func test_haymaker_armor() -> void:
	for q in [[0, true], [FULL, false]]:
		versus(9.0)
		f.special.kept = q[0]
		special()
		both(null, null, 7)
		var hits := {"armor": 0, "hit": 0}
		var weak: Dictionary = g.character.moves.jab.duplicate(true)
		for h in weak.hitboxes:
			h.bkb = 90.0
			h.kbg = 0.0
			h.active = [1, 20]
		g.character.moves.jab = weak
		both(null, Pad.make(0, 0, A))
		for i in 6:
			for e in w.events:
				if hits.has(e.type) and e.get("victim", -1) == 0:
					hits[e.type] += 1
			both()
		check("a blow of 90 %s" % ("stops a tap" if q[1] else "does not stop a full one"), hits.hit == (1 if q[1] else 0), hits)


func test_haymaker_finishes() -> void:
	for id in ["flak", "halvard", "yuzu"]:
		check("full it finishes %s at 70" % id, finishes(id, 70.0, 9.0, 0, 0, func(): f.special.kept = FULL))
		check("...not at 35", not finishes(id, 35.0, 9.0, 0, 0, func(): f.special.kept = FULL))
		check("...and a tap does not at 110", not finishes(id, 110.0, 9.0, 0, 0))


# --- Stampede ---

func test_stampede_takes_everyone() -> void:
	for id in CAST:
		for side in [1, -1]:
			for gap in [14.0, 30.0, 48.0]:
				versus(gap * side, id)
				f.x = -20.0 * side
				g.x = f.x + gap * side
				special(side)
				var took := not await_event("grab", 50).is_empty()
				check("takes %s %d ahead, side %d" % [id, gap, side], took and f.holding == 1 and f.move_id == "sspecial_slam", f.label())
				var slam := await_event("quake", 70)
				var e := await_event("hit", 10)
				check("...and slams him down", not slam.is_empty() and not e.is_empty() and e.move == "sspecial_slam" and f.grounded and f.holding < 0, [slam, e, f.label()])
				both(null, null, 20)
				check("...away from him", (g.x - f.x) * side > 0.0, [f.x, g.x])


func test_stampede_goes_through_shields() -> void:
	versus(30.0)
	both(null, Pad.make(0, 0, S), 12)
	both(Pad.make(1, 0, B), Pad.make(0, 0, S))
	check("a shield does not stop him", not await_event("grab", 50, null, Pad.make(0, 0, S)).is_empty() and g.held_by == 0, g.state)


func test_stampede_can_be_jumped() -> void:
	versus(40.0)
	special(1)
	both(null, null, 12)
	both(null, Pad.make(0, 0, J), 14)
	var caught := not await_event("grab", 40).is_empty()
	check("a full hop goes over him", not caught, f.label())
	versus(-20.0)
	f.x = 0.0
	special(1)
	check("nobody behind him gets caught", await_event("grab", 60).is_empty(), f.label())
	check("he pays for a miss", f.move_id == "sspecial" and f.state_frame >= 60, f.label())


func test_stampede_stays_on_the_floor() -> void:
	versus(-60.0)
	f.x = 0.0
	special(1)
	both(null, null, 78)
	check("a miss takes him 45 to 65 units", f.x > 45.0 and f.x < 65.0, f.x)
	both(null, null, 30)
	check("...and he is free after that", f.state == "wait", f.label())


func test_stampede_in_the_air() -> void:
	versus(80.0)
	aloft(76.0, 90.0)
	var from: float = f.x
	special(1)
	both(null, null, 45)
	check("in the air it carries him 30 to 60 units", f.x - from > 30.0 and f.x - from < 60.0, f.x - from)
	check("...hardly falling", f.y > 78.0, f.y)
	both(null, null, 45)
	check("...and he is not helpless", f.state == "fall", f.label())
	special(1)
	check("...but has used it up", f.move_id != "sspecial", f.label())
	f.y = 0.4
	both(null, null, 60)
	special(1)
	check("on the floor he has it again", f.move_id == "sspecial", f.label())


## Both of them steer. Whoever hangs there pushes as well, but not as hard.
func test_stampede_steering() -> void:
	var ends := []
	for q in [[0.0, 0.0], [1.0, 0.0], [-1.0, 0.0], [1.0, -1.0], [0.0, 1.0]]:
		versus(20.0)
		f.x = -30.0
		g.x = -10.0
		special(1)
		await_event("grab", 50)
		await_event("quake", 80, Pad.make(q[0], 0), Pad.make(q[1], 0))
		ends.append(f.x)
	check("the stick takes them on or back", ends[1] > ends[0] + 12.0 and ends[2] < ends[0] - 12.0, ends)
	check("the victim pushes against it", ends[3] < ends[1] - 5.0, ends)
	check("...but not as hard", ends[3] > ends[0] + 4.0 and ends[4] < ends[1] - 5.0, ends)


## Over the edge with somebody: both are out, and it is his knockout, like everything that ends a fight.
func test_stampede_over_the_edge() -> void:
	versus(20.0)
	f.x = 40.0
	g.x = 56.0
	special(1)
	await_event("grab", 50)
	var out := []
	for i in 260:
		both(Pad.make(1, 0))
		for e in w.events:
			if e.type == "ko":
				out.append(e.victim)
	check("both go down with it", 0 in out and 1 in out, out)
	check("nobody hangs on at the edge", f.holding < 0 and g.held_by < 0, [f.holding, g.held_by])


func test_stampede_armor() -> void:
	for q in [[25.0, true], [70.0, false]]:
		versus(24.0)
		var poke: Dictionary = g.character.moves.jab.duplicate(true)
		for h in poke.hitboxes:
			h.bkb = q[0]
			h.kbg = 0.0
			h.active = [1, 20]
		g.character.moves.jab = poke
		special(1)
		both(null, null, 15)
		both(null, Pad.make(0, 0, A))
		var took := not await_event("grab", 25).is_empty()
		check("he %s a blow of %d" % ["runs through" if q[1] else "is stopped by", q[0]], took == q[1], f.label())


func test_stampede_finishes() -> void:
	check("it finishes Flak at 150", finishes("flak", 150.0, 30.0, 1, 0))
	check("...not at 90", not finishes("flak", 90.0, 30.0, 1, 0))


# --- Twister ---

func test_twister_connects() -> void:
	for id in CAST:
		for gap in [5.0, 9.0, -6.0, -9.0]:
			for percent in [0.0, 80.0]:
				versus(gap, id)
				g.percent = percent
				special(0, 1)
				var got := []
				for i in 70:
					both()
					for e in w.events:
						if e.type == "hit":
							got.append(e.damage)
				check("all four hit %s at %d, %d%%" % [id, gap, percent], got.size() == 4, got)
				check("...and send him off", g.state in ["launched", "tumble", "hurt_air", "knockdown", "down", "hurt_ground"] or absf(g.x - f.x) > 14.0, [g.label(), g.x])


func test_twister_connects_in_the_air() -> void:
	for id in CAST:
		for gap in [6.0, -6.0]:
			versus(gap, id)
			aloft(0.0, 40.0)
			g._leave_ground()
			g._set_state("fall", 0)
			g.x = gap
			g.y = 41.0
			g.vy = 0.0
			special(0, 1)
			var got := 0
			for i in 80:
				both()
				got += w.events.filter(func(e): return e.type == "hit").size()
			check("in the air it catches %s at %d all the way" % [id, gap], got == 4, got)


func test_twister_on_the_floor() -> void:
	versus(-80.0)
	f.x = -20.0
	special(0, 1)
	both(Pad.make(1, 0), null, 40)
	check("on the floor he stays there, and slides with the stick", f.grounded and f.x > 0.0 and f.x < 30.0, [f.x, f.y])
	both(null, null, 30)
	check("...and is free afterwards", f.state == "wait", f.label())
	versus(-80.0)
	f.x = f.x + 58.0
	special(0, 1)
	both(Pad.make(1, 0), null, 40)
	check("the stick can take him over the edge", f.x > 58.0, [f.x, f.state])


func test_twister_as_a_way_back() -> void:
	versus(80.0)
	aloft(0.0, 60.0)
	special(0, 1)
	var top: float = f.y
	for i in 60:
		both()
		top = maxf(top, f.y)
	check("in the air it lifts him 35 to 50 units", top - 60.0 > 35.0 and top - 60.0 < 50.0, top - 60.0)
	check("...and leaves him helpless", f.state == "helpless", f.label())
	for side in [1, -1]:
		versus(80.0)
		g.x = 0.0
		aloft(118.0 * side, -20.0)
		f.jumps_used = 9
		special(-0.5 * side, 0.85)
		for i in 70:
			if f.ledge >= 0 or f.grounded:
				break
			both(Pad.make(-side, 0))
		check("it brings him back from far beside the stage, side %d" % side, f.ledge >= 0 or f.grounded, [f.label(), f.x, f.y])


# --- Top Rope ---

func test_top_rope() -> void:
	for id in CAST:
		for side in [1, -1]:
			versus(5.0 * side, id)
			f.facing = side
			special(0, -1)
			var up := await_event("hit", 20)
			check("the leap hits %s, side %d" % [id, side], not up.is_empty() and up.move == "dspecial", up)
			var seen := {}
			for i in 60:
				both()
				seen[f.move_id] = true
			check("...then he drops, and lands on his elbow", seen.has("dspecial_drop") and seen.has("dspecial_land"), seen.keys())


func test_top_rope_from_above() -> void:
	for id in CAST:
		for gap in [0.0, 5.0, -5.0]:
			versus(gap, id)
			aloft(0.0, 44.0)
			special(0, -1)
			var e := await_event("hit", 40)
			check("straight down onto %s at %d" % [id, gap], not e.is_empty() and e.move == "dspecial_drop", e)
	versus(3.0)
	aloft(0.0, 44.0)
	special(0, -1)
	var hits := []
	for i in 60:
		both()
		for e in w.events:
			if e.type == "hit":
				hits.append(e.move)
	check("whoever got the elbow does not get the floor as well", hits == ["dspecial_drop"], hits)


func test_top_rope_shakes_the_floor() -> void:
	for id in CAST:
		for gap in [22.0, -15.0]:
			versus(gap, id)
			aloft(0.0, 34.0)
			special(0, -1)
			var e := await_event("hit", 50)
			check("the floor throws %s at %d into the air" % [id, gap], not e.is_empty() and e.move == "dspecial_land", e)
	versus(40.0)
	aloft(0.0, 34.0)
	special(0, -1)
	var q := await_event("quake", 50)
	check("it is felt when he lands", not q.is_empty() and near(q.y, 0.0), q)
	check("...and further away it does nothing", await_event("hit", 20).is_empty())
	versus(80.0)
	aloft(0.0, 34.0)
	special(0, -1)
	await_event("quake", 50)
	both(null, null, 40)
	check("he lies there for a while", f.move_id == "dspecial_land", f.label())


func test_top_rope_over_nothing() -> void:
	versus(80.0)
	aloft(150.0, 20.0)
	special(0, -1)
	var out := false
	for i in 120:
		both()
		out = out or w.events.any(func(e): return e.type == "ko" and e.victim == 0)
	check("beside the stage it is the end of him", out, f.label())


# --- All of them ---

func test_keeper_remembers() -> void:
	versus(80.0)
	both(Pad.make(0, 0, B), null, 40)
	both(Pad.make(0, 0, B | S))
	var keeper = Keeper.new(w)
	var kept: int = f.special.kept
	var then = keeper.save()
	var hash_then: int = w.state_hash()
	both(null, null, 30)
	both(Pad.make(0, 0, B), null, 20)
	keeper.restore(then)
	check("what he has put away is part of a saved state", f.special.kept == kept and kept > 0 and w.state_hash() == hash_then, [f.special.kept, kept])


func test_computer_knows_them() -> void:
	versus(80.0)
	var known: Dictionary = Cpu.learn(w.data, f.character)
	check("the computer counts the charge as the slam it ends in", known.ground.sspecial.takes and known.ground.sspecial.damage >= 12.0, known.ground.sspecial)
	check("...knows the drop from above", known.air.has("dspecial") and known.air.dspecial.reach.position.y < -20.0, known.air.keys())
	check("...and how high he gets", known.rise > 35.0, known.rise)
	for other in ["flak", "halvard", "talon", "yuzu"]:
		check("%s has no such drop" % other, not Cpu.learn(w.data, GameData.load_character(other)).air.has("dspecial"))


func test_faces_exist() -> void:
	var book: Dictionary = Face.book()
	for id in book.fighters:
		var moves: Dictionary = GameData.load_character(id).moves
		for m in book.fighters[id].get("moves", {}):
			check("%s: %s is a move" % [id, m], moves.has(m))
			var last := 0
			for step in book.fighters[id].moves[m]:
				check("...%s is a mood, in order" % step[1], book.moods.has(step[1]) and step[0] > last, step)
				last = step[0]
