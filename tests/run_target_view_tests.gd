extends SceneTree
## Starts the real game and plays Break the Targets by pressing keys: the menu, the fighter, the course, the clock, the
## arrows, starting over, falling, the end with its medal, the best times, and the replay.

const Course := preload("res://sim/course.gd")
const Pad := preload("res://sim/pad.gd")
const KEYS := -1
const FILE := "user://test_targets.json"
const TAPES := "user://test_target_replays"

var main
var m
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func names() -> Array:
	return m.rows().map(func(r): return r.text)


func choose(text: String) -> void:
	var at: int = names().find(text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, names())
	m._row[m.screen] = maxi(at, 0)
	m.act(KEYS, "ok")


func to_play() -> void:
	while main.world.versus.phase == "count":
		await physics_frame


func wait_for(screen: String) -> void:
	for i in 400:
		if m.screen == screen:
			return
		await physics_frame
	check("the screen %s comes" % screen, false, m.screen)


func put(x: float, y: float) -> void:
	var f = main.world.fighters[0]
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = x
	f.y = y
	f.prev_x = x
	f.prev_y = y
	f.vx = 0.0
	f.vy = 0.0
	f.facing = 1


## The next one still there, by a real attack.
func break_one() -> void:
	var t = main.world.targets
	var i: int = t.broken.find(-1)
	var before: int = t.left()
	for n in 8:
		var at: Vector2 = t.at(i, main.world.frame + 4)
		# Those close to the ground from above.
		put(at.x - 7.0, at.y + [-9.0, 8.0, 2.0][n % 3])
		await key(KEY_U)
		for k in 12:
			if t.broken[i] >= 0:
				break
			await physics_frame
		if t.broken[i] >= 0:
			break
		await frames(20)
	check("target %d breaks" % i, t.broken[i] >= 0 and t.left() <= before - 1, t.broken)


## As if he had been so fast.
func finish_in(time: int) -> void:
	await to_play()
	for i in main.world.targets.broken.size() - 1:
		main.world.targets.broken[i] = main.world.frame
	main.world.versus.played = time - 1
	var left: int = main.world.targets.broken.find(-1)
	main.world.targets.broken[left] = main.world.frame + 1
	await wait_for("cleared")


func _run() -> void:
	m = main.menus
	await frames(20)
	await _choosing()
	await _playing()
	await _starting_over()
	await _falling()
	await _the_end()
	await _again()
	await _replay()
	await _times()
	await _files()
	await _all_courses()
	main.queue_free()
	await frames(20)
	OS.delay_msec(300)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _choosing() -> void:
	choose("SOLO")
	choose("BREAK THE TARGETS")
	check("one fighter is chosen", m.screen == "select" and m.picks.size() == 1 and m.picking_for == "targets", [m.screen, m.picks.size()])
	await frames(5)
	while m.picks[0].id != "flak":
		m.act(KEYS, "right")
	m.act(KEYS, "color")
	m.act(KEYS, "ok")
	await frames(3)
	m.act(KEYS, "ok")
	check("then the course", m.screen == "course" and main.sightseeing and main.data.stage.id == "camp", [m.screen, main.data.stage.id])
	await frames(3)
	check("its targets hang in the picture", main.targets._all.size() == 10 and main.targets._all.all(func(t): return t.whole.visible))
	for id in ["circus", "clock", "camp"]:
		m.act(KEYS, "right")
		await frames(4)
		check("right leads to %s, and it is shown" % id, main.solo.course == id and main.data.stage.id == id)
		check("the camera stays inside %s" % id, main.camera_rig.height <= main.world.blast.top - main.world.blast.bottom + 0.1)
	await key(KEY_ESCAPE)
	check("back to the fighters", m.screen == "select" and m.picking_for == "targets" and m.picks[0].id == "flak", m.screen)
	await key(KEY_ESCAPE)
	check("and to the solo modes", m.screen == "solo", m.screen)
	choose("BREAK THE TARGETS")
	await frames(3)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	await frames(3)
	await key(KEY_ENTER)
	check("and off", not m.is_open() and main.mode == "versus" and main.solo.is_targets() and main.world.fighters.size() == 1, [m.screen, main.mode])
	check("in his clothes", main.colors[0] == 1, main.colors)


func _playing() -> void:
	check("he is counted in from three", main.world.versus.rules.count == 3 and main.world.versus.phase == "count")
	await frames(6)
	check("the picture begins with all of it", main.camera_rig.height > 250.0, main.camera_rig.height)
	await to_play()
	check("and ends with him", main.camera_rig.height < 180.0 and absf(main.camera_rig.center.x - main.world.fighters[0].x) < 90.0, [main.camera_rig.height, main.camera_rig.center])
	check("the clock has not run before", main.world.versus.played <= 1, main.world.versus.played)
	check("there are no cards with percents", not main.match_hud._cards[0].visible and main.match_hud.visible)
	check("no cpu plays", main.cpus.all(func(c): return c == null), main.cpus)
	var f = main.world.fighters[0]
	await break_one()
	await frames(3)
	var all: Array = main.targets._all
	check("it flies apart", not all[0].whole.visible and all[0].pieces.size() == 13 and all[1].whole.visible and all[1].pieces.is_empty(), all[0].pieces.size())
	check("the display knows", main.match_hud._struck.has(0), main.match_hud._struck)
	await frames(80)
	check("and the pieces are cleared away", all[0].pieces.is_empty())
	check("somebody in the air is followed", main.camera_rig.height < 260.0 and f.index == 0)


func _starting_over() -> void:
	await key(KEY_ESCAPE)
	check("the pause has its own rows", m.screen == "pause" and names() == ["RESUME", "START OVER", "ANOTHER COURSE", "OPTIONS", "CONTROLS", "MAIN MENU"], names())
	var old = main.world
	choose("START OVER")
	await frames(3)
	check("start over", main.world != old and not m.is_open() and not main.paused and main.world.targets.left() == 10 and main.solo.is_targets(), m.screen)
	check("with a short count, in the same clothes", main.world.versus.rules.count == 1 and main.colors[0] == 1, main.world.versus.rules)
	check("and without a look around", main._overview() == 0.0)
	await to_play()
	await frames(10)
	await break_one()
	old = main.world
	await key(KEY_R)
	check("one key does it too", main.world != old and main.world.targets.left() == 10 and main.world.versus.phase == "count")
	check("all of them are whole again", main.targets._all.size() == 10)
	await key(KEY_ESCAPE)
	choose("ANOTHER COURSE")
	check("or somewhere else", m.screen == "course" and not main.solo.is_on() and main.mode == "title", [m.screen, main.mode])
	m.act(KEYS, "ok")
	await frames(3)
	check("and off again", main.solo.is_targets() and not m.is_open())


func _falling() -> void:
	await to_play()
	await frames(20)
	await break_one()
	put(-10.0, main.world.blast.bottom + 1.0)
	await frames(6)
	check("he falls", main.world.versus.tally[0].falls == 1, main.world.versus.tally[0])
	for i in 300:
		if main.world.fighters[0].state == "revive":
			break
		await physics_frame
	check("comes back", main.world.fighters[0].state == "revive" and main.world.versus.phase == "play", main.world.fighters[0].state)
	check("and it goes on with what is left", main.world.targets.left() == 9 and main.world.versus.played > 20, main.world.targets.left())


func _the_end() -> void:
	while main.world.versus.phase == "play" and failed < 30:
		await break_one()
	check("all ten are broken", main.world.targets.left() == 0 and main.world.versus.ended_by == "targets", main.world.versus.ended_by)
	check("it says so", main.match_hud._word.get("text", "") == "COMPLETE!", main.match_hud._word)
	await wait_for("cleared")
	var e: Dictionary = main.solo.ending
	check("the end has his time", e.course == "camp" and e.fighter == "flak" and e.color == 1 and e.frames == main.world.versus.played and e.falls == 1 and e.record and e.before == 0, e)
	check("and it is kept", main.solo.best_time("flak", "camp") == e.frames and not main.solo.is_on(), main.solo.targets_best)
	check("nothing happens by accident", names()[0] == "ONCE MORE" and m.screen == "cleared")
	m.act(KEYS, "ok")
	check("the first press is too early", m.screen == "cleared")
	await frames(70)
	check("then there is a choice", names() == ["ONCE MORE", "NEXT COURSE", "ANOTHER COURSE", "ANOTHER FIGHTER", "MAIN MENU"], names())


func _again() -> void:
	m.act(KEYS, "ok")
	check("once more, at once", main.solo.is_targets() and main.world.versus.rules.count == 1 and not m.is_open(), m.screen)
	var gold: int = Course.time_for(main.solo.targets, "camp", "flak", "gold")
	var first: int = main.solo.best_time("flak", "camp")
	await finish_in(gold)
	var e: Dictionary = main.solo.ending
	check("gold, and faster than before", e.medal == "gold" and e.record == (gold < first) and e.before == first, e)
	await frames(70)
	m.act(KEYS, "ok")
	await finish_in(gold + 400)
	e = main.solo.ending
	check("slower is no record, and the best one stays", not e.record and e.before == mini(gold, first) and main.solo.best_time("flak", "camp") == mini(gold, first), e)
	await frames(70)
	choose("NEXT COURSE")
	await frames(3)
	check("the next course begins with a look around", main.data.stage.id == "circus" and main.world.versus.rules.count == 3 and main.world.targets.left() == 10, main.data.stage.id)
	check("its ropes are there", main.stage_view._built.circus.cables.size() == 4 and main.stage_view._built.circus.lively.size() == 1)
	await frames(60)


func _replay() -> void:
	main.replays.folder = TAPES
	main.retry()
	await to_play()
	await frames(260)
	main.retry()
	await frames(5)
	check("what he breaks off is not kept", main.replays.all().is_empty(), main.replays.all().size())
	await to_play()
	# By hand, as a recording knows nothing of somebody who is put somewhere.
	var f = main.world.fighters[0]
	main.world.targets.broken = main.world.targets.broken.map(func(_b): return 1)
	await wait_for("cleared")
	check("a finished one is", main.replays.last != "" and main.replays.all().size() == 1, main.replays.last)
	var head: Dictionary = main.replays.all()[0].head
	check("with his time", main.Replays.result_text(head) == "All targets in " + Course.time_text(head.played), main.Replays.result_text(head))
	check("it can be watched from here", m.target_screens.can_watch() and f.index == 0)
	await frames(70)
	m.act(KEYS, "more")
	check("it plays", main.mode == "replay" and m.screen == "watch" and main.world.targets.left() == 10 and main.world.fighters.size() == 1, [main.mode, m.screen])
	await frames(40)
	m.act(KEYS, "back")
	check("and leads back to the end", m.screen == "cleared" and main.mode == "versus" and main.world.targets.left() == 0, [m.screen, main.mode])
	main.to_title()
	m.go_to("replays")
	await frames(3)
	check("the list of replays knows the course", m._tapes.size() == 1 and m._tapes[0].trouble == "" and m._tapes[0].head.stage == "circus", m._tapes)
	# Many tries do not push out a match.
	var bytes := FileAccess.get_file_as_bytes(m._tapes[0].path)
	for i in 24:
		var file := FileAccess.open(TAPES.path_join("try_%02d%s" % [i, m._tapes[0].path.get_file().substr(m._tapes[0].path.get_file().rfind("."))]), FileAccess.WRITE)
		file.store_buffer(main.Replays.Recording.with_head(bytes, head.merged({"when": head.when - 100 - i}, true)))
		file.close()
	main.replays._tidy()
	check("only the last twenty tries stay", main.replays.all().size() == int(main.replays.how.keep_last_courses), main.replays.all().size())
	for file in DirAccess.get_files_at(TAPES):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TAPES.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TAPES))
	main.replays.folder = ""
	main.replays.last = ""
	main.to_title()
	await frames(5)


func _times() -> void:
	m.open("scores")
	await frames(3)
	m.act(KEYS, "right")
	await frames(3)
	check("the best times have a page", m.run_screens._page == 1 and main.solo.fastest("camp") == "flak" and main.solo.fastest("clock") == "", main.solo.targets_best)
	m.act(KEYS, "left")
	check("and back to the scores", m.run_screens._page == 0)
	m.act(KEYS, "back")
	check("and out", m.screen != "scores", m.screen)


func _files() -> void:
	main.solo.path = FILE
	main.solo.save()
	var was: Dictionary = main.solo.targets_best.duplicate(true)
	main.solo.targets_best = {}
	main.solo.course = "camp"
	main.solo.recall()
	check("the best times are there next time", main.solo.targets_best == was and not was.is_empty(), main.solo.targets_best)
	check("and the course he was on", main.solo.course == "circus", main.solo.course)
	for bad in ['{"targets": 5}', '{"targets": {"best": {"flak": {"camp": -4, "moon": 9, "circus": "x"}, "nobody": {"camp": 50}}, "course": "moon"}}', '{"targets": {"best": []}}']:
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		main.solo.targets_best = {}
		main.solo.recall()
		check("nonsense in the file does no harm", main.solo.targets_best.is_empty() and main.solo.course in main.solo.courses(), main.solo.targets_best)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	main.solo.path = ""


func _all_courses() -> void:
	for id in main.solo.courses():
		for fighter in ["talon", "trotter"]:
			main.solo.begin_course(id, fighter, 0)
			m.close()
			main.begin_fight()
			await frames(30)
			await to_play()
			var b: Dictionary = main.world.blast
			var worst := 0.0
			for i in 40:
				put(lerpf(b.left + 10.0, b.right - 10.0, fmod(i * 0.37, 1.0)), lerpf(b.bottom + 20.0, b.top - 12.0, fmod(i * 0.61, 1.0)))
				await frames(3)
				var rig = main.camera_rig
				var wide: float = rig.height * main._aspect()
				worst = maxf(worst, maxf(maxf(b.left - (rig.center.x - wide * 0.5), rig.center.x + wide * 0.5 - b.right), maxf(b.bottom - (rig.center.y - rig.height * 0.5), rig.center.y + rig.height * 0.5 - b.top)))
			check("%s with %s: the picture never leaves the course" % [id, fighter], worst < 0.5, worst)
	main.to_title()
	await frames(10)
