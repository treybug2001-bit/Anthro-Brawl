extends "res://tests/combat_base.gd"
## Marshal Talon's specials: War Eagle, Shock Charge, Airlift and Dive Bomb. Run:
##   Godot --headless --path . --script res://tests/run_talon_specials_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu"]
const WAYS := {"nspecial": Vector2(0, 0), "sspecial": Vector2(1, 0), "uspecial": Vector2(0, 1), "dspecial": Vector2(0, -1)}


func _init() -> void:
	who = "talon"


## Up in the air with nothing below him for a while.
func aloft(px := 0.0, py := 90.0) -> void:
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = px
	f.y = py
	f.vy = 0.0


## The other one floats at this offset from him, and stays there.
func floating(at: Vector2, id := "flak") -> void:
	versus(at.x, id)
	aloft()
	g._leave_ground()
	g._set_state("fall", 0)
	g.a = g.a.duplicate()
	g.a.gravity = 0.0
	g.vy = 0.0
	g.x = at.x
	g.y = f.y + at.y


## Runs on until this kind of event, and returns it, or nothing.
func await_event(kind: String, limit := 90, p = null, q = null) -> Dictionary:
	for i in limit:
		both(p, q)
		for e in w.events:
			if e.type == kind:
				return e
	return {}


# --- Choosing one ---

func test_inputs() -> void:
	for id in WAYS:
		versus(80.0)
		both(Pad.make(WAYS[id].x, WAYS[id].y, B))
		check("on the ground: %s" % id, f.move_id == id and f.state == "attack", f.label())
		versus(80.0)
		aloft()
		both(Pad.make(WAYS[id].x, WAYS[id].y, B))
		check("in the air: %s" % id, f.move_id == id and f.state == "air_attack", f.label())
	for id in ["sspecial", "uspecial"]:
		versus(80.0)
		both(Pad.make(-0.75, WAYS[id].y * 0.75, B))
		check("%s turns to the stick" % id, f.move_id == id and f.facing == -1, [f.label(), f.facing])


# --- War Eagle ---

func test_war_eagle_hits_hard() -> void:
	for id in CAST:
		for side in [1, -1]:
			for gap in [7.0, 14.0, 22.0, 30.0]:
				versus(gap * side, id)
				f.facing = side
				g.facing = -side
				both(Pad.make(0, 0, B))
				var e := await_event("hit", 70)
				check("it reaches %s %d ahead, side %d" % [id, gap, side], not e.is_empty() and e.side == side, w.report)
				if gap == 7.0 and side == 1:
					check("...on frame 52, for 25 or more", f.state_frame == 52 and e.damage >= 25.0, [f.state_frame, e.damage])
	versus(12.0, "halvard")
	g.percent = 60.0
	both(Pad.make(0, 0, B))
	check("it finishes a middleweight at 60 from the middle of the stage", not await_event("ko", 160).is_empty(), w.report)
	versus(12.0, "halvard")
	both(Pad.make(0, 0, B))
	await_event("hit", 70)
	check("...but nobody at 0", w.report.damage >= 25.0 and not w.report.lethal, w.report)


func test_war_eagle_turns() -> void:
	versus(-14.0)
	both(Pad.make(0, 0, B))
	both(Pad.make(-1, 0), null, 4)
	check("the stick pulled back early turns him", f.move_id == "nspecial" and f.facing == -1, [f.label(), f.facing])
	both(Pad.make(1, 0), null, 4)
	check("...but only once", f.facing == -1, f.facing)
	var e := await_event("hit", 70)
	check("...and it hits there", not e.is_empty() and e.side == -1, w.report)
	versus(-14.0)
	both(Pad.make(0, 0, B))
	both(null, null, 20)
	both(Pad.make(-1, 0), null, 10)
	check("later on it no longer does", f.facing == 1, f.facing)


func test_war_eagle_can_be_stopped() -> void:
	versus(8.0)
	both(Pad.make(0, 0, B))
	both(null, null, 20)
	both(null, Pad.make(0, 0, A))
	var e := await_event("hit", 20)
	check("a jab stops it", not e.is_empty() and e.victim == 0 and f.move_id != "nspecial", f.label())
	versus(12.0)
	both(Pad.make(0, 0, B))
	both(null, null, 30)
	var guard = Pad.make(0, 0, Pad.SHIELD_L)
	var s := await_event("shield", 40, null, guard)
	check("a shield holds it off, and just survives", not s.is_empty() and g.state != "shield_break" and g.shield_hp < 34.0, [g.state, g.shield_hp])


func test_war_eagle_in_the_air() -> void:
	versus(60.0)
	aloft(0.0, 24.0)
	both(Pad.make(0, 0, B))
	var grounded_at := -1
	for i in 100:
		both()
		if f.grounded and grounded_at < 0:
			grounded_at = f.state_frame
			check("landing in the middle of it does not stop it", f.move_id == "nspecial" and f.state == "attack", f.label())
		if f.move.is_empty():
			break
	check("he sinks slowly while he winds up", grounded_at > 16, grounded_at)
	floating(Vector2(12, 0))
	both(Pad.make(0, 0, B))
	for i in 55:
		g.y = f.y
		both()
		if not w.report.is_empty():
			break
	check("it hits in the air too", not w.report.is_empty() and w.report.damage >= 23.0, w.report)


# --- Shock Charge ---

func charge(gap: float, id := "flak", side := 1, percent := 0.0) -> bool:
	versus(gap * side, id)
	f.facing = side
	g.facing = -side
	g.percent = percent
	both(Pad.make(side, 0, B))
	for i in 60:
		both()
		if not w.report.is_empty():
			return true
	return false


func test_charge_turns_into_a_blow() -> void:
	for id in CAST:
		for side in [1, -1]:
			for gap in [8.0, 20.0, 40.0, 58.0]:
				var hit := charge(gap, id, side)
				check("it finds %s %d ahead, side %d" % [id, gap, side], hit and f.move_id == "sspecial_hit" and w.report.damage >= 9.0, [f.label(), w.report.get("damage")])
				check("...and sends him up", hit and w.report.angle > 75.0 and w.report.angle < 95.0, w.report.get("angle"))
	versus(66.0)
	f.x = -60.0
	both(Pad.make(1, 0, B))
	both(null, null, 60)
	check("nobody there: nothing happens", w.report.is_empty(), w.report)
	check("...but he has covered ground", f.x > -18.0 and f.x < 6.0, f.x)


func test_charge_starts_combos() -> void:
	for id in CAST:
		for pc in [0.0, 30.0, 60.0]:
			charge(24.0, id, 1, pc)
			for i in 120:
				if w.advantage() != null:
					break
				both()
			check("%s at %d: he can move well before him" % [id, pc], w.advantage() != null and w.advantage() >= 5, w.advantage())
			check("...and has him in front", g.x > f.x - 1.0, [f.x, g.x])


func test_charge_meets_a_shield() -> void:
	versus(26.0)
	both(Pad.make(1, 0, B))
	var guard = Pad.make(0, 0, Pad.SHIELD_L)
	var e := await_event("shield", 60, null, guard)
	check("a shield sets it off too, and stops the blow", not e.is_empty() and g.percent == 0.0, w.report)
	versus(26.0)
	g.invincible = 90
	both(Pad.make(1, 0, B))
	both(null, null, 30)
	check("he runs right through someone he cannot touch", f.move_id == "sspecial" and f.x > g.x, [f.label(), f.x, g.x])


func test_charge_at_the_edge() -> void:
	versus(-40.0)
	f.x = 55.0
	both(Pad.make(1, 0, B))
	both(null, null, 50)
	check("on the ground it stops at the edge", f.grounded and f.x <= 70.0, [f.x, f.state])


func test_charge_in_the_air() -> void:
	floating(Vector2(30, 0))
	both(Pad.make(1, 0, B))
	for i in 50:
		both()
		g.y = f.y if w.report.is_empty() else g.y
		if not w.report.is_empty():
			break
	check("in the air it comes down like a hammer", f.move_id == "sspecial_spike" and not w.report.is_empty() and w.report.angle > 270.0 or w.report.get("angle", 0.0) < 0.0, w.report)
	var from: float = g.y
	both(null, null, 50)
	check("...and he is not helpless after a hit", f.state != "helpless", f.state)
	check("...while the other one goes down", g.y < from - 15.0, [from, g.y])
	versus(60.0)
	aloft(-40.0, 120.0)
	both(Pad.make(1, 0, B))
	while f.state == "air_attack":
		both()
	check("with nobody there he can only fall", f.state == "helpless", f.state)
	check("...but has come a long way", f.x > 0.0, f.x)


# --- Airlift ---

func test_airlift_takes_them_up() -> void:
	for id in CAST:
		for side in [1, -1]:
			for at in [Vector2(6, 0), Vector2(8, 14), Vector2(3, 30)]:
				versus(at.x * side, id)
				f.facing = side
				g.facing = -side
				if at.y > 0.0:
					g._leave_ground()
					g._set_state("fall", 0)
					g.a = g.a.duplicate()
					g.a.gravity = 0.0
					g.vy = 0.0
					g.y = at.y
				both(Pad.make(0, 1, B))
				var e := await_event("grab", 40)
				check("it catches %s at %s, side %d" % [id, at, side], not e.is_empty() and f.state == "air_throw" and f.holding == 1 and g.held_by == 0, [f.label(), g.state])
				var from: float = f.y
				var off := 0.0
				while f.holding >= 0 and f.state_frame < 30:
					both()
					if f.holding >= 0 and f.state_frame >= 9:
						off = maxf(off, g.collar().distance_to(f.grip()))
				check("...has him by the collar the whole time", off < 2.5, off)
				check("...takes him up a little", f.y > from + 4.0, [from, f.y])
				check("...and kicks him away", g.percent >= 14.0 and f.holding < 0 and g.held_by < 0 and w.report.kind == "hit", w.report)
				for i in 12:
					both()
				check("...forward, and himself back", (g.x - f.x) * side > 6.0, [f.x, g.x])


func test_airlift_beats_shields() -> void:
	versus(6.0)
	var guard = Pad.make(0, 0, Pad.SHIELD_L)
	both(null, guard, 10)
	both(Pad.make(0, 1, B), guard)
	var e := await_event("grab", 40, null, guard)
	check("a shield is no help against it", not e.is_empty(), g.state)


func test_airlift_again() -> void:
	versus(6.0)
	both(Pad.make(0, 1, B))
	await_event("grab", 40)
	var n := 0
	while f.state == "air_throw" and n < 80:
		both()
		n += 1
	check("after a throw he is free", f.state in ["fall", "landing", "wait"], f.state)
	aloft(f.x, 60.0)
	both(Pad.make(0, 1, B))
	check("...and can do it again", f.move_id == "uspecial", f.label())


func test_airlift_flight() -> void:
	versus(400.0)
	both(Pad.make(0, 1, B))
	var up := 0.0
	for i in 61:
		both()
		up = maxf(up, f.y)
	check("it takes him high", up > 44.0 and up < 66.0, up)
	versus(400.0)
	aloft()
	both(Pad.make(0, 1, B))
	while f.state == "air_attack":
		both()
	check("without a catch he can only fall", f.state == "helpless", f.state)
	for way in [0.9, -0.9]:
		versus(400.0)
		both(Pad.make(0, 1, B))
		for i in 45:
			both(Pad.make(way, 0.3))
		check("the stick leans it %+.1f" % way, f.x * signf(way) > 12.0 and f.facing == int(signf(way)), [f.x, f.facing])


func test_airlift_finds_the_ledge() -> void:
	for side in [1, -1]:
		for from in [Vector2(74, -36), Vector2(80, -42), Vector2(88, -34), Vector2(76, -18), Vector2(96, -20)]:
			fresh()
			f._leave_ground()
			f._set_state("fall", 0)
			f.x = from.x * side
			f.y = from.y
			f.vy = 0.0
			f.facing = -side
			go(0, 1, B)
			for i in 90:
				go(-0.9 * side, 0.2)
				if f.ledge >= 0 or f.grounded:
					break
			check("from %s, side %d, it brings him back" % [from, side], f.ledge >= 0 or f.grounded, [f.state, f.x, f.y])


func test_airlift_edge_cases() -> void:
	# Knocked out of it by a third party is impossible with two, but a knockout while he holds somebody is not.
	versus(6.0)
	both(Pad.make(0, 1, B))
	await_event("grab", 40)
	g.respawn()
	both(null, null, 60)
	check("losing whom he holds ends well", f.holding < 0 and g.held_by < 0 and f.errors.is_empty(), [f.state, f.holding, f.errors])
	for id in CAST:
		versus(0.5, id)
		both(Pad.make(0, 1, B))
		await_event("grab", 40)
		var low := INF
		for i in 40:
			both()
			if g.held_by >= 0:
				for h in g.hurtboxes:
					low = minf(low, h.from.y)
		check("%s, picked up off the floor, never sinks into it" % id, low > -0.5, low)


# --- Dive Bomb ---

func test_dive_on_the_ground() -> void:
	for id in CAST:
		for side in [1, -1]:
			for gap in [10.0, 24.0, 44.0]:
				versus(gap * side, id)
				f.x = -20.0 * side
				g.x = (gap - 20.0) * side
				f.facing = side
				g.facing = -side
				both(Pad.make(0, -1, B))
				var e := await_event("hit", 50)
				check("it reaches %s %d ahead, side %d" % [id, gap, side], not e.is_empty() and e.side == side, [f.x, g.x])
	versus(12.0)
	both(Pad.make(0, -1, B))
	await_event("hit", 50)
	check("early on it hits harder", w.report.damage > f.character.moves.dspecial.hitboxes[-1].damage, w.report)
	versus(-40.0)
	f.x = 50.0
	both(Pad.make(0, -1, B))
	both(null, null, 56)
	check("it stops at the edge", f.grounded and f.x <= 70.0, [f.x, f.state])


func test_dive_from_the_air() -> void:
	versus(69.0)
	aloft(-40.0, 50.0)
	both(Pad.make(0, -1, B))
	both(null, null, 15)
	var from := Vector2(f.x, f.y)
	both(null, null, 5)
	var way := Vector2(f.x, f.y) - from
	check("it dives ahead and down", way.x > 6.0 and way.y < -8.0, way)
	var landed := false
	for i in 40:
		both()
		if f.move_id == "dspecial_land":
			landed = true
			break
	check("...and shakes the floor", landed and f.grounded, f.label())
	for side in [-1, 1]:
		for id in CAST:
			versus(0.0, id)
			f.x = -40.0
			aloft(-40.0, 50.0)
			g.x = 60.0
			both(Pad.make(0, -1, B))
			for i in 60:
				both()
				if f.move_id == "dspecial_land":
					break
			# He may have come down on a platform.
			g._stand_on(f.surface)
			g.x = f.x + 13.0 * side
			both(null, null, 2)
			check("the shock catches %s 13 away, side %d" % [id, side], not w.report.is_empty() and w.report.move == "Dive Bomb landing" and g.facing == -side, w.report)


func test_dive_over_an_edge() -> void:
	versus(0.0)
	aloft(60.0, 20.0)
	both(Pad.make(0, -1, B))
	both(null, null, 62)
	check("off the stage it ends and he can act again", f.state == "fall", f.state)
	fresh()
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = 92.0
	f.y = 6.0
	f.facing = -1
	go(0, -1, B)
	for i in 60:
		go()
		if f.ledge >= 0:
			break
	check("a dive at the ledge catches it", f.ledge >= 0 or f.grounded, [f.state, f.x, f.y])


# --- Everything around them ---

func test_dummy_uses_them() -> void:
	for id in WAYS:
		versus(40.0, "talon")
		w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "attack": id}
		var seen := {}
		for i in 400:
			both()
			seen[g.move_id] = true
		check("the training dummy uses %s" % id, seen.has(id), seen.keys())


func test_a_counter_answers_the_blow() -> void:
	versus(30.0, "halvard")
	both(Pad.make(1, 0, B))
	both(null, null, 14)
	both(null, Pad.make(0, -1, B))
	var e := await_event("counter", 40)
	check("a counter waits for the blow, not for the charge", not e.is_empty() and f.move_id == "sspecial_hit", [f.label(), g.label()])


func test_replays_exactly() -> void:
	var logs := []
	for run in 2:
		versus(12.0, "talon")
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var pads := [Pad.new(), Pad.new()]
		var log := []
		var seen := {}
		for i in 6000:
			for k in 2:
				if rng.randf() < 0.10:
					var way: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0, 0)][rng.randi() % 6]
					pads[k] = Pad.make(way.x, way.y, [B, B, J, 0][rng.randi() % 4])
			if i % 300 == 0:
				for q in [f, g]:
					q.respawn()
					q.x = -10.0 if q == f else 10.0
					q.facing = 1 if q == f else -1
					q._stand_on(0)
					q._set_state("wait", 0)
			w.step(pads)
			seen[f.move_id] = true
			seen[g.move_id] = true
			log.append(w.state_hash())
		logs.append(hash(log))
		rule_errors.append_array(g.errors)
		if run == 0:
			var unused: Array = f.character.moves.keys().filter(func(id): return id.contains("special") and not seen.has(id))
			check("two of him, mashing specials, use every one of their moves", unused.is_empty(), unused)
	check("...and play it back exactly", logs[0] == logs[1], logs)
