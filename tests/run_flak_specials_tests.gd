extends "res://tests/combat_base.gd"
## Flak's specials: Tracer, Barrel Roll, Afterburner and what the Shine sends back. Run:
##   Godot --headless --path . --script res://tests/run_flak_specials_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu"]
const WAYS := {"nspecial": Vector2(0, 0), "sspecial": Vector2(1, 0), "uspecial": Vector2(0, 1), "shine": Vector2(0, -1)}


## Up in the air with nothing below him for a while.
func aloft(px := 0.0, py := 90.0, still := false) -> void:
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = px
	f.y = py
	f.vy = 0.0
	if still:
		f.a = f.a.duplicate()
		f.a.gravity = 0.0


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
	check("up, then special a frame later, is still the Afterburner", f.move_id == "uspecial", f.label())


# --- Tracer ---

func test_tracer_stings() -> void:
	for target in CAST:
		for side in [1, -1]:
			for gap in [7.0, 20.0, 60.0]:
				versus(gap * side, target)
				f.facing = side
				g.facing = -side
				both(Pad.make(0, 0, B))
				var moved := false
				for i in 40:
					both()
					moved = moved or g.hitlag > 0 or f.hitlag > 0 or g.state != "wait" or not near(g.x, gap * side)
				check("one tap at %d stings %s once, side %d" % [gap, target, side], near(g.percent, 3.0), g.percent)
				check("...without a flinch or a freeze", not moved, [g.state, g.x])
	versus(30.0)
	both(Pad.make(0, 0, B))
	both(null, null, 6)
	both(null, Pad.make(1, 0, A))
	var id: String = g.move_id
	both(null, null, 9)
	check("it does not interrupt an attack", id != "" and g.move_id == id and g.percent > 0.0, [id, g.label(), g.percent])


func test_tracer_repeats() -> void:
	versus(150.0)
	both(Pad.make(0, 0, B))
	check("one press, one shot", watch(["shot"], 60).size() == 1)
	versus(150.0)
	var held := watch(["shot"], 65, Pad.make(0, 0, B))
	check("held, he fires every nine frames", held.size() == 7 and held[1].tick - held[0].tick == 9 and held[6].tick - held[5].tick == 9, held.map(func(e): return e.tick))
	check("...the first on frame 7", held[0].tick == 6, held[0].tick)
	versus(150.0)
	var taps := 0
	for i in 65:
		taps += watch(["shot"], 1, Pad.make(0, 0, B if i % 7 < 2 else 0)).size()
	check("tapping keeps it going as well", taps == 7, taps)
	both(null, null, 40)
	check("...until he stops", f.state == "wait" and w.projectiles.list.is_empty(), f.state)
	for late in 3:
		versus(150.0)
		both(Pad.make(0, 0, Pad.JUMP_X), null, 2)
		while f.grounded:
			both()
		both(null, null, late)
		var air_shots := 0
		while not f.grounded:
			air_shots += watch(["shot"], 1, Pad.make(0, 0, B)).size()
		check("two shots fit in a short hop, begun %d frames late" % late, air_shots == 2, air_shots)
	versus(40.0, "halvard")
	var before := 0.0
	var stings := []
	for i in 80:
		both(Pad.make(0, 0, B))
		if g.percent > before:
			stings.append(g.percent - before)
			before = g.percent
	var weaker := stings.size() >= 5
	for i in range(1, stings.size()):
		weaker = weaker and stings[i] < stings[i - 1]
	check("more shots hurt less and less", weaker, stings)


func test_tracer_and_others() -> void:
	versus(30.0)
	g._set_state("shield", 0)
	g.shield_hp = 60.0
	both(Pad.make(0, 0, B), Pad.make(0, 0, S))
	both(null, Pad.make(0, 0, S), 40)
	check("a shield stops it", near(g.percent, 0.0) and g.shield_hp < 56.0 and near(f.x, 0.0), [g.percent, g.shield_hp, f.x])
	versus(30.0)
	both(Pad.make(0, 0, B))
	for i in 40:
		var close: bool = w.projectiles.list.any(func(p): return g.x - p.x < 32.0)
		both(null, Pad.make(0, 0, A) if close and g.state == "wait" else null)
	check("an attack knocks it out of the air", near(g.percent, 0.0) and w.projectiles.list.is_empty(), g.percent)
	versus(60.0)
	f.x = -30.0
	g.x = 30.0
	both(Pad.make(0, 0, B), Pad.make(0, 0, B))
	both(null, null, 50)
	check("two that meet cancel out", near(f.percent, 0.0) and near(g.percent, 0.0), [f.percent, g.percent])
	versus(30.0)
	both()
	g.percent = 80.0
	g.take_hit(150.0, 40.0, 1, 12)
	var waiting: float = g.pending_launch.knockback
	f.move_id = "nspecial"
	w.projectiles.add("bullet", f, f.character.moves.nspecial.shots, g.body_point("chest"), g.body_point("chest"), Vector2(1, 0), 99)
	both()
	check("one in the freeze of a big hit adds damage and leaves the launch alone", g.percent > 80.0 and near(g.pending_launch.get("knockback", 0.0), waiting), [g.percent, g.pending_launch])
	versus(150.0)
	f.x = -66.0
	aloft(-66.0, 5.0, true)
	f.y = -20.0
	f.x = -90.0
	both(Pad.make(0, 0, B))
	check("the side of the stage stops it", watch(["bullet_stuck"], 40).size() == 1 and w.projectiles.list.is_empty())


# --- What the Shine sends back ---

func test_reflect() -> void:
	for side in [1, -1]:
		versus(40.0 * side, "yuzu")
		f.facing = side
		g.facing = -side
		g.special.needles = 3
		both(null, Pad.make(0, 0, B))
		var back := []
		for i in 70:
			var near_him: bool = w.projectiles.list.any(func(p): return p.owner == 1 and absf(p.x - f.x) < 34.0)
			back.append_array(watch(["reflect"], 1, Pad.make(0, -1, B) if near_him and f.state == "wait" else null))
		check("the Shine sends needles back, side %d" % side, back.size() >= 2 and near(f.percent, 0.0), [back.size(), f.percent])
		# Those that meet the next needle on the way back cancel out with it.
		check("...half as strong again", g.percent >= 4.5 and near(fmod(g.percent, 4.5), 0.0), g.percent)
		check("...and that stales nothing of his", not "nspecial_throw" in f.stale and not "nspecial" in f.stale, f.stale)
	versus(60.0)
	both(null, Pad.make(0, 0, B))
	for i in 60:
		var close: bool = w.projectiles.list.any(func(p): return p.owner == 1 and p.x - f.x < 44.0)
		both(Pad.make(0, -1, B) if close and f.state == "wait" else null)
	check("another Flak's shot too", near(f.percent, 0.0) and near(g.percent, 4.5), [f.percent, g.percent])
	var r: Dictionary = f.character.moves.shine.reflect
	for frame in [2, r.from_frame, r.until_frame, r.until_frame + 1]:
		versus(60.0)
		both(Pad.make(0, -1, B))
		while f.state_frame < frame - 1:
			both()
		w.projectiles.add("bullet", g, g.character.moves.nspecial.shots, Vector2(9, 7), Vector2(9, 7), Vector2(-1, 0), 99)
		both()
		var turned: bool = w.projectiles.list.any(func(p): return p.owner == 0)
		check("on frame %d it %s" % [frame, "reflects" if frame >= r.from_frame and frame <= r.until_frame else "does not"], turned == (frame >= r.from_frame and frame <= r.until_frame), [f.state_frame, w.projectiles.list])
	versus(8.0, "yuzu")
	both(null, Pad.make(0, 1, B), 33)
	both(Pad.make(0, -1, B), Pad.make(0, 1, B))
	both(null, null, 10)
	check("the blast of a vanishing act is nothing to send back", f.percent > 0.0, f.percent)


# --- Barrel Roll ---

## Rolls and returns how far it went once he is free or helpless.
func roll(side: int, cut := 0) -> float:
	var from: float = f.x
	both(Pad.make(side, 0, B))
	for i in 90:
		both(Pad.make(0, 0, B) if cut > 0 and f.state_frame == 21 + cut else null)
		if not f.state in ["attack", "air_attack"]:
			break
	return (f.x - from) * side


func test_roll_distance() -> void:
	for side in [1, -1]:
		var got := []
		for cut in [1, 2, 3, 4, 0]:
			versus(150.0 * side)
			f.x = -60.0 * side
			got.append(roll(side, cut))
		var rising_steps := true
		for i in 4:
			rising_steps = rising_steps and got[i + 1] - got[i] > 10.0
		check("the roll covers a good stretch, side %d" % side, got[4] > 70.0 and got[4] < 90.0, got)
		check("...and special again cuts it short, the sooner the shorter", rising_steps and got[0] < 30.0, got)
	versus(150.0)
	f.x = 40.0
	roll(1)
	check("on the ground it stops at the edge", f.grounded and near(f.x, 70.0, 0.01) and f.state == "wait", [f.x, f.y, f.state])
	versus(150.0)
	aloft(-60.0, 150.0)
	roll(1)
	check("in the air he is helpless after it", f.state == "helpless", f.state)
	both(Pad.make(0, 0, J), null, 2)
	check("...and cannot jump", f.state == "helpless", f.state)
	while not f.grounded:
		both()
	check("...but gets up from it at once", f.duration() == 4, f.duration())


func test_roll_hits() -> void:
	for target in CAST:
		for gap in [3.0, 6.0, 10.0, 17.0, 24.0, 31.0, 38.0, 45.0, 52.0, 59.0, 66.0, 73.0]:
			versus(gap, target)
			f.x = -40.0
			g.x = f.x + gap
			both(Pad.make(1, 0, B))
			var hits := watch(["hit"], 60)
			check("it runs into %s at %d" % [target, gap], hits.size() == 1 and near(w.report.damage, 7.0), [hits.size(), w.report.get("damage")])
			check("...and sends him ahead and up, though it passed him", hits.size() == 1 and hits[0].side == 1 and near(w.report.angle, 80.0), hits)
	versus(-40.0)
	f.facing = -1
	g.facing = 1
	both(Pad.make(-1, 0, B))
	var left := watch(["hit"], 60)
	check("to the left as well", left.size() == 1 and left[0].side == -1, left)
	versus(30.0)
	g._set_state("shield", 0)
	both(Pad.make(1, 0, B), Pad.make(0, 0, S))
	both(null, Pad.make(0, 0, S), 50)
	check("a shield holds against it", near(g.percent, 0.0) and g.shield_hp < 60.0, [g.percent, g.shield_hp])


func test_roll_and_the_ledge() -> void:
	for side in [1, -1]:
		for from in [Vector2(45, -4), Vector2(60, 2), Vector2(30, -8), Vector2(70, 6)]:
			fresh()
			air((70.0 + from.x) * side, from.y)
			f.jumps_used = 2
			go(-side, 0, B)
			var inside := false
			for i in 80:
				if f.ledge >= 0 or f.grounded:
					break
				go(-side, 0)
				inside = inside or (absf(f.x) < 69.0 and f.y < -0.01 and f.y > -26.0)
			check("rolls back to the ledge from %s, side %d" % [from, side], f.ledge >= 0 or f.grounded, [f.x, f.y, f.state])
			check("...and not into the wall", not inside, [f.x, f.y])


# --- Afterburner ---

## Lights up, then holds this way as he takes off, and stops when the flight is over.
func burn(way: Vector2) -> void:
	both(Pad.make(0, 1, B))
	while f.state_frame < 42 and f.move_id == "uspecial":
		both()
	for i in 31:
		both(Pad.make(way.x, way.y))


func test_burner_directions() -> void:
	for k in 8:
		var way := Vector2.from_angle(TAU * k / 8.0)
		versus(-60.0)
		aloft(100.0, 90.0, true)
		both(Pad.make(0, 1, B))
		while f.state_frame < 42:
			both()
		var from := Vector2(f.x, f.y)
		both(Pad.make(way.x, way.y), null, 15)
		var lean: Vector2 = (f.body_point("hand.L") - f.body_point("hips")).normalized()
		var burning: bool = f.special.rushing > 0
		both(Pad.make(way.x, way.y), null, 16)
		var went := Vector2(f.x, f.y) - from
		check("flies toward %d degrees" % (k * 45), burning and went.normalized().dot(way) > 0.99 and absf(went.length() - 70.0) < 5.0, went)
		check("...fist first", lean.dot(way) > 0.95, lean)
		check("...looking where he goes", absf(way.x) < 0.1 or f.facing == int(signf(way.x)), f.facing)
	versus(150.0)
	burn(Vector2.ZERO)
	check("without a direction he goes straight up", f.y > 55.0 and near(f.x, 0.0), [f.x, f.y])
	versus(150.0)
	burn(Vector2(-1, 0))
	check("along the ground he stays on it", f.grounded and f.x < -60.0 and f.facing == -1, [f.x, f.y])
	versus(150.0)
	f.x = 40.0
	burn(Vector2(1, 0))
	check("...and stops at the edge", f.grounded and near(f.x, 70.0, 0.01), f.x)


func test_burner_fall() -> void:
	versus(150.0)
	aloft(0.0, 100.0)
	burn(Vector2(0, 1))
	both(null, null, 14)
	check("in the air he is helpless after it", f.state == "helpless", f.state)
	while not f.grounded:
		both()
	check("...but gets up from it at once", f.duration() == 4, f.duration())
	versus(150.0)
	aloft(0.0, 50.0)
	both(Pad.make(0, 1, B))
	while f.state_frame < 42:
		both()
	for i in 40:
		both(Pad.make(0, -1))
		if f.grounded:
			break
	check("straight down into the floor ends it", f.grounded and f.state == "landing_attack" and f.landing_lag == 8, [f.state, f.landing_lag])


func test_burner_hits() -> void:
	for target in CAST:
		for gap in [-5.0, 4.0, 8.0]:
			versus(gap, target)
			both(Pad.make(0, 1, B))
			var sparks := []
			while f.state_frame < 42:
				sparks.append_array(watch(["hit"], 1))
			check("the fire around him keeps burning %s at %d" % [target, gap], sparks.size() >= 3 and g.percent > 5.0 and g.percent <= 8.0, [sparks.size(), g.percent])
			check("...and leaves him close by", absf(g.x - f.x) < 16.0 and g.y < 12.0, [g.x, g.y])
		versus(40.0, target)
		both(Pad.make(0, 1, B))
		var hits := []
		for i in 90:
			hits.append_array(watch(["hit"], 1, Pad.make(1, 0) if f.state_frame >= 41 else null))
		check("the flight itself hits %s once" % target, hits.size() == 1 and near(w.report.damage, 14.0) and near(w.report.angle, 80.0), [hits.size(), w.report.get("damage")])
	versus(40.0)
	g._set_state("shield", 0)
	g.shield_hp = 60.0
	both(Pad.make(0, 1, B), Pad.make(0, 0, S))
	for i in 90:
		both(Pad.make(1, 0) if f.state_frame >= 41 else null, Pad.make(0, 0, S))
	check("a shield holds against it", near(g.percent, 0.0) and g.shield_hp < 45.0, [g.percent, g.shield_hp])


func test_burner_grabs_the_ledge() -> void:
	for side in [1, -1]:
		for from in [Vector2(40, -30), Vector2(20, -45), Vector2(55, 0), Vector2(8, -40), Vector2(50, -28)]:
			fresh()
			air((70.0 + from.x) * side, from.y)
			f.facing = -side
			f.jumps_used = 2
			go(0, 1, B)
			var inside := false
			for i in 100:
				if f.ledge >= 0 or f.grounded:
					break
				var to := (Vector2(70.0 * side, -8.0) - Vector2(f.x, f.y)).normalized()
				go(to.x, to.y)
				inside = inside or (absf(f.x) < 69.0 and f.y < -0.01 and f.y > -26.0 and f.ledge < 0)
			check("gets back to the ledge from %s, side %d" % [from, side], f.ledge >= 0, [f.x, f.y, f.state])
			check("...never through the wall of the stage", not inside, [f.x, f.y])


# --- All of them ---

func test_getting_hit_ends_them() -> void:
	for q in [["nspecial", 5], ["sspecial", 23], ["uspecial", 25], ["uspecial", 50]]:
		versus(150.0)
		aloft(0.0, 90.0)
		both(Pad.make(WAYS[q[0]].x, WAYS[q[0]].y, B))
		while f.state_frame < q[1]:
			both()
		f.take_hit(60.0, 45.0, -1, 5)
		both(null, null, 7)
		check("a hit ends %s on frame %d" % q, f.move.is_empty() and f.special.rushing == 0 and f.kx < 0.0 and near(f.special.carried().length(), 0.0), [f.label(), f.kx])


func test_dummy_uses_them() -> void:
	for id in WAYS:
		versus(24.0, "flak")
		w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "attack": id}
		var used := {}
		for i in 220:
			both()
			used[g.move_id] = true
		check("the training dummy can use %s" % id, used.has(id), used.keys())


func test_replays_exactly() -> void:
	var seen := []
	for run in 2:
		versus(30.0, "yuzu")
		var log := []
		for i in 900:
			var way := Vector2.from_angle(i * 0.13)
			var held: int = B if i % 90 < 60 else (A if i % 7 == 0 else 0)
			both(Pad.make(way.x * float(i % 180 > 50), way.y * float(i % 180 > 50), held), Pad.make(-way.y, way.x, B if i % 70 < 40 else 0))
			log.append(w.state_hash())
		seen.append(hash(log))
	check("the same inputs give the same fight", seen[0] == seen[1], seen)
