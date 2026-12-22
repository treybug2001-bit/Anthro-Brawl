extends "res://tests/combat_base.gd"
## Halvard's specials: Gatebreaker, Pack Hunt, Moonrise and Bite Back. Run:
##   Godot --headless --path . --script res://tests/run_halvard_specials_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu"]
const WAYS := {"nspecial": Vector2(0, 0), "sspecial": Vector2(1, 0), "uspecial": Vector2(0, 1), "dspecial": Vector2(0, -1)}
const STICK := {"": 0.0, "up": 1.0, "down": -1.0}
## What the last hit of each number of quarter-full charges has to do at least, on the blade.
const HEAVIER := [7.0, 12.0, 17.0, 22.0, 28.0]


func _init() -> void:
	who = "halvard"


## Up in the air with nothing below him for a while.
func aloft(px := 0.0, py := 90.0) -> void:
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = px
	f.y = py
	f.vy = 0.0


## Runs on and returns every event of these kinds.
func watch(kinds: Array, frames: int, p = null, q = null) -> Array:
	var out := []
	for i in frames:
		both(p, q)
		for e in w.events:
			if e.type in kinds:
				var seen: Dictionary = e.duplicate()
				seen.frame = f.state_frame
				seen.tick = i
				seen.move = f.move_id
				out.append(seen)
	return out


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
	versus(80.0)
	both(Pad.make(0, 1))
	both(Pad.make(0, 1, B))
	check("up, then special a frame later, is still Moonrise", f.move_id == "uspecial", f.label())


# --- Gatebreaker ---

## Holds special for this many frames and lets go. Returns the frame it hit on, or -1.
func break_gate(held: int, gap := 9.0, target := "talon", side := 1) -> int:
	versus(gap * side, target)
	f.facing = side
	g.facing = -side
	both(Pad.make(0, 0, B), null, maxi(held, 1))
	for i in 60:
		for e in w.events:
			if e.type == "hit":
				return maxi(held, 1) + i
		both()
	return -1


func test_gatebreaker_grows() -> void:
	var first := break_gate(1)
	check("a tap strikes within 18 frames", first >= 14 and first <= 18, first)
	var last := 0.0
	for level in 5:
		for side in [1, -1]:
			var n := break_gate(12 + 30 * level, 9.0, "talon", side)
			check("held %d frames it does %d damage, side %d" % [30 * level, HEAVIER[level], side], n > 0 and near(g.percent, HEAVIER[level]), [n, g.percent])
		check("...and sends further each time", w.report.knockback > last, [last, w.report.knockback])
		last = w.report.knockback
	versus(60.0)
	both(Pad.make(0, 0, B))
	var flashes := watch(["wound"], 200, Pad.make(0, 0, B))
	check("it flashes each time it gets heavier", flashes.size() == 4 and flashes[1].tick - flashes[0].tick == 30, flashes.map(func(e): return e.tick))
	check("...and says when it is full", flashes[3].full and not flashes[2].full, flashes)
	check("...which is when it strikes by itself", f.state == "wait" and flashes[3].move == "nspecial_cut", [f.state, flashes[3].move])


func test_gatebreaker_breaks_shields() -> void:
	for held in [1, 132]:
		versus(9.0, "talon")
		both(Pad.make(0, 0, B), null, held)
		for i in 60:
			both(null, Pad.make(0, 0, S))
			if g.state != "shield" and g.state != "shield_on" and i > 3:
				break
		if held == 1:
			check("a tap takes more than half of a shield", g.state == "shield_stun" and g.shield_hp < 30.0 and g.shield_hp > 0.0, [g.state, g.shield_hp])
		else:
			both(null, Pad.make(0, 0, S), 12)
			check("full, it breaks a fresh one", g.shield_hp <= 0.0 or g.state.begins_with("shield_break") or g.state == "dizzy", [g.state, g.shield_hp])
			check("...without a scratch behind it", near(g.percent, 0.0), g.percent)


func test_gatebreaker_can_be_stopped() -> void:
	versus(9.0)
	both(Pad.make(0, 0, B), null, 60)
	check("it is winding up", f.special.wound > 40 and f.move_id == "nspecial", f.special.wound)
	var p = Pad.make(0, 0, B)
	both(p, Pad.make(0, 0, A))
	both(p, null, 8)
	check("a hit stops it", f.percent > 0.0 and f.move_id != "nspecial", [f.percent, f.label()])
	both(null, null, 40)
	check("...and nothing of it is left", f.special.wound == 0, f.special.wound)
	var n := break_gate(1)
	check("...the next one starts afresh", n > 0 and near(g.percent, HEAVIER[0]), g.percent)
	for px in [0.0, 200.0]:
		versus(400.0)
		aloft(0.0, 30.0)
		both(Pad.make(0, 0, B), null, 70)
		check("begun in the air it goes on after the landing", f.grounded and f.move_id == "nspecial" and f.special.wound == 59, [f.label(), f.special.wound])


# --- Pack Hunt ---

## The cuts he makes and hits when each next one is asked for this many frames into the last.
func hunt(ways: Array, at: int, gap: float, target: String, pc: float, side := 1, stick := Vector2.ZERO, button := B) -> Dictionary:
	versus(gap * side, target)
	f.facing = side
	g.facing = -side
	g.percent = pc
	both(Pad.make(side, 0, B))
	var out := {"cuts": [f.move_id], "hits": 0, "chain": 0, "damage": 0.0}
	var part := 0
	var was: String = f.move_id
	for i in 260:
		var p = Pad.new()
		if part < ways.size() and f.hitlag == 0 and f.state_frame == at:
			p = Pad.make(0, STICK[ways[part]], button)
			part += 1
		both(p, Pad.make(stick.x * side, stick.y) if g.hitlag % 2 == 1 else null)
		if f.move_id != was:
			was = f.move_id
			if was != "":
				out.cuts.append(was)
		for e in w.events:
			if e.type == "hit":
				out.hits += 1
				out.chain = w.report.hits
				out.last = f.move_id
				out.knockback = w.report.knockback
		if f.state == "wait" and g.hitstun == 0 and g.hitlag == 0:
			break
	out.damage = g.percent - pc
	out.gap = (g.x - f.x) * side
	return out


func test_hunt_goes_on() -> void:
	var one := hunt([], 10, 11.0, "talon", 0.0)
	check("one press, one cut", one.cuts == ["sspecial"] and one.hits == 1, one)
	var ways := {
		["", "", ""]: ["sspecial", "sspecial_2", "sspecial_3", "sspecial_4"],
		["up", "up", "up"]: ["sspecial", "sspecial_2_up", "sspecial_3_up", "sspecial_4_up"],
		["down", "down", "down"]: ["sspecial", "sspecial_2", "sspecial_3_down", "sspecial_4_down"],
		["up", "down", ""]: ["sspecial", "sspecial_2_up", "sspecial_3_down", "sspecial_4"],
		["", "up", "down"]: ["sspecial", "sspecial_2", "sspecial_3_up", "sspecial_4_down"],
	}
	for way in ways:
		for button in [A, B]:
			for side in [1, -1]:
				var got := hunt(way, 12, 40.0, "talon", 0.0, side, Vector2.ZERO, button)
				check("the stick picks the cuts: %s" % [way], got.cuts == ways[way], got.cuts)
	var early := hunt(["", "", ""], 3, 11.0, "talon", 0.0)
	check("a press before the cut is remembered", early.cuts.size() == 4, early.cuts)
	var late := hunt([""], 26, 40.0, "talon", 0.0)
	check("a press after it is too late", late.cuts == ["sspecial"], late.cuts)
	for every in [2, 5, 9]:
		versus(11.0, "talon")
		both(Pad.make(1, 0, B))
		var seen := {}
		for i in 110:
			seen[f.move_id] = true
			both(Pad.make(1, 0, B if i % every == 0 else 0))
			if f.move_id == "" or (f.move_id == "sspecial" and seen.size() > 1):
				break
		check("mashing every %d frames gives all four" % every, seen.has("sspecial_4"), seen.keys())


## The whole point of it: once the first one hits, so do the others.
func test_hunt_connects() -> void:
	for way in [["", "", ""], ["up", "up", "up"]]:
		for target in CAST:
			var worst := []
			for pc in [0.0, 30.0, 60.0, 90.0, 120.0]:
				for gap in [6.0, 10.0, 14.0]:
					for side in [1, -1]:
						var got := hunt(way, 5, gap, target, pc, side)
						if got.hits != 4 or got.chain != 4:
							worst.append([pc, gap, side, got.hits, got.chain])
			check("%s on %s: all four hit, without a way out" % [way, target], worst.is_empty(), worst.slice(0, 5))
	for target in ["flak", "talon", "yuzu"]:
		var full := 0
		for pc in [0.0, 30.0, 60.0, 90.0]:
			for gap in [6.0, 10.0, 14.0]:
				full += 1 if hunt(["", "down", "down"], 5, gap, target, pc).hits == 8 else 0
		check("the low flurry gets all eight hits in on %s" % target, full == 12, full)
	var side := hunt(["", "", ""], 5, 10.0, "talon", 0.0)
	var up := hunt(["up", "up", "up"], 5, 10.0, "talon", 0.0)
	check("ending ahead does more damage", side.damage > up.damage and side.damage >= 25.0 and side.damage <= 36.0, [side.damage, up.damage])
	versus(10.0, "talon")


func test_hunt_leaves_them_in_front() -> void:
	var behind := []
	for pc in [0.0, 60.0, 120.0]:
		for gap in [6.0, 12.0]:
			for stick in [Vector2(-1, 0), Vector2(-0.707, 0.707), Vector2(-0.707, -0.707)]:
				var got := hunt(["", "", ""], 5, gap, "halvard", pc, 1, stick)
				if got.gap < 0.0:
					behind.append([pc, gap, stick, got.gap])
	check("steering never puts the target behind him", behind.is_empty(), behind.slice(0, 4))


func test_hunt_in_the_air() -> void:
	versus(400.0)
	aloft()
	both(Pad.make(1, 0, B))
	check("the first cut of a jump lifts him", f.vy > 0.5, f.vy)
	var top: float = f.y
	for i in 40:
		both()
		top = maxf(top, f.y)
	check("...a little", top - 90.0 > 4.0 and top - 90.0 < 14.0, top - 90.0)
	both(null, null, 4)
	both(Pad.make(1, 0, B))
	check("the next one does not", f.move_id == "sspecial" and f.vy < -0.5, [f.label(), f.vy])
	versus(400.0)
	aloft(100.0, 110.0)
	var low := INF
	for i in 130:
		both(Pad.make(1.0 if f.move_id == "" else 0.0, 0, B if i % 4 == 0 else 0))
		low = minf(low, f.y)
	check("he cannot stay up there by cutting", low < 20.0, low)
	for target in ["halvard", "talon", "yuzu"]:
		for pc in [20.0, 80.0]:
			versus(9.0, target)
			aloft(0.0, 60.0)
			g._leave_ground()
			g._set_state("fall", 0)
			g.y = 60.0
			g.percent = pc
			both(Pad.make(1, 0, B))
			var hits := 0
			for i in 130:
				both(Pad.make(0, 0, B if i % 3 == 0 else 0))
				hits += w.events.filter(func(e): return e.type == "hit").size()
				if f.move_id == "":
					break
			check("up there the first two hit %s at %d%%" % [target, pc], hits >= 2, hits)


# --- Moonrise ---

func test_moonrise_hits() -> void:
	for target in CAST:
		for side in [1, -1]:
			versus(5.0 * side, target)
			f.facing = side
			both(Pad.make(0, 1, B))
			var got := watch(["hit"], 40)
			check("next to %s it hits once, hard, side %d" % [target, side], got.size() == 1 and g.percent >= 10.0, [got.size(), g.percent])
	versus(18.5, "talon")
	both(Pad.make(0, 1, B))
	watch(["hit"], 40)
	var tip: float = g.percent
	check("the tip does 13", near(tip, 13.0), tip)
	versus(4.0, "talon")
	g._leave_ground()
	g._set_state("fall", 0)
	g.a = g.a.duplicate()
	g.a.gravity = 0.0
	g.y = 30.0
	both(Pad.make(0, 1, B))
	watch(["hit"], 40)
	check("further up it is weaker", g.percent > 4.0 and g.percent < 10.0, g.percent)
	versus(7.0)
	both(Pad.make(0, 1, B), Pad.make(0, 0, A))
	both(null, null, 12)
	check("nothing hits him as he takes off", near(f.percent, 0.0) and g.percent > 0.0, [f.percent, g.percent])


## How high, how far, and what comes after. where is the stick once he has started.
func moonrise(where: Vector2, from_air := false) -> Dictionary:
	versus(400.0)
	f.x = 0.0
	if from_air:
		aloft(0.0, 90.0)
	var x0: float = f.x
	var y0: float = f.y
	both(Pad.make(0, 1, B))
	var out := {"up": 0.0, "x": 0.0, "facing": 1}
	for i in 41:
		both(Pad.make(where.x, where.y))
		if f.y - y0 > out.up:
			out.up = f.y - y0
			out.x = f.x - x0
	out.facing = f.facing
	return out


func test_moonrise_flight() -> void:
	var straight := moonrise(Vector2(0, 1))
	check("it takes him high", straight.up > 42.0 and straight.up < 62.0, straight)
	var from_air := moonrise(Vector2(0, 1), true)
	check("...just as high from the air", absf(from_air.up - straight.up) < 3.0, [from_air.up, straight.up])
	var ahead := moonrise(Vector2(0.9, 0.3))
	check("the stick leans it", ahead.x > straight.x + 8.0 and ahead.up > 38.0, [straight, ahead])
	var back := moonrise(Vector2(-0.9, 0.3))
	check("...and turns him around", back.facing == -1 and near(back.x, -ahead.x, 0.5), [back, ahead])
	versus(400.0)
	both(Pad.make(0, 1, B))
	both(null, null, 45)
	check("after it he can only fall", f.state == "helpless", f.state)
	var n := 0
	while not f.grounded and n < 200:
		both(Pad.make(0, 0, J | A))
		n += 1
	check("...whatever he presses", f.grounded and f.jumps_used >= 0 and f.state == "landing_special", f.state)
	n = 0
	while f.state == "landing_special" and n < 60:
		both()
		n += 1
	check("...and he lands with 18 frames of lag", n >= 18 and n <= 19, n)


func test_moonrise_finds_the_ledge() -> void:
	for side in [1, -1]:
		for from in [Vector2(74, -40), Vector2(80, -45), Vector2(86, -38), Vector2(76, -20)]:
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


# --- Bite Back ---

## Somebody hits him while he waits. Returns the damage they would have done.
func bait(id: String, pad_, gap: float, side: int, wait := 4) -> float:
	versus(gap * side, id)
	f.facing = side
	g.facing = -side
	if pad_ is String:
		g.x = (gap + 40.0) * side
		both(null, Pad.make(-side, 0), 11)
		both(Pad.make(0, -1, B), Pad.make(-side, 0, A))
	else:
		both(Pad.make(0, -1, B))
		both(null, null, wait)
		both(null, Pad.make(pad_.x * -side, pad_.y, A))
	for i in 40:
		if w.events.any(func(e): return e.type == "counter"):
			return f.special.owed
		both()
	return -1.0


func test_bite_back_answers() -> void:
	var ground := {"jab": Vector2(0, 0), "ftilt": Vector2(0.5, 0), "utilt": Vector2(0, 0.5), "dtilt": Vector2(0, -0.5), "fsmash": Vector2(1, 0), "usmash": Vector2(0, 1), "dsmash": Vector2(0, -1)}
	for id in CAST:
		for m in ground:
			for side in [1, -1]:
				var owed := -1.0
				for gap in [7.0, 5.0, 10.0]:
					owed = bait(id, ground[m], gap, side)
					if owed >= 0.0:
						break
				if owed < 0.0:
					# A smash straight up may pass him by.
					check("%s of %s is answered" % [m, id], m == "usmash", f.label())
					continue
				check("%s of %s does nothing to him" % [m, id], near(f.percent, 0.0) and f.move_id == "dspecial_hit", [f.percent, f.label()])
				check("...both freeze for a moment", f.hitlag >= 10 and g.hitlag >= 10, [f.hitlag, g.hitlag])
				var before: float = g.percent
				both(null, null, 34)
				var back: float = g.percent - before
				check("...and it comes back harder", back >= maxf(owed * 1.2, 7.0) - 0.01 and back <= maxf(owed * 1.2, 9.0) + 0.01, [owed, back])
				check("...to the right side", signf(g.x - f.x) == side, g.x - f.x)


func test_bite_back_from_behind() -> void:
	versus(-7.0, "talon")
	f.facing = 1
	g.facing = 1
	both(Pad.make(0, -1, B), null, 5)
	both(null, Pad.make(0, 0, A))
	watch(["counter"], 20)
	both(null, null, 20)
	check("hit in the back he turns around for it", f.facing == -1 and g.percent >= 7.0 and near(f.percent, 0.0), [f.facing, g.percent, f.percent])


func test_bite_back_has_limits() -> void:
	versus(7.0)
	both(null, Pad.make(0, 0, A))
	both(Pad.make(0, -1, B))
	both(null, null, 6)
	check("too late, and he is simply hit", f.percent > 0.0 and g.percent < 0.01, [f.percent, g.percent])
	versus(7.0)
	both(Pad.make(0, -1, B))
	both(null, null, 30)
	both(null, Pad.make(0, 0, A))
	both(null, null, 6)
	check("too early, and he is hit as well", f.percent > 0.0 and g.percent < 0.01, [f.percent, g.percent, f.label()])
	versus(8.0)
	both(Pad.make(0, -1, B))
	both(null, null, 2)
	both(null, Pad.make(0, 0, Pad.GRAB), 12)
	check("a grab goes right through it", f.held_by == 1 or f.state.begins_with("held"), [f.state, g.state])
	versus(80.0)
	both(Pad.make(0, -1, B))
	both(null, null, 50)
	check("if nobody comes he stands there open", f.move_id == "dspecial" and not f.special.stands_ready(), f.label())
	both(null, null, 8)
	check("...and then it is over", f.state == "wait", f.state)


func test_bite_back_and_projectiles() -> void:
	for q in [["yuzu", 24.0], ["flak", 24.0]]:
		versus(q[1], q[0])
		both(null, Pad.make(0, 0, B))
		both(Pad.make(0, -1, B))
		var met := false
		for i in 30:
			both()
			if w.events.any(func(e): return e.type == "counter"):
				met = true
				break
		check("a shot from %s does nothing to him while he waits" % q[0], near(f.percent, 0.0) and met, [f.percent, f.label()])
		check("...and only he freezes for it", g.hitlag == 0 and f.hitlag > 0, [f.hitlag, g.hitlag])


func test_bite_back_in_the_air() -> void:
	versus(400.0)
	aloft(0.0, 90.0)
	f.vy = -2.0
	both(Pad.make(0, -1, B))
	both(null, null, 20)
	check("in the air it catches his fall", f.vy > -1.3 and f.y > 58.0, [f.vy, f.y])
	versus(7.0)
	for q in [f, g]:
		q._leave_ground()
		q._set_state("fall", 0)
		q.y = 60.0
		q.vy = 0.0
	g.a = g.a.duplicate()
	g.a.gravity = 0.04
	both(Pad.make(0, -1, B))
	both(null, null, 3)
	both(null, Pad.make(0, 0, A))
	both(null, null, 50)
	check("...and works there too", near(f.percent, 0.0) and g.percent >= 7.0, [f.percent, g.percent])


# --- Everything around them ---

func test_dummy_uses_them() -> void:
	for id in WAYS:
		versus(40.0, "halvard")
		w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "attack": id}
		var seen := {}
		for i in 400:
			both()
			seen[g.move_id] = true
		check("the training dummy uses %s" % id, seen.has(id), seen.keys())


func test_replays_exactly() -> void:
	var logs := []
	for run in 2:
		versus(12.0, "halvard")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var pads := [Pad.new(), Pad.new()]
		var log := []
		var seen := {}
		for i in 6000:
			for k in 2:
				if rng.randf() < 0.16:
					var way: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0, 0)][rng.randi() % 6]
					pads[k] = Pad.make(way.x, way.y, [B, B, A, 0][rng.randi() % 4])
			if i % 300 == 0:
				for q in [f, g]:
					q.respawn()
					q.x = -6.0 if q == f else 6.0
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
	check("...and it replays exactly", logs[0] == logs[1], logs)
