extends "res://tests/combat_base.gd"
## The stages: their data, platforms on the move and whoever stands on them, and whole matches everywhere.
## Run with "-- 1/6" to "-- 6/6" side by side.

const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const STAGES := ["airstrip", "springs", "rooftop", "hospital", "arena"]
## Those with air underneath.
const OPEN := ["airstrip", "springs", "rooftop", "hospital"]


## Two fighters on this stage, the second one out of the way at the far end.
func on(stage: String, one := "flak", two := "halvard") -> void:
	if f:
		rule_errors.append_array(f.errors)
	if g:
		rule_errors.append_array(g.errors)
	var d = GameData.new()
	d.load_all()
	d.use_stage(stage)
	d.settings.input_buffer_frames = 0
	w = World.new(d)
	f = w.add_fighter(GameData.load_character(one))
	g = w.add_fighter(GameData.load_character(two))
	a = f.a
	c = f.c
	put(f, w.surfaces[0].left + 20.0)
	put(g, w.surfaces[0].right - 6.0)


func put(q, x: float, surface := 0) -> void:
	q.x = x
	q._stand_on(surface)
	q._set_state("wait", 0)
	q.update_shapes()


## The clock of the stage set to this frame, with every platform where it is then.
func at_time(frame: int) -> void:
	w.frame = frame
	for s in w.surfaces:
		if s.has("route"):
			w._place(s, frame)


func movers() -> Array:
	return range(w.surfaces.size()).filter(func(i): return w.surfaces[i].has("route"))


func whole_way(s: Dictionary) -> int:
	return (int(s.route.leg_frames) + int(s.route.rest_frames)) * s.route.route.size()


# --- The data ---

func test_data_makes_sense() -> void:
	var d = GameData.new()
	d.load_all()
	check("the stages in the settings are the ones there are", d.settings.stages == STAGES and d.settings.stage in STAGES, d.settings.stages)
	for id in STAGES:
		on(id)
		var s: Dictionary = w.data.stage
		var ground: Dictionary = w.surfaces[0]
		check("%s has a name, and a line about it" % id, s.name != "" and s.about != "" and s.id == id)
		check("...its main floor is at zero, in the middle, and room for training", ground.y == 0.0 and ground.left == -ground.right and ground.right >= 45.0, ground)
		if id in OPEN:
			check("...with a ledge at both ends", w.ledges.size() == 2 and w.ledges[0].x == ground.left and w.ledges[1].x == ground.right)
		check("...it %s a line below" % ["has" if id in OPEN else "does not have"], w.closed == (not id in OPEN))
		check("...the same on the left and on the right", s.blast.left == -s.blast.right and s.starts[0][0] == -s.starts[1][0] and s.revives[0][0] == -s.revives[1][0])
		check("...and room to fly on every side", s.blast.right - ground.right >= 102.0 and s.blast.top >= 160.0 and (w.closed or s.blast.bottom <= -100.0), s.blast)
		for spot in s.starts:
			check("...starts on the main floor, facing the middle", absf(spot[0]) < ground.right - 10.0 and spot[1] == 0.0 and spot[2] == -signf(spot[0]), spot)
		var highest := 0.0
		for i in range(1, w.surfaces.size()):
			for t in range(0, whole_way(w.surfaces[i]) if w.surfaces[i].has("route") else 1, 10):
				at_time(t)
				highest = maxf(highest, w.surfaces[i].y)
				if w.surfaces[i].platform and (w.surfaces[i].left < ground.left or w.surfaces[i].right > ground.right):
					check("...no platform ever leaves the main floor", false, [i, t, w.surfaces[i]])
		for spot in s.revives:
			check("...comes back above every platform, and well inside", spot[1] >= highest + 18.0 and spot[1] + c.revive_drop <= s.blast.top - 18.0, [spot, highest])


func test_platforms_keep_apart() -> void:
	for id in STAGES:
		on(id)
		var close := []
		var longest := 1
		for i in movers():
			longest = maxi(longest, whole_way(w.surfaces[i]))
		for t in range(0, longest * 4 if longest > 1 else 1, 6):
			at_time(t)
			for i in w.surfaces.size():
				for j in i:
					var p: Dictionary = w.surfaces[i]
					var q: Dictionary = w.surfaces[j]
					if p.platform and p.left < q.right and q.left < p.right and absf(p.y - q.y) < 18.0:
						close.append([t, i, j, p.y, q.y])
		check("%s: a fighter always fits between two platforms" % id, close.is_empty(), close.slice(0, 3))


func test_the_way_of_a_platform() -> void:
	on("rooftop")
	check("there are three on the rooftop", movers().size() == 3, movers())
	for i in movers():
		at_time(0)
		var s: Dictionary = w.surfaces[i]
		var all := whole_way(s)
		var start := [s.left, s.y]
		var worst := 0.0
		var fastest := Vector2.ZERO
		var rests := 0
		var before := Vector2(s.left, s.y)
		var width: float = s.right - s.left
		for t in all:
			both()
			var now := Vector2(s.left, s.y)
			worst = maxf(worst, (now - before).distance_to(Vector2(s.dx, s.dy)))
			worst = maxf(worst, absf(s.right - s.left - width))
			fastest = fastest.max(Vector2(absf(s.dx), s.dy))
			rests += int(now == before)
			before = now
		check("platform %d is back where it was after %d frames" % [i, all], near(s.left, start[0]) and near(s.y, start[1]), [s.left, s.y, start])
		check("...dx and dy always say how far it came", worst < 0.0001, worst)
		check("...it rests at every stop", rests >= int(s.route.rest_frames) * s.route.route.size() - 4, rests)
		check("...it is slow, and never rises faster than the world says", fastest.x < 0.4 and fastest.y < 0.2 and fastest.y <= w.lift, [fastest, w.lift])
	var there: Dictionary = w.surface_at(1, 300)
	both(null, null, 300)
	check("where it will be can be told ahead", near(there.y, w.surfaces[1].y) and near(there.dy, w.surfaces[1].dy), [there.y, w.surfaces[1].y])
	on("airstrip")
	check("nothing moves on the airstrip", movers().is_empty() and w.lift == 0.0)


# --- Riding ---

## Whatever he does up there, the platform takes him along to the end of its way.
func test_riding() -> void:
	var ways := {"standing": null, "crouching": Pad.make(0, -0.6), "shielding": Pad.make(0, 0, S)}
	for id in CAST:
		for name in ways:
			on("rooftop", id)
			var lost := []
			for i in movers():
				at_time(0)
				var s: Dictionary = w.surfaces[i]
				put(f, s.left + 25.0, i)
				f.shield_hp = 60.0
				for t in whole_way(s) if name == "standing" else 420:
					both(ways[name])
					if name == "shielding":
						f.shield_hp = 60.0
					if not f.grounded or f.surface != i or not near(f.x - s.left, 25.0, 0.001) or f.y != s.y:
						lost.append([i, t, f.state, f.x - s.left, f.y - s.y])
						break
			check("%s rides along %s" % [id, name], lost.is_empty(), lost)


## An attack, a walk or a roll goes just as far on a platform under way as on solid ground.
func test_moves_go_as_far() -> void:
	var presses := {"jab": Pad.make(0, 0, A), "walk": Pad.make(0.5, 0), "ftilt": Pad.make(0.5, 0, A), "usmash": null}
	for id in CAST:
		var wrong := []
		for name in presses:
			var ends := []
			for i in [0] + range(1, 4):
				on("rooftop", id)
				at_time(250)
				var s: Dictionary = w.surfaces[i]
				put(f, s.left + 6.0, i)
				f.facing = 1
				var p = presses[name]
				if name == "usmash":
					p = Pad.new()
					p.cy = 80
				both(p)
				both(Pad.make(0.5, 0) if name == "walk" else null, null, 14)
				ends.append(f.x - s.left - 6.0)
				if f.surface != i:
					wrong.append([name, i, "fell off", f.state])
			if ends.max() - ends.min() > 0.001:
				wrong.append([name, ends])
		check("%s moves on a platform as on the ground" % id, wrong.is_empty(), wrong)


func test_frozen_along() -> void:
	for i in [1, 2, 3]:
		on("rooftop")
		at_time([0, 180, 560, 300][i])
		var s: Dictionary = w.surfaces[i]
		put(f, s.left + 10.0, i)
		put(g, s.left + 18.0, i)
		f.facing = 1
		both(Pad.make(0, 0, A))
		while w.report.is_empty() and f.state == "attack":
			both()
		check("he hits somebody up there", w.report.get("kind", "") == "hit" and g.hitlag > 0, w.report)
		var off := Vector2(f.x - s.left, g.x - s.left)
		var from := Vector2(s.left, s.y)
		var good := true
		while f.hitlag > 1:
			both()
			good = good and near(f.x - s.left, off.x, 0.001) and near(g.x - s.left, off.y, 0.001) and f.y == s.y and g.y == s.y
		check("...and both ride on while the blow is frozen", good and from != Vector2(s.left, s.y), [f.x - s.left, g.x - s.left, off])


func test_held_along() -> void:
	for id in CAST:
		var wrong := []
		for i in [1, 2, 3]:
			for throw in [Pad.make(1, 0), Pad.make(-1, 0), Pad.make(0, 1), Pad.make(0, -1)]:
				on("rooftop", id, "yuzu")
				at_time([0, 180, 560, 300][i])
				var s: Dictionary = w.surfaces[i]
				put(f, s.left + 12.0, i)
				put(g, s.left + 20.0, i)
				f.facing = 1
				g.facing = -1
				both(Pad.make(0, 0, Pad.GRAB))
				both(null, null, 24)
				if f.state != "hold":
					wrong.append([i, "no hold", f.state, g.state])
					continue
				var gap: float = g.x - f.x
				both(null, null, 20)
				if f.surface != i or f.y != s.y or absf(g.x - f.x - gap) > 1.0 or g.y + g.pose.lowest() < s.y - 0.01:
					wrong.append([i, "hold", f.surface, f.y - s.y, g.y - s.y, g.x - f.x, gap])
				both(throw)
				var n := 0
				while w.report.get("kind", "") != "hit" and n < 80:
					# Bruno's forward throw only lifts. He throws from there.
					both(Pad.make(throw.sx / 80.0, throw.sy / 80.0, Pad.ATTACK) if f.state == "carry" and f.state_frame == 20 else null)
					n += 1
				if n >= 80:
					wrong.append([i, "throw", f.state, g.state])
		check("%s holds and throws on a platform under way" % id, wrong.is_empty(), wrong.slice(0, 3))


# --- Landing and leaving ---

## Dropped onto every platform at every part of its way, slow and fast: nobody ever falls through.
func test_landing() -> void:
	for id in CAST:
		on("rooftop", id)
		var through := []
		var tries := 0
		for i in movers():
			for t in range(1, whole_way(w.surfaces[i]), 23):
				for speed in [-3.4, -1.0, -0.05, 0.1]:
					at_time(t)
					var s: Dictionary = w.surfaces[i]
					f._leave_ground()
					f._set_state("fall", 0)
					f.x = (s.left + s.right) * 0.5
					f.y = s.y + (0.02 if speed > -1.0 else 9.0 + t % 7)
					f.vx = 0.0
					f.kx = 0.0
					f.ky = 0.0
					f.vy = speed
					tries += 1
					for n in 40:
						both()
						if f.grounded or f.y < s.y - 1.0:
							break
					if not f.grounded or f.surface != i or f.y != s.y:
						through.append([i, t, speed, f.y - s.y])
		check("%s lands on a moving platform every time, %d tries" % [id, tries], through.is_empty(), through.slice(0, 4))


func test_dropping_through() -> void:
	for id in CAST:
		var stuck := []
		for i in [1, 2, 3]:
			for t in [130, 250, 490, 610]:
				on("rooftop", id)
				at_time(t)
				var s: Dictionary = w.surfaces[i]
				put(f, s.left + 18.0, i)
				both(Pad.make(0, -1), null, 8)
				both(null, null, 22)
				if f.grounded and f.surface == i or f.y > s.y:
					stuck.append([i, t, f.state, f.y - s.y])
				# And up again from below, through it.
				on("rooftop", id)
				at_time(t)
				s = w.surfaces[i]
				f._leave_ground()
				f._set_state("jump", 0)
				f.x = s.left + 18.0
				f.y = s.y - 12.0
				f.vy = a.full_hop_speed
				var above := false
				for n in 90:
					both()
					above = above or f.y > s.y + 1.0
					if f.grounded:
						break
				if not above or f.surface != i:
					stuck.append(["up", i, t, f.state, f.y - s.y])
		check("%s drops through platforms under way, and jumps up through them" % id, stuck.is_empty(), stuck.slice(0, 4))


func test_walking_off() -> void:
	on("rooftop")
	at_time(250)
	var s: Dictionary = w.surfaces[3]
	put(f, s.right - 4.0, 3)
	f.facing = 1
	both(Pad.make(1, 0), null, 12)
	check("he runs off the end of a moving platform", not f.grounded or f.surface != 3, [f.state, f.surface])
	on("rooftop")
	at_time(250)
	s = w.surfaces[3]
	put(f, s.left, 3)
	both(null, null, 200)
	check("but on its very edge he stays, however it moves", f.surface == 3 and near(f.x, s.left, 0.001), [f.state, f.x, s.left])


func test_needles_and_platforms() -> void:
	on("rooftop", "yuzu")
	var missed := []
	for t in range(125, 700, 40):
		for i in [1, 2]:
			at_time(t)
			var s: Dictionary = w.surfaces[i]
			w.projectiles.list.clear()
			var stuck := []
			var at := Vector2(s.left + 6.0, s.y + 5.0)
			w.projectiles.add("needle", f, f.character.moves.nspecial_throw.needles, at, at, Vector2(1.5, -1.0), 0)
			for n in 16:
				both()
				stuck += w.events.filter(func(e): return e.type == "needle_stuck")
			if stuck.size() != 1 or absf(stuck[0].y - s.y) > 3.0:
				missed.append([t, i, stuck])
	check("needles stick in a platform, wherever it is going", missed.is_empty(), missed.slice(0, 3))


# --- Edges and walls ---

## Both ledges, from both sides, on every stage: catch, climb, and fall under the edge without getting stuck.
func test_ledges_everywhere() -> void:
	for stage in OPEN:
		for id in CAST:
			var wrong := []
			for side in [-1, 1]:
				for face in [-1, 1]:
					on(stage, id)
					w.remove_last_fighter()
					var l: Dictionary = w.ledges[0 if side < 0 else 1]
					f._leave_ground()
					f._set_state("fall", 0)
					f.x = l.x + side * 5.0
					f.y = l.y + 4.0
					f.facing = face
					for n in 40:
						w.step([Pad.new()])
						if f.ledge >= 0:
							break
					if f.ledge < 0:
						wrong.append([side, face, "missed", f.x, f.y])
						continue
					while f.state != "ledge_hang":
						w.step([Pad.new()])
					w.step([Pad.make(-side, 0)])
					for n in 70:
						w.step([Pad.new()])
					if not f.grounded or f.surface != 0:
						wrong.append([side, face, "climb", f.state])
			check("%s: %s catches both ledges and climbs up" % [stage, id], wrong.is_empty(), wrong.slice(0, 3))


## Pushing against a sheer wall never lets anybody in, and he slides down it freely.
func test_walls() -> void:
	for stage in ["springs", "rooftop", "hospital"]:
		for id in CAST:
			var wrong := []
			for side in [-1, 1]:
				on(stage, id)
				var s: Dictionary = w.solids[-1]
				f._leave_ground()
				f._set_state("fall", 0)
				f.x = side * (s.right + 9.0)
				f.y = s.top - 30.0
				var touched := false
				for n in 90:
					both(Pad.make(-side, 0))
					if w.events.any(func(e): return e.type == "ko"):
						break
					touched = touched or absf(f.x) < s.right + a.ecb_half_width + 0.01
					if absf(f.x) < s.right - 0.001:
						wrong.append([side, n, f.x, f.y])
						break
				if not touched:
					wrong.append([side, "never got there"])
			check("%s: the wall under the floor holds %s off" % [stage, id], wrong.is_empty(), wrong.slice(0, 3))


## On the rooftop there is a roof over whoever comes up too close to the tower. He has to come out from under it.
func test_under_the_rooftop() -> void:
	on("rooftop")
	f._leave_ground()
	f._set_state("jump", 0)
	f.x = 70.0
	f.y = -50.0
	f.vy = 5.0
	var top := -INF
	for n in 30:
		both()
		top = maxf(top, f.y + a.ecb_height)
	check("he bumps his head on the underside", near(top, -16.0, 0.01), top)


## The forecast behind the KO effects has to know where the platforms will be by then.
func test_forecast_with_platforms() -> void:
	for id in ["flak", "yuzu"]:
		var wrong := []
		var landed := 0
		var kos := 0
		for t in [20, 200, 300, 520]:
			for i in [0, 1, 3]:
				for angle in [30.0, 70.0, 90.0, 120.0]:
					for power in [60.0, 110.0, 160.0, 230.0]:
						on("rooftop", id, id)
						at_time(t)
						put(g, w.surfaces[i].left + 18.0 if i > 0 else -30.0, i)
						put(f, 0.0)
						g.take_hit(power, angle, 1, 9)
						var said: bool = g.will_be_ko()
						var fell := false
						for n in 9 + g.hitstun:
							both()
							fell = fell or w.events.any(func(e): return e.type == "ko")
							if fell or g.hitlag == 0 and not g.state in ["launched", "hurt_air"]:
								break
						landed += int(g.grounded)
						kos += int(fell)
						if said != fell:
							wrong.append([t, i, angle, power, said, fell])
		check("%s: the KO forecast is right among moving platforms" % id, wrong.is_empty(), wrong.slice(0, 4))
		check("...with landings and knockouts among them", landed > 5 and kos > 10, [landed, kos])


# --- Random play and real matches ---

## A minute of random pads for each pair, twice. Nothing breaks, nobody gets inside anything, and it replays exactly.
func fuzz(stage: String, one: String, two: String) -> void:
	var ends := []
	var inside := []
	var rode := 0
	for again in 2:
		on(stage, one, two)
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var pads := [Pad.new(), Pad.new()]
		var log := []
		for n in 7000:
			for k in 2:
				if rng.randf() < 0.12:
					var ang := rng.randf() * TAU
					var mag: float = [0.0, 0.5, 1.0, 1.0][rng.randi() % 4]
					pads[k] = Pad.make(cos(ang) * mag, sin(ang) * mag, [0, 0, 0, J, J, S, Pad.ATTACK, Pad.ATTACK, Pad.SPECIAL, Pad.SPECIAL, Pad.GRAB][rng.randi() % 11])
			if n % 400 == 0:
				# Up onto a platform now and then, or out over the edge.
				for q in [f, g]:
					q.respawn()
					var i: int = rng.randi() % (w.surfaces.size() + 1)
					if i < w.surfaces.size():
						if w.closed and i == 1:
							put(q, rng.randf_range(94.0, 170.0) * [-1.0, 1.0][rng.randi() % 2], i)
						else:
							put(q, lerpf(w.surfaces[i].left, w.surfaces[i].right, rng.randf()), i)
					else:
						q.x = (w.surfaces[0].right + 12.0) * [-1.0, 1.0][rng.randi() % 2]
						q.y = 10.0
			w.step(pads)
			for q in [f, g]:
				rode += int(q.grounded and w.surfaces[q.surface].has("route"))
				if not is_finite(q.x) or not is_finite(q.y):
					inside.append([n, "not a number"])
				if q.grounded and (q.y != w.surfaces[q.surface].y or q.x < w.surfaces[q.surface].left - 0.001 or q.x > w.surfaces[q.surface].right + 0.001) and q.held_by < 0:
					inside.append([n, "off his floor", q.state, q.x, q.y])
				for s in w.solids:
					if q.grounded and q.held_by < 0 and s.top > q.y and s.bottom <= q.y and s.get("walls", true) and absf(q.x) < s.right:
						inside.append([n, "inside, on the floor", q.state, q.x, q.y])
					if q.ledge < 0 and q.held_by < 0 and absf(q.x) < s.right - 4.0 and q.y < s.top - 0.001 and q.y > s.bottom:
						inside.append([n, "inside", q.state, q.x, q.y])
			log.append(w.state_hash())
		ends.append(hash(log))
	check("%s: %s and %s at random, exactly the same twice" % [stage, one, two], ends[0] == ends[1])
	check("...and nobody ends up inside anything", inside.is_empty(), inside.slice(0, 4))
	if stage == "rooftop":
		check("...with plenty of riding", rode > 300, rode)


func test_random_on_the_springs() -> void:
	fuzz("springs", "flak", "yuzu")


func test_random_on_the_springs_2() -> void:
	fuzz("springs", "talon", "halvard")


func test_random_on_the_rooftop() -> void:
	fuzz("rooftop", "yuzu", "flak")


func test_random_on_the_rooftop_2() -> void:
	fuzz("rooftop", "halvard", "talon")


func test_random_on_the_hospital() -> void:
	fuzz("hospital", "trotter", "bruno")


func test_random_in_the_arena() -> void:
	fuzz("arena", "bruno", "trotter")


func test_random_in_the_arena_2() -> void:
	fuzz("arena", "yuzu", "halvard")


func test_random_in_the_arena_3() -> void:
	fuzz("arena", "flak", "talon")


func match_on(stage: String, one: String, two: String, seed_: int) -> void:
	on(stage, one, two)
	w.versus = Versus.new(w, w.data.rules)
	check("%s: both start on the main floor" % stage, f.grounded and g.grounded and f.surface == 0 and g.surface == 0 and f.x == w.data.stage.starts[0][0])
	var minds := [Cpu.new(0, 6, seed_), Cpu.new(1, 6, seed_ + 50)]
	var rode := 0
	while w.versus.phase != "over" and w.frame < 40000:
		w.step([minds[0].think(w), minds[1].think(w)])
		rode += int(f.grounded and f.surface > 0) + int(g.grounded and g.surface > 0)
	var v = w.versus
	check("...%s and %s fight it out" % [one, two], v.ended_by == "stocks" and f.errors.is_empty() and g.errors.is_empty(), [v.ended_by, w.frame])
	check("...with real damage from both, and hardly a fall", v.tally[0].dealt > 40.0 and v.tally[1].dealt > 40.0 and v.tally[0].selfs + v.tally[1].selfs <= 2, v.tally)
	if stage == "rooftop":
		check("...and they use the platforms", rode > 100, rode)


func test_matches_on_the_springs() -> void:
	match_on("springs", "flak", "yuzu", 5)
	match_on("springs", "halvard", "talon", 6)


func test_matches_on_the_rooftop() -> void:
	match_on("rooftop", "yuzu", "talon", 7)
	match_on("rooftop", "flak", "halvard", 8)


func test_matches_on_the_hospital() -> void:
	match_on("hospital", "trotter", "bruno", 9)
	match_on("hospital", "flak", "yuzu", 10)


func test_matches_in_the_arena() -> void:
	match_on("arena", "bruno", "trotter", 11)
	match_on("arena", "talon", "halvard", 12)


func test_matches_in_the_arena_2() -> void:
	match_on("arena", "yuzu", "flak", 13)
	match_on("arena", "trotter", "talon", 14)


# --- The ring, where the floor goes on past the lines ---

## Driven into the floor as hard as anything ever could, from everywhere: he stays in the match.
func test_nobody_goes_out_below() -> void:
	for id in CAST:
		var wrong := []
		var tries := 0
		for x in [0.0, 84.0, 88.0, 100.0, 186.0]:
			for high in [0.0, 6.0, 60.0]:
				for power in [90.0, 250.0, 900.0]:
					for angle in [270.0, 280.0]:
						on("arena", id)
						g.x = -40.0
						if high > 0.0:
							f._leave_ground()
							f._set_state("fall", 0)
							f.x = x
							f.y = high + (0.0 if x < 86.0 else w.surfaces[1].y + 1.0)
						else:
							put(f, x if x < 86.0 else maxf(x, 92.0), 0 if x < 86.0 else 1)
						f.take_hit(power, angle, -1, 6)
						tries += 1
						var said: bool = f.will_be_ko()
						var over := false
						for n in 150:
							both()
							if f.y < w.surfaces[1].y or not is_finite(f.y):
								wrong.append(["below the floor", x, high, power, angle, f.y])
								break
							if w.events.any(func(e): return e.type == "ko" and e.y < 0.0 and absf(e.x) < 189.0):
								wrong.append(["out", x, high, power, angle])
								break
							over = over or w.events.any(func(e): return e.type == "ko")
						if said and not over:
							# So hard that he bounces out over the top is another matter.
							wrong.append(["was thought to be lost", x, high, power])
		check("%s cannot go out through the floor, %d tries" % [id, tries], wrong.is_empty(), wrong.slice(0, 4))


func test_out_over_top_and_sides() -> void:
	for id in CAST:
		var ends := []
		for angle in [90.0, 45.0, 135.0, 0.0]:
			on("arena", id)
			put(f, 0.0)
			f.take_hit(420.0, angle, 1, 6)
			for n in 200:
				both()
				var gone: Array = w.events.filter(func(e): return e.type == "ko")
				if gone:
					ends.append([roundf(gone[0].x), roundf(gone[0].y)])
					break
		check("%s goes out over the top and past both sides" % id, ends.size() == 4 and ends[0][1] == 172.0 and ends[1][0] == 190.0 and ends[2][0] == -190.0 and ends[3][0] == 190.0, ends)
		on("arena", id)
		put(f, 150.0, 1)
		f.facing = 1
		var out := false
		for n in 200:
			both(Pad.make(1, 0))
			out = out or w.events.any(func(e): return e.type == "ko" and e.victim == 0)
		check("...and on foot, if he does not stop", out)


## Whatever he does on the floor beside the ring, its side stops him.
func test_the_side_of_the_ring() -> void:
	var ways := {"walk": [Pad.make(-0.5, 0)], "run": [Pad.make(-1, 0)], "roll": [Pad.make(0, 0, S), Pad.make(-1, 0, S)], "jab": [Pad.make(0, 0, A)], "ftilt": [Pad.make(-0.5, 0, A)],
		"dash attack": [Pad.make(-1, 0), Pad.make(-1, 0), Pad.make(-1, 0), Pad.make(-1, 0), Pad.make(-1, 0, A)], "side special": [Pad.make(-1, 0, Pad.SPECIAL)], "neutral special": [Pad.make(0, 0, Pad.SPECIAL)], "down special": [Pad.make(0, -1, Pad.SPECIAL)]}
	for id in CAST:
		var wrong := []
		for name in ways:
			for side in [1, -1]:
				for off in [0.0, 6.0, 20.0]:
					on("arena", id)
					put(g, 0.0)
					put(f, side * (86.0 + a.ecb_half_width + off), 1)
					f.facing = -side
					var keys: Array = ways[name]
					for n in 70:
						var p = keys[mini(n, keys.size() - 1)] if n < (70 if name in ["walk", "run"] else keys.size()) else Pad.new()
						both(Pad.make(p.sx / 80.0 * side, p.sy / 80.0, p.buttons))
						if f.y < 0.0 and absf(f.x) < 86.0:
							wrong.append([name, side, off, n, f.state, f.x, f.y])
							break
		check("the side of the ring stops %s" % id, wrong.is_empty(), wrong.slice(0, 4))


## The lowest hop of everybody is enough to get back up from right beside it, a whole one from further off.
func test_back_into_the_ring() -> void:
	for id in CAST:
		var wrong := []
		for side in [1, -1]:
			for off in [0.0, 3.0, 6.0, 14.0]:
				on("arena", id)
				put(f, side * (86.0 + a.ecb_half_width + off), 1)
				f.facing = -side
				for n in 60:
					both(Pad.make(-0.9 * side if n > 2 else 0.0, 0, J if n < (2 if off < 10.0 else 12) else 0))
					if f.grounded and f.surface == 0:
						break
				if f.surface != 0 or not f.grounded:
					wrong.append([side, off, f.state, f.x, f.y])
		check("%s hops back into the ring" % id, wrong.is_empty(), wrong)


## Held, thrown and let go right at the side of the ring, in every direction: nobody ends up in it.
func test_throws_at_the_side_of_the_ring() -> void:
	for id in CAST:
		var wrong := []
		for victim in ["bruno", "yuzu"]:
			for side in [1, -1]:
				for face in [1, -1]:
					for throw in [Pad.make(1, 0), Pad.make(-1, 0), Pad.make(0, 1), Pad.make(0, -1), null]:
						on("arena", id, victim)
						var edge: float = 86.0 + a.ecb_half_width
						put(f, side * (edge + (12.0 if face < 0 else 0.5)), 1)
						put(g, f.x + 8.0 * face * side, 1)
						if absf(g.x) < 86.0 + g.a.ecb_half_width:
							put(f, f.x + side * 9.0, 1)
							put(g, f.x + 8.0 * face * side, 1)
						f.facing = face * side
						g.facing = -f.facing
						both(Pad.make(0, 0, Pad.GRAB))
						both(null, null, 24)
						if throw:
							both(throw)
						for n in 330 if throw == null else 150:
							both(Pad.make(throw.sx / 80.0, throw.sy / 80.0, Pad.ATTACK) if f.state == "carry" and f.state_frame == 20 and throw else null, Pad.make(0, 0, A) if throw == null and n % 6 == 0 else null)
							for q in [f, g]:
								if q.held_by < 0 and q.y < 0.0 and absf(q.x) < 86.0 - 0.001:
									wrong.append([victim, side, face, n, q.state, q.x, q.y])
									break
							if wrong.size() > 6:
								break
		check("%s throws at the side of the ring, and nobody ends up in it" % id, wrong.is_empty(), wrong.slice(0, 4))


func test_training_in_the_ring() -> void:
	on("arena")
	w.training = {"place": "ledge", "attack": "wall", "percent": 0.0, "weight": 0.0, "reset": true, "reset_frames": 45}
	w.hang_dummy()
	for n in 200:
		both()
	check("the dummy stands where there is no ledge to hang from", g.grounded and g.ledge < 0, [g.state, g.x, g.y])


## Thrown out of the ring it comes back in, and it never runs over the line by itself.
func test_computer_in_the_ring() -> void:
	for id in CAST:
		var back := 0
		var lost := 0
		for n in 10:
			on("arena", id)
			put(g, 0.0)
			put(f, (96.0 + n * 8.0) * (1 if n % 2 else -1), 1)
			if n % 3 == 0:
				f._leave_ground()
				f._set_state("fall", 0)
				f.y = 30.0
				f.vx = signf(f.x) * 0.8
			var mind = Cpu.new(0, 7, n)
			for i in 400:
				w.step([mind.think(w), Pad.new()])
				if w.events.any(func(e): return e.type == "ko" and e.victim == 0):
					lost += 1
					break
				if f.grounded and f.surface == 0:
					back += 1
					break
		check("%s gets back into the ring" % id, back >= 9 and lost == 0, "%d of 10, %d lost" % [back, lost])


## Off the stage with a jump left: back on nearly every time, whatever the walls look like.
func test_computer_comes_back() -> void:
	for stage in ["springs", "rooftop", "hospital"]:
		for id in CAST:
			var back := 0
			for n in 10:
				on(stage, id)
				f._leave_ground()
				f._set_state("fall", 0)
				f.x = (w.surfaces[0].right + 25.0 + n * 3.0) * (1 if n % 2 else -1)
				f.y = 6.0 - n * 2.0
				var mind = Cpu.new(0, 7, n)
				for i in 400:
					w.step([mind.think(w), Pad.new()])
					if w.events.any(func(e): return e.type == "ko" and e.victim == 0):
						break
					if f.ledge >= 0 or f.grounded:
						back += 1
						break
			check("%s: %s makes it back" % [stage, id], back >= 7, "%d of 10" % back)
