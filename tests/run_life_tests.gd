extends "res://tests/combat_base.gd"
## What fighters do while they are not attacking: gestures, victory, how a blow bends them, and that no pose they stay in is frozen. Run:
##   Godot --headless --path . --script res://tests/run_life_tests.gd

const Versus := preload("res://sim/versus.gd")
const Keeper := preload("res://sim/keeper.gd")
const Face := preload("res://view/face.gd")
const Main := preload("res://view/main.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const NEW := ["antic", "win", "hurt_up", "hurt_down"]
## Poses he can stay in for as long as he likes, or has to.
const STAYS := ["idle", "crouch", "shield", "fall", "fast_fall", "helpless", "held", "ledge_hang", "teeter", "tumble", "dizzy", "hold"]


func rule(state := "wait") -> Dictionary:
	return w.data.animations[state]


## A match. Without its count it goes right on to the fight.
func start(one := "flak", two := "halvard", count := false, how := {}) -> void:
	who = one
	versus(6.0, two)
	w.versus = Versus.new(w, w.data.rules.duplicate().merged(how, true))
	if not count:
		both(null, null, c.match_count_frames * 3 + 1)


## The clips somebody goes through in so many frames, one after the other.
func clips(q, frames: int, p = null) -> Array:
	var out := [q.pose.clip]
	for i in frames:
		both(p)
		if q.pose.clip != out[-1]:
			out.append(q.pose.clip)
	return out


func at(id: String, clip: String, key: int) -> Array:
	return GameData.load_character(id).poses.clips[clip].keys[key]


func far(one: Array, two: Array) -> float:
	var most := 0.0
	for i in one.size():
		most = maxf(most, absf(one[i] - two[i]))
	return most


func test_everybody_has_them() -> void:
	for id in CAST:
		var all: Dictionary = GameData.load_character(id).poses.clips
		check("%s has a gesture, a victory and two more ways to be hit" % id, NEW.all(func(x): return all.has(x)), NEW.filter(func(x): return not all.has(x)))
		for clip in ["antic", "win"]:
			check("...his %s begins and ends in his stance" % clip, far(at(id, clip, 0), at(id, "idle", 0)) < 1.0 and far(at(id, clip, -1), at(id, "idle", 0)) < 1.0, [far(at(id, clip, 0), at(id, "idle", 0)), far(at(id, clip, -1), at(id, "idle", 0))])
		var last: int = rule().count_from + 3 * rule().count_step
		check("...even the last of four is done before GO", last + all.antic.frames < c.match_count_frames * 3, last + all.antic.frames)
		check("...and the winner before the results come up", all.win.frames + rule().win_from <= Main.END_FRAMES, all.win.frames)


func test_no_pose_is_frozen() -> void:
	for id in CAST:
		var poses: Dictionary = GameData.load_character(id).poses
		var stiff := []
		for clip in STAYS:
			var keys: Array = poses.clips[clip].keys
			var most := 0.0
			for part in ["skull", "neck", "hand.L", "hand.R", "toe.L", "toe.R"]:
				var k: int = poses.index[part]
				for axis in 2:
					var seen_: Array = keys.map(func(x): return x[k + axis])
					most = maxf(most, seen_.max() - seen_.min())
			if most < 0.35:
				stiff.append([clip, snappedf(most, 0.01)])
		check("%s moves in every pose he can stay in" % id, stiff.is_empty(), stiff)


func test_gestures_while_nothing_happens() -> void:
	for id in CAST:
		start(id, "halvard" if id != "halvard" else "talon")
		both(null, null, int(rule().after) - 5)
		check("%s stands there for five seconds" % id, f.pose.clip == "idle", f.pose.clip)
		both(null, null, 12)
		check("...then he passes the time", f.pose.clip == "antic", f.pose.clip)
		var been: Array = clips(f, 130)
		check("...once, and goes back to standing", been == ["antic", "idle"], been)
	start("flak", "talon")
	both(null, null, int(rule().after) + 30)
	check("halfway through it he can do anything", f.pose.clip == "antic" and f.state == "wait")
	both(Pad.make(0, 0, A))
	check("...and it is gone at once", f.state == "attack" and f.pose.clip == "jab" and f.state_frame == 1, [f.state, f.pose.clip, f.state_frame])
	both(null, null, 60)
	check("...and he starts to count anew", f.state == "wait" and f.pose.rested < 60, [f.state, f.pose.rested])


func test_who_stands_still() -> void:
	versus(40.0, "bruno")
	both(null, null, int(rule().after) + 60)
	check("whoever is there to be practiced on stands still", g.pose.clip == "idle" and f.pose.clip == "idle", [f.pose.clip, g.pose.clip])
	f.pose.restless = true
	var been: Array = clips(f, int(rule().after) + 10)
	check("...and he who practices does not", been == ["idle", "antic"] and g.pose.clip == "idle", been)


func test_gestures_change_nothing_else() -> void:
	var ends := []
	for restless in [false, true]:
		start("yuzu", "bruno")
		f.pose.restless = restless
		both(null, null, int(rule().after) + 40)
		both(Pad.make(1, 0), null, 25)
		both(Pad.make(1, 0, J), null, 4)
		both(Pad.make(0.4, 0), null, 40)
		ends.append([f.x, f.y, f.vx, f.vy, f.state, f.state_frame, f.jumps_used])
	check("he runs and jumps the same out of a gesture", ends[0] == ends[1], ends)


func test_the_count() -> void:
	start("flak", "bruno", true)
	var mine := []
	var his := []
	for i in c.match_count_frames * 3:
		both(Pad.make(1, 0, A))
		if mine.is_empty() or mine[-1] != f.pose.clip:
			mine.append(f.pose.clip)
		if his.is_empty() or his[-1] != g.pose.clip:
			his.append(g.pose.clip)
	check("while the match counts down both show themselves once", mine == ["idle", "antic", "idle"] and his == ["idle", "antic", "idle"], [mine, his])
	both()
	check("...and are where they were when it says GO", w.versus.phase == "play" and f.x == -40.0 and g.x == 40.0 and f.state == "wait", [w.versus.phase, f.x, g.x])


func test_the_winner() -> void:
	for id in CAST:
		start(id, "flak", false, {"stocks": 1})
		f._leave_ground()
		f._set_state("fall", 0)
		f.y = 30.0
		g._leave_ground()
		g._set_state("fall", 0)
		g.x = w.blast.right + 5.0
		g.y = 20.0
		both()
		check("%s has won" % id, w.versus.phase == "over" and w.versus.winner == 0, [w.versus.phase, w.versus.winner])
		check("...in the air he has other things to do", f.pose.clip != "win", f.pose.clip)
		var been: Array = clips(f, 220, Pad.make(0, 0, A))
		check("...on the ground he lets everybody know, once", been.count("win") == 1 and been[-1] == "idle", been)
	start("flak", "talon", false, {"stocks": 2, "minutes": 1})
	g.percent = 50.0
	w.versus.stocks[1] = 1
	w.versus.clock = 1
	both(null, null, 3)
	var lost: Array = clips(g, 60)
	check("whoever has lost on time does not", w.versus.phase == "over" and not "win" in lost and f.pose.clip == "win", [w.versus.phase, lost, f.pose.clip])


func test_blows_bend_them() -> void:
	for spec in [[90.0, "hurt_up"], [70.0, "hurt_up"], [110.0, "hurt_up"], [45.0, "hurt_air"], [20.0, "hurt_air"], [135.0, "hurt_air"]]:
		for bkb in [40.0, 90.0]:
			versus(6.0, "talon")
			test_move({}, {"angle": spec[0], "bkb": bkb, "kbg": 10.0})
			swing()
			check("a blow of %d degrees that %s: %s" % [spec[0], "sends him tumbling" if bkb > 80.0 else "lifts him", spec[1]], g.pose.clip == spec[1], [g.state, g.pose.clip])
			both(null, null, 60)
			check("...and nobody stays in it", not g.pose.clip in ["hurt_up", "hurt_air", "hurt_down"] or g.pose.time >= g.pose.length(g.pose.clip), [g.state, g.pose.clip])
	versus(6.0, "yuzu")
	g._leave_ground()
	g._set_state("fall", 0)
	g.y = 4.0
	test_move({}, {"angle": 270.0, "bkb": 60.0, "kbg": 10.0})
	swing()
	check("a blow straight down drives him down", g.pose.clip == "hurt_down", [g.state, g.pose.clip])
	versus(6.0, "yuzu")
	test_move({}, {"angle": 0.0, "bkb": 20.0, "kbg": 10.0})
	swing()
	check("a push along the floor leaves him on his feet", g.pose.clip == "hurt_ground", [g.state, g.pose.clip])


func test_part_of_a_saved_state() -> void:
	start("talon", "yuzu")
	both(null, null, int(rule().after) - 20)
	var keeper = Keeper.new(w)
	var then = keeper.save()
	var before: int = w.state_hash()
	both(null, null, 60)
	var there := [w.state_hash(), f.pose.clip, f.pose.time]
	keeper.restore(then)
	check("how long he has stood there is part of a saved state", w.state_hash() == before)
	both(null, null, 60)
	check("...so the gesture comes at the same frame again", [w.state_hash(), f.pose.clip, f.pose.time] == there and f.pose.clip == "antic", [f.pose.clip, f.pose.time, there])


func test_faces_exist() -> void:
	var book: Dictionary = Face.book()
	var wrong := []
	for id in CAST:
		var character: Dictionary = GameData.load_character(id)
		var own: Dictionary = book.fighters[id]
		for clip in ["antic", "win"]:
			if not own.get("clips", {}).has(clip):
				wrong.append([id, clip])
		for move in own.get("moves", {}):
			if not character.moves.has(move):
				wrong.append([id, move])
		for list in own.get("moves", {}).values() + own.get("clips", {}).values() + book.moves.values():
			for i in list.size():
				if not book.moods.has(list[i][1]) or i > 0 and list[i][0] <= list[i - 1][0]:
					wrong.append([id, list[i]])
	check("everybody has faces for his gesture and his victory, and every mood in the lists is known and in order", wrong.is_empty(), wrong)
