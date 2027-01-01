extends "res://tests/base.gd"
## The rules of Break the Targets: the courses and their data, what breaks a target and what does not, the clock, falling,
## the end, medals, platforms that swing and go round, and that all of it can be wound back and recorded.

const Course := preload("res://sim/course.gd")
const Versus := preload("res://sim/versus.gd")
const Recording := preload("res://sim/recording.gd")
const Keeper := preload("res://sim/keeper.gd")
const Combat := preload("res://sim/combat.gd")

var how: Dictionary = GameData.load_json("res://data/targets.json")
var settings: Dictionary = GameData.load_json("res://data/settings.json")


func set_up(course := "camp", fighter := "flak", quick := true) -> void:
	var run = Course.start(how, course, fighter, 0, quick)
	var d = GameData.new()
	d.load_all()
	d.settings.input_buffer_frames = 0
	d.use_stage(run.fight().stage)
	w = World.new(d)
	w.add_fighter(GameData.load_character(run.sides()[0].id))
	w.versus = Versus.new(w, run.rules())
	f = w.fighters[0]


func wait(frames: int, pad = null) -> Array:
	var seen := []
	for i in frames:
		w.step([pad if pad else Pad.new()])
		seen.append_array(w.events.filter(func(e): return e.type in ["target", "ko", "game", "go", "count", "revive"]))
	return seen


func to_play() -> void:
	while w.versus.phase == "count":
		wait(1)


## In the air at this spot, and still.
func put(x: float, y: float, facing := 1) -> void:
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = x
	f.y = y
	f.prev_x = x
	f.prev_y = y
	f.vx = 0.0
	f.vy = 0.0
	f.facing = facing


## Everything else is gone already, so that nothing but these are left.
func only(these: Array) -> void:
	for i in w.targets.broken.size():
		w.targets.broken[i] = -1 if i in these else 0


func inside(s: Dictionary, x: float, y: float, room: float) -> bool:
	return x > s.left - room and x < s.right + room and y > s.bottom - room and y < s.top + room


func test_courses() -> void:
	check("there are three courses, and none of them is a stage for matches", settings.courses.size() == 3 and not settings.courses.any(func(id): return id in settings.stages), settings.courses)
	for id in settings.courses:
		set_up(id)
		var s: Dictionary = w.data.stage
		check("%s has ten targets" % id, s.targets.size() == 10 and w.targets.left() == 10, s.targets.size())
		check("%s has a place to start and one to come back" % id, s.starts.size() == 1 and s.revives.size() == 1 and s.spawns.size() == 1)
		check("%s has a name, a line, music, a level and a picture" % id, s.name != "" and s.about != "" and how.levels.has(id) and ResourceLoader.exists("res://models/%s_card.png" % id) and ResourceLoader.exists("res://models/%s.glb" % id))
		var wrong := []
		for i in 10:
			for frame in range(0, 1200, 7):
				var at: Vector2 = w.targets.at(i, frame)
				if s.solids.any(func(q): return inside(q, at.x, at.y, 4.0)):
					wrong.append([i, frame, "in a wall"])
				if at.x < w.blast.left + 20.0 or at.x > w.blast.right - 20.0 or at.y > w.blast.top - 20.0 or at.y < w.blast.bottom + 20.0:
					wrong.append([i, frame, "too far out"])
		check("%s: every target hangs free and well inside the picture" % id, wrong.is_empty(), wrong.slice(0, 4))
		to_play()
		check("%s: he stands on the ground at the start" % id, f.surface >= 0 or f.state == "wait", f.state)
		wait(120)
		check("%s: no target breaks by itself" % id, w.targets.left() == 10 and w.versus.phase == "play")


func test_medals() -> void:
	for id in settings.courses:
		for who_ in settings.roster:
			var t := ["gold", "silver", "bronze"].map(func(m): return Course.time_for(how, id, who_, m))
			check("%s, %s: gold is harder than silver, and silver than bronze" % [id, who_], how.found[id][who_] < t[0] and t[0] < t[1] and t[1] < t[2] and t.all(func(n): return n % 30 == 0), t)
	var gold := Course.time_for(how, "camp", "flak", "gold")
	check("just in time is in time", Course.medal_of(how, "camp", "flak", gold) == "gold" and Course.medal_of(how, "camp", "flak", gold + 1) == "silver")
	check("and too slow wins nothing", Course.medal_of(how, "camp", "flak", Course.time_for(how, "camp", "flak", "bronze") + 1) == "")
	check("a time is written in hundredths", Course.time_text(0) == "0:00.00" and Course.time_text(61) == "0:01.01" and Course.time_text(3659) == "1:00.98" and Course.time_text(7530) == "2:05.50", [Course.time_text(61), Course.time_text(3659), Course.time_text(7530)])


func test_blows() -> void:
	set_up()
	to_play()
	var t: Dictionary = w.data.stage.targets[0]
	put(t.x - 8.0, t.y - 8.0)
	var seen := wait(1, Pad.make(0, 0, Pad.ATTACK))
	seen.append_array(wait(20))
	var hits := seen.filter(func(e): return e.type == "target")
	check("an attack in the air breaks it", hits.size() == 1 and hits[0].target == 0 and hits[0].left == 9 and hits[0].fighter == 0 and w.targets.broken[0] > 0, hits)
	if hits:
		check("it says where and which way", near(hits[0].x, t.x) and near(hits[0].y, t.y) and near(hits[0].way.length(), 1.0, 0.01) and hits[0].move == "nair", hits[0])
	wait(40)
	check("once broken it stays broken", w.targets.left() == 9 and w.events.filter(func(e): return e.type == "target").is_empty())
	# Nothing without a hitbox.
	set_up()
	to_play()
	put(t.x, t.y - 6.0)
	wait(12)
	check("touching it does nothing", w.targets.left() == 10)
	set_up()
	to_play()
	w.data.stage.targets[0] = {"x": f.x + 8.0, "y": 9.0}
	wait(1, Pad.make(0, 0, Pad.GRAB))
	var did: String = f.move_id
	wait(30)
	check("nor does a grab", did == "grab" and w.targets.left() == 10, did)
	check("the clock has run all the time", w.versus.played > 0)


func test_he_is_held_for_a_moment() -> void:
	set_up()
	to_play()
	var t: Dictionary = w.data.stage.targets[0]
	put(t.x - 8.0, t.y - 8.0)
	w.step([Pad.make(0, 0, Pad.ATTACK)])
	var most := 0
	for i in 20:
		w.step([Pad.new()])
		most = maxi(most, f.hitlag)
	check("he feels the blow for three frames or so", most >= 2 and most <= 6, most)


func test_shots() -> void:
	set_up("camp", "trotter")
	to_play()
	only([5, 6])
	var t: Dictionary = w.data.stage.targets[5]
	put(t.x - 24.0, 0.0)
	wait(30)
	var seen := wait(1, Pad.make(0, 0, Pad.SPECIAL))
	seen.append_array(wait(90))
	check("what is thrown breaks one as well", seen.any(func(e): return e.type == "target" and e.target == 5), seen)
	check("and it is used up", w.projectiles.list.is_empty(), w.projectiles.list.size())


func test_every_fighter_can_break_one() -> void:
	for id in settings.roster:
		for way in {"nair": [0, 0], "fair": [1, 0], "bair": [-1, 0], "uair": [0, 1], "dair": [0, -1]}.values():
			var used := ""
			var hit := false
			for from in [Vector2(-10, -12), Vector2(10, -12), Vector2(0, -22), Vector2(0, 4), Vector2(-5, -8), Vector2(0, 22), Vector2(0, 38)]:
				if hit:
					break
				set_up("camp", id)
				to_play()
				w.data.stage.targets[0] = {"x": -20.0, "y": 190.0}
				put(-20.0 + from.x, 190.0 + from.y)
				w.step([Pad.make(way[0], way[1], Pad.ATTACK)])
				used = f.move_id
				for i in 40:
					w.step([Pad.new()])
				hit = w.targets.broken[0] >= 0
			check("%s breaks one with %s" % [id, used], hit)


func test_the_end() -> void:
	set_up("camp", "flak", false)
	check("the first try is counted in", w.versus.phase == "count" and w.versus.rules.count == 3)
	var counted := 0
	while w.versus.phase == "count":
		counted += 1
		wait(1)
	var t: Dictionary = w.data.stage.targets[0]
	check("the clock begins at GO", w.versus.played <= 1, w.versus.played)
	wait(99)
	only([0])
	put(t.x - 8.0, t.y - 8.0)
	var seen := wait(1, Pad.make(0, 0, Pad.ATTACK))
	while w.versus.phase == "play" and w.versus.played < 300:
		seen.append_array(wait(1))
	check("the last target ends it", w.versus.phase == "over" and w.versus.ended_by == "targets" and w.versus.has_won(0), w.versus.ended_by)
	check("on the frame it breaks", w.targets.broken[0] == w.frame and seen.any(func(e): return e.type == "game"), [w.targets.broken[0], w.frame])
	var time: int = w.versus.played
	wait(50)
	check("the time stands still from then on", w.versus.played == time and time > 100 and time < 130, [time, w.versus.played])
	var out: Dictionary = Course.start(how, "camp", "flak", 0).finish(w.versus)
	check("and that is his time", out.done and out.frames == time and out.left == 0 and out.falls == 0, out)
	put(0.0, w.blast.bottom - 5.0)
	check("nobody falls after the end", wait(5).is_empty())
	set_up("camp", "flak", true)
	var quick := 0
	while w.versus.phase == "count":
		quick += 1
		wait(1)
	check("once more begins sooner", quick * 3 <= counted + 3, [quick, counted])


func test_falling() -> void:
	set_up()
	to_play()
	only([3, 4])
	wait(30)
	put(-10.0, w.blast.bottom + 1.0)
	f.vy = -3.0
	var seen := wait(4)
	check("he can fall", seen.any(func(e): return e.type == "ko"), seen)
	var before: int = w.versus.played
	while f.state in ["gone", "revive"] and w.versus.played < before + 400:
		wait(1, Pad.make(1, 0, 0))
	check("he comes back at the start", absf(f.x - w.data.stage.revives[0][0]) < 20.0 and w.versus.phase == "play", [f.x, f.state])
	check("the clock has run on", w.versus.played > before + 10, w.versus.played - before)
	check("what was broken stays broken", w.targets.left() == 2)
	check("and it is counted", w.versus.tally[0].falls == 1, w.versus.tally[0])


func test_moving() -> void:
	for id in settings.courses:
		set_up(id)
		to_play()
		var jumps := []
		for p in w.data.stage.platforms.size():
			var s: Dictionary = w.surfaces[w.surfaces.size() - w.data.stage.platforms.size() + p]
			if not World.moves(w.data.stage.platforms[p]):
				continue
			var was := Vector2(s.left, s.y)
			var moved := 0.0
			for i in 800:
				wait(1)
				var now := Vector2(s.left, s.y)
				if was.distance_to(now) > 2.0 or not now.is_equal_approx(was + Vector2(s.dx, s.dy)):
					jumps.append([p, i, was, now])
				moved = maxf(moved, was.distance_to(now))
				was = now
			check("%s: platform %d moves" % [id, p], moved > 0.1, moved)
		check("%s: and never jumps" % id, jumps.is_empty(), jumps.slice(0, 2))
		for i in 10:
			var far := 0.0
			for frame in range(1, 1500):
				far = maxf(far, w.targets.at(i, frame).distance_to(w.targets.at(i, frame - 1)))
			check("%s: target %d is never faster than somebody who walks" % [id, i], far < 2.0, far)


func test_swings_carry() -> void:
	set_up("circus")
	to_play()
	var p: Dictionary = w.surfaces[w.surfaces.size() - w.data.stage.platforms.size()]
	put((p.left + p.right) * 0.5, p.y + 2.0)
	wait(12)
	check("he lands on a trapeze", f.surface >= 0 and absf(f.y - p.y) < 0.01, [f.y, p.y])
	var off := 0.0
	var mid: float = f.x - p.left
	for i in 400:
		wait(1)
		off = maxf(off, maxf(absf(f.y - p.y), absf(f.x - p.left - mid)))
	check("and it carries him, all the way to both sides", off < 0.01, off)


func test_ledges() -> void:
	set_up("clock")
	var sides: Array = w.ledges.map(func(l): return [l.x, l.y])
	check("a wall has no ledge where another one meets it", not sides.any(func(l): return l[0] == -120.0), sides)
	check("the edges that stick out have one", sides.any(func(l): return l[0] == 48.0 and l[1] == 0.0) and sides.any(func(l): return l[0] == 8.0 and l[1] == 112.0) and sides.any(func(l): return l[0] == -14.0 and l[1] == 216.0), sides)


func test_kept() -> void:
	set_up("circus")
	to_play()
	wait(40)
	only([0, 8])
	var keeper = Keeper.new(w)
	var was: Array = w.targets.broken.duplicate()
	var hash_: int = w.state_hash()
	var pic = keeper.save()
	put(0.0, 52.0)
	wait(1, Pad.make(0, 0, Pad.ATTACK))
	wait(30)
	check("one breaks", w.targets.broken != was, w.targets.broken)
	var later: int = w.state_hash()
	keeper.restore(pic)
	check("wound back, it is whole again", w.targets.broken == was and w.state_hash() == hash_)
	put(0.0, 52.0)
	wait(1, Pad.make(0, 0, Pad.ATTACK))
	wait(30)
	check("and breaks just the same", w.state_hash() == later)
	w.targets.broken[8] = 5
	check("the print of a moment knows the targets", w.state_hash() != later)


## Somebody who presses anything at all, and everything he breaks, is written down and plays back the same.
func test_recorded() -> void:
	set_up("circus", "talon")
	var tape = Recording.new()
	tape.begin(1)
	var rules: Dictionary = w.versus.rules.duplicate()
	tape.head = {"version": "1.0", "print": 5, "when": 1700000000, "stage": "circus", "rules": rules, "fighters": ["talon"], "colors": [0], "names": ["P1"],
		"habits": [{"tap_jump": true, "input_buffer_frames": 0}], "numbers": {}, "me": -1, "check_every": 60, "frames": 0, "kos": [], "played": 0, "winner": -1, "kept": false}
	tape.set_habits(w, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var held := Pad.new()
	while w.frame < 2400:
		if rng.randf() < 0.22:
			held = Pad.make(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.2, 1.0), rng.randi() & 19)
		tape.add([held])
		w.step([held])
		if w.frame % 60 == 0:
			tape.add_check(w.frame, w.state_hash())
	tape.head.frames = tape.frames
	check("he has broken something on the way", w.targets.left() < 10, w.targets.left())
	var again = Recording.from_bytes(tape.to_bytes())
	check("a course of one can be written down and read", again != null)
	if again == null:
		return
	var hash_: int = w.state_hash()
	var broken: Array = w.targets.broken.duplicate()
	set_up("circus", "talon")
	again.set_habits(w, 0)
	var same := true
	while w.frame < again.frames:
		again.prepare(w, w.frame + 1)
		w.step(again.pads_at(w.frame + 1))
		same = same and again.agrees(w)
	check("and plays back the same, target by target", same and w.state_hash() == hash_ and w.targets.broken == broken, [broken, w.targets.broken])
	check("the head is in order", Recording._is_fair(tape.head))
	check("somebody alone is no match", not Recording._is_fair(tape.head.merged({"rules": {"stocks": 3, "minutes": 8, "start_percent": 0.0, "launch_rate": 1.0, "tie": "percent"}}, true)))
	check("the count is a small number", not Recording._is_fair(tape.head.merged({"rules": rules.merged({"count": 500}, true)}, true)))


func test_the_data_counts() -> void:
	var a_ := GameData.print_of("camp", ["flak"])
	check("every course has a print of its own", a_ != GameData.print_of("clock", ["flak"]) and a_ == GameData.print_of("camp", ["flak"]))
