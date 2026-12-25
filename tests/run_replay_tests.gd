extends SceneTree
## Starts the real game, plays a match to the end, and watches it again: from the results and from the list, with pause,
## jumps, slow and fast. What is shown has to be the match that was played, wherever one jumps to. Run:
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_replay_tests.gd [-- 1/4]

const Recording := preload("res://sim/recording.gd")
const Menus := preload("res://view/menus.gd")
const KEYS := -1

var folder := "user://replay_test_%d" % OS.get_process_id()
var main
var m
var p
var passed := 0
var failed := 0
## The fingerprint of the real match after every frame.
var truth := {}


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


func key(code: int, hold := 2) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(hold if down else 2)


func button(which: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = which
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await frames(2)


func choose(text: String) -> void:
	var at: int = m.rows().find_custom(func(r): return r.text == text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, m.rows().map(func(r): return r.text))
	m._row[m.screen] = maxi(at, 0)
	await key(KEY_ENTER)


## A jump may take a few ticks.
func arrive() -> void:
	while p._goal >= 0:
		await physics_frame


func files() -> Array:
	return main.replays._files()


func _run() -> void:
	m = main.menus
	p = main.playback
	await frames(5)
	check("a game started by a script leaves the player's replays alone", main.replays.folder == "")
	main.replays.folder = folder
	# Each part stands on its own.
	var parts := [[_empty_list, _a_match, _from_the_results, _from_the_list], [_a_match, _everywhere, _stars_and_the_bin], [_broken_off, _another_version], [_numbers_tried_out, _what_does_not_count]]
	for i in parts.size():
		if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args()[0] == "%d/%d" % [i + 1, parts.size()]:
			for part in parts[i]:
				await part.call()
			await _clear_away()
			if i == parts.size() - 1:
				main.begin_versus([{"id": "talon", "color": 0, "source": Menus.CPU, "level": 1}, {"id": "yuzu", "color": 0, "source": Menus.CPU, "level": 1}])
				main.world.versus.rules.stocks = 0
				m.close()
				await frames(1500)
				check("nothing is saved before a match has ended", files().is_empty(), files())
	main.queue_free()
	await frames(20)
	var left := Array(DirAccess.get_files_at(folder))
	if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args()[0] == "4/4":
		check("closing the game in the middle of a match saves it", left.size() == 1 and left[0].ends_with("Talon-Yuzu.replay"), left)
	for f in left:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	# The sound thread needs a moment of real time to let go of the last song.
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _clear_away() -> void:
	main.to_title()
	for t in main.replays.all():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(t.path))


func _empty_list() -> void:
	check("the title has the replays", m.screen == "title")
	await choose("REPLAYS")
	check("the list is empty at first", m.screen == "replays" and m._tapes.is_empty(), [m.screen, m._tapes])
	for code in [KEY_DOWN, KEY_ENTER, KEY_TAB, KEY_DELETE]:
		await key(code)
	check("...and nothing happens in it", m.screen == "replays")
	await key(KEY_ESCAPE)
	check("Escape goes back to the title", m.screen == "title", m.screen)


## Plays on until the results are there, and notes how the match was after every frame.
func _to_the_results(limit := 9000) -> void:
	for i in limit:
		if m.screen == "results" or i > 0 and i == limit - 1:
			return
		await physics_frame
		truth[main.world.frame] = main.world.state_hash()


func _a_match() -> void:
	main.rules = main.data.rules.duplicate()
	main.rules.stocks = 2
	main.rules.launch_rate = 1.4
	main.data.settings.ko_slow_motion = true
	main.stage_choice = "rooftop"
	main.begin_versus([{"id": "flak", "color": 2, "source": Menus.CPU, "level": 9}, {"id": "flak", "color": 2, "source": Menus.CPU, "level": 8}, {"id": "yuzu", "color": 4, "source": Menus.CPU, "level": 8}])
	m.close()
	check("the match is being written down", main.replays.tape != null)
	truth.clear()
	await _to_the_results(500)
	# In the middle of it somebody changes an option.
	main.data.settings.tap_jump = false
	main.data.settings.input_buffer_frames = 9
	await _to_the_results()
	main.data.settings.tap_jump = true
	main.data.settings.input_buffer_frames = 4
	check("it comes to an end", m.screen == "results", m.screen)
	check("and is saved", files().size() == 1 and main.replays.last != "" and main.replays.tape == null, files())
	var size := FileAccess.get_file_as_bytes(main.replays.last).size()
	print("        %s: %d bytes, %d frames" % [main.replays.last.get_file(), size, main.world.frame])
	check("in a few thousand bytes", size < 20000, size)


func same_as_then() -> bool:
	return main.world.state_hash() == truth.get(main.world.frame)


func _from_the_results() -> void:
	var before: Array = [main.world.state_hash(), m._result.duplicate(true), main.wins.duplicate(), main.colors.duplicate(), main.player_names.duplicate(), main.data.stage.id]
	await frames(50)
	before[0] = main.world.state_hash()
	await key(KEY_TAB)
	check("Tab in the results shows it again", main.mode == "replay" and m.screen == "watch", [main.mode, m.screen])
	check("on the same stage, with the same ones in the same clothes", main.data.stage.id == "rooftop" and main.world.fighters.map(func(f): return f.character.id) == ["flak", "flak", "yuzu"] and main.colors == before[3], main.colors)
	check("nobody plays", main.cpus == [null, null, null] and range(3).all(func(i): return main.devices.held_by(i).is_empty()))
	check("everybody is called what he was called", main.player_names == before[4], main.player_names)
	check("the match display is there", main.match_hud.visible)
	check("the song is that of the stage", main.music.current == main.data.stage.music, main.music.current)
	var wrong := 0
	var seen := 0
	for i in 400:
		await physics_frame
		if truth.has(main.world.frame):
			seen += 1
			wrong += int(not same_as_then())
	check("it is the same match", seen > 350 and wrong == 0, [seen, wrong])
	check("with the same sounds", main.sounds.played.size() > 5)
	await key(KEY_ESCAPE)
	check("Escape leads back to the results", m.screen == "results" and main.mode == "versus", [m.screen, main.mode])
	check("and everything there is as it was", [m._result, main.wins, main.colors, main.player_names, main.data.stage.id] == before.slice(1), [m._result, before[1]])
	await frames(60)
	check("still", m.screen == "results" and main.world.versus.phase == "over" and main.world.versus.winner == before[1].winner)
	check("watching is no match of its own", files().size() == 1, files())
	await choose("MAIN MENU")


func _from_the_list() -> void:
	await choose("REPLAYS")
	check("the list has it", m._tapes.size() == 1 and m._tapes[0].trouble == "", m._tapes)
	var h: Dictionary = m._tapes[0].head
	check("with who played, where and when", h.fighters == ["flak", "flak", "yuzu"] and h.stage == "rooftop" and absi(h.when - int(Time.get_unix_time_from_system())) < 100 and h.winner == main.replays.read(m._tapes[0].path).head.winner)
	check("every lost stock has its mark", h.kos.size() >= 4 and h.kos.all(func(k): return truth.has(k[0])), h.kos)
	await key(KEY_ENTER)
	check("Enter shows it", main.mode == "replay" and m.screen == "watch")
	await frames(20)
	await key(KEY_SPACE)
	var at: int = main.world.frame
	await frames(20)
	check("Space stops it", main.paused and main.world.frame == at, [at, main.world.frame])
	await key(KEY_RIGHT)
	check("then right goes one frame further", main.world.frame == at + 1 and same_as_then(), [at, main.world.frame])
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	check("and left one back", main.world.frame == at - 1 and same_as_then(), [at, main.world.frame])
	check("the line is there", p._strength() == 1.0, p._strength())
	await frames(200)
	check("...and gets out of the way after a while, also when paused", p._strength() == 0.0, p._strength())
	await key(KEY_RIGHT)
	await key(KEY_LEFT)
	check("...where it stays while one goes frame by frame", p._strength() == 0.0 and main.world.frame == at - 1, [p._strength(), main.world.frame])
	await key(KEY_P)
	await frames(10)
	check("P lets it go on", not main.paused and main.world.frame > at + 5)
	at = main.world.frame
	await key(KEY_RIGHT)
	await arrive()
	check("while it runs, right jumps five seconds", main.world.frame >= at + 300 and main.world.frame < at + 310 and same_as_then(), main.world.frame - at)
	at = main.world.frame
	await key(KEY_LEFT)
	await arrive()
	check("and left goes back as far", main.world.frame <= at - 290 and main.world.frame > at - 302 and same_as_then(), main.world.frame - at)
	await key(KEY_DOWN)
	at = main.world.frame
	await frames(40)
	check("down is half as fast", p.speed() == 0.5 and absi(main.world.frame - at - 20) <= 2 and same_as_then(), [p.speed(), main.world.frame - at])
	await key(KEY_DOWN)
	at = main.world.frame
	await frames(40)
	check("...and again a quarter", p.speed() == 0.25 and absi(main.world.frame - at - 10) <= 2, [p.speed(), main.world.frame - at])
	check("which never closes in on anybody", main.ko_focus < 0.01, main.ko_focus)
	for i in 5:
		await key(KEY_UP)
	at = main.world.frame
	await frames(40)
	check("up is up to four times as fast", p.speed() == 4.0 and absi(main.world.frame - at - 160) <= 8 and same_as_then(), [p.speed(), main.world.frame - at])
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	check("and back to normal", p.speed() == 1.0)
	var kos: Array = p.tape.head.kos
	p.go_to(0)
	await arrive()
	for k in kos.slice(0, 3):
		await key(KEY_TAB)
		await arrive()
		check("Tab goes to a moment before a knockout", main.world.frame >= k[0] - 240 and main.world.frame < k[0] - 230, [main.world.frame, k])
	# To the end.
	p.go_to(p.tape.frames - 30)
	while not p.is_over:
		await physics_frame
	check("at the end it stops", main.paused and main.world.frame == p.tape.frames and not p.is_lost, main.world.frame)
	check("with the same winner", main.world.versus.phase == "over" and main.world.versus.winner == p.tape.head.winner and same_as_then())
	await key(KEY_LEFT)
	await arrive()
	check("left goes on five seconds before that", not p.is_over and not main.paused and main.world.frame < p.tape.frames - 290, main.world.frame)
	p.go_to(p.tape.frames)
	await arrive()
	await key(KEY_RIGHT)
	await frames(3)
	check("right ends it again", p.is_over)
	await key(KEY_ENTER)
	check("Enter then begins from the start", not main.paused and main.world.frame < 10, main.world.frame)
	await key(KEY_ESCAPE)
	check("Escape goes back to the list", m.screen == "replays" and main.mode == "title", m.screen)
	# All of it with a gamepad.
	await button(JOY_BUTTON_A)
	check("A shows it as well", m.screen == "watch")
	await button(JOY_BUTTON_START)
	check("Start pauses", main.paused)
	at = main.world.frame
	await button(JOY_BUTTON_DPAD_RIGHT)
	check("the D-pad goes one frame further", main.world.frame == at + 1, main.world.frame - at)
	await button(JOY_BUTTON_A)
	check("A goes on", not main.paused)
	await button(JOY_BUTTON_Y)
	await arrive()
	check("Y goes to a knockout", absi(main.world.frame - kos[0][0] + 240) < 8, [main.world.frame, kos[0]])
	await button(JOY_BUTTON_B)
	check("B leaves", m.screen == "replays")
	await button(JOY_BUTTON_Y)
	check("Y gives a star", m._tapes[0].head.kept)
	await button(JOY_BUTTON_X)
	check("X asks before it deletes", m._doomed == m._tapes[0].path and files().size() == 1)
	await button(JOY_BUTTON_DPAD_DOWN)
	check("...and anything else means no", m._doomed == "")


## Back and forth without any order.
func _everywhere() -> void:
	main.watch(main.replays.last)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wrong := []
	for i in 24:
		var to := rng.randi_range(0, p.tape.frames)
		p.go_to(to)
		await arrive()
		if main.world.frame != to or to > 0 and not same_as_then() and truth.has(to):
			wrong.append([to, main.world.frame])
		await frames(rng.randi_range(0, 8))
		if not same_as_then() and truth.has(main.world.frame):
			wrong.append([to, main.world.frame])
	check("wherever one jumps to, it is that moment of the match", wrong.is_empty(), wrong)
	var t := Time.get_ticks_usec()
	for i in 10:
		p.go_to(main.world.frame - 1)
	print("        one frame back takes %.1f ms" % ((Time.get_ticks_usec() - t) / 10000.0))
	t = Time.get_ticks_usec()
	p.go_to(0)
	p.go_to(300)
	print("        five seconds take %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	# Through all of it, with every check on the way.
	p._speed_at = p.how.speeds.size() - 1
	p.go_to(0)
	while not p.is_over:
		await physics_frame
	check("it agrees with what was written down to the end", not p.is_lost and main.world.frame == p.tape.frames)
	main.leave_replay()


## Puts copies next to it, one a day.
func _more(n: int) -> void:
	var path: String = main.replays.all()[0].path
	var it = main.replays.read(path)
	for i in n:
		it.head.when -= 86400
		main.replays._save(it)


func _stars_and_the_bin() -> void:
	_more(3)
	m.open("replays")
	check("the newest is on top", m._tapes.size() == 4 and range(3).all(func(i): return m._tapes[i].head.when > m._tapes[i + 1].head.when), m._tapes.map(func(t): return t.head.when))
	m._row.replays = 3
	await key(KEY_TAB)
	check("Tab gives a star", m._tapes[3].head.kept and main.replays.all()[3].head.kept)
	check("...and it can still be watched", main.replays.read(m._tapes[3].path) != null)
	main.replays.how.keep_last = 2
	main.replays._tidy()
	var left: Array = main.replays.all()
	check("the oldest make room, but not one with a star", left.size() == 3 and left[2].head.kept and not left[0].head.kept and not left[1].head.kept, left.map(func(t): return t.file))
	main.replays.how.keep_last = 100
	m.open("replays")
	m._row.replays = 1
	await key(KEY_DELETE)
	check("Delete asks first", files().size() == 3 and m._doomed == m._tapes[1].path)
	await key(KEY_DOWN)
	await key(KEY_DELETE)
	check("...and something else in between means no", files().size() == 3 and m._doomed == m._tapes[2].path)
	m._row.replays = 1
	m._doomed = ""
	var path: String = m._tapes[1].path
	# Not into the real bin.
	main.replays.use_bin = false
	await key(KEY_DELETE)
	await key(KEY_DELETE)
	check("twice deletes it", files().size() == 2 and m._tapes.size() == 2 and not FileAccess.file_exists(path), files())
	_more(30)
	m.open("replays")
	m._row.replays = 0
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	check("right turns a page", m._row.replays == 16, m._row.replays)
	await frames(3)
	check("the chosen one is always in sight", m._tapes_from <= 16 and m._tapes_from + m.TAPES_SHOWN > 16, m._tapes_from)
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	await key(KEY_UP)
	check("up from the first is the last", m._row.replays == m._tapes.size() - 1, m._row.replays)
	for t in m._tapes.slice(1):
		main.replays.erase(t.path)
	var f := FileAccess.open(folder.path_join("broken.replay"), FileAccess.WRITE)
	f.store_string("ABR1 is not enough")
	f.close()
	m.open("replays")
	check("a broken file is in the list, and says so", m._tapes.size() == 2 and m._tapes[1].trouble != "" and m._tapes[1].head.is_empty(), m._tapes)
	m._row.replays = 1
	for code in [KEY_ENTER, KEY_TAB]:
		await key(code)
	check("...and cannot be watched", m.screen == "replays")
	await key(KEY_DELETE)
	await key(KEY_DELETE)
	check("...but deleted", files().size() == 1, files())


func _broken_off() -> void:
	main.begin_versus([{"id": "halvard", "color": 0, "source": KEYS, "level": 9}, {"id": "talon", "color": 0, "source": Menus.CPU, "level": 1}])
	m.close()
	await frames(400)
	main.to_title()
	check("a match of a few seconds is not kept", files().is_empty() and main.replays.last == "", files())
	main.rules.stocks = 0
	main.rematch()
	m.close()
	await frames(200)
	await key(KEY_D, 30)
	await key(KEY_U, 6)
	await frames(1200)
	var hash_: int = main.world.state_hash()
	var at: int = main.world.frame
	main.to_title()
	var all: Array = main.replays.all()
	check("one of twenty seconds is", all.size() == 1 and all[0].head.winner == -1, all.map(func(t): return t.file))
	check("and says how it ended", main.replays.result_text(all[0].head) == "Broken off")
	check("it can be watched", main.watch(all[0].path))
	p.go_to(at)
	await arrive()
	check("up to where it stopped, with every press", main.world.frame == at and main.world.state_hash() == hash_, [main.world.frame, at])
	main.leave_replay()


func _another_version() -> void:
	var path: String = main.replays.all()[0].path
	var bytes := FileAccess.get_file_as_bytes(path)
	var head: Dictionary = main.replays._head_of(path)
	main.replays._write(folder.path_join("old.replay"), Recording.with_head(bytes, head.merged({"print": 1, "version": "0.9.0", "when": 1}, true)))
	m.open("replays")
	check("one made with other numbers cannot be shown, and says why", m._tapes[-1].trouble.contains("0.9.0"), m._tapes[-1].trouble)
	m._row.replays = m._tapes.size() - 1
	await key(KEY_ENTER)
	check("...", m.screen == "replays" and m._tape_note.contains("0.9.0"), m._tape_note)
	# The same numbers, but the match goes another way: as if the game itself had changed.
	var it = main.replays.read(path)
	it.checks[7] += 1
	it.head.version = "1.2.9"
	main.replays._write(folder.path_join("odd.replay"), it.to_bytes())
	check("one that is not the same any more begins", main.watch(folder.path_join("odd.replay")))
	for i in 700:
		await physics_frame
	check("...and stops where it goes another way", p.is_lost and p.is_over and main.world.frame == 480, main.world.frame)
	await key(KEY_LEFT)
	await arrive()
	check("what came before can still be seen", not p.is_lost and main.world.frame < 200, main.world.frame)
	main.leave_replay()


## The value editor can change shared numbers until the game is closed.
func _numbers_tried_out() -> void:
	var usual: float = main.data.common.shield_max
	main.data.common.shield_max = 33.0
	main.rules = main.data.rules.duplicate()
	main.rules.stocks = 1
	main.rules.start_percent = 110
	main.begin_versus([{"id": "talon", "color": 0, "source": Menus.CPU, "level": 9}, {"id": "flak", "color": 0, "source": Menus.CPU, "level": 9}])
	m.close()
	await _to_the_results()
	main.data.common.shield_max = usual
	var head: Dictionary = main.replays._head_of(main.replays.last)
	check("numbers that were tried out go into the replay", head.numbers == {"shield_max": 33.0}, head.numbers)
	main.watch(main.replays.last)
	check("it is played with them", main.data.common.shield_max == 33.0 and main.world.fighters[0].c.shield_max == 33.0)
	p.go_to(p.tape.frames)
	await arrive()
	check("...and is the same match", not p.is_lost and main.world.frame == p.tape.frames)
	main.leave_replay()
	check("afterwards the usual ones count again", main.data.common.shield_max == usual)


func _what_does_not_count() -> void:
	var n := files().size()
	main.begin_training("flak", "yuzu")
	await frames(150)
	check("training is not written down", main.replays.tape == null)
	main.to_title()
	await frames(150)
	check("nor is what goes on behind the title", main.replays.tape == null and files().size() == n)
	# A folder that cannot be written to must not stop anybody from playing.
	main.replays.folder = "Q:/nowhere/at all"
	main.begin_versus([{"id": "talon", "color": 0, "source": Menus.CPU, "level": 9}, {"id": "flak", "color": 0, "source": Menus.CPU, "level": 9}])
	m.close()
	await _to_the_results()
	check("without a place to save, the match just ends", m.screen == "results" and main.replays.last == "")
	await frames(50)
	await key(KEY_TAB)
	check("...and there is nothing to watch", m.screen == "results")
	main.replays.folder = folder
	main.to_title()
