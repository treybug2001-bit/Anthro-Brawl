extends SceneTree
## Starts the real game and plays Survival by pressing keys: the solo menu, choosing a fighter, the screen before a round,
## opponents who take each other's place, healing, leaving and going on, the end, the best results, and the replay.

const Colors := preload("res://view/colors.gd")
const Cpu := preload("res://sim/cpu.gd")
const BossBrain := preload("res://sim/boss_brain.gd")
const Pad := preload("res://sim/pad.gd")
const KEYS := -1
const FILE := "user://test_survival.json"
const TAPES := "user://test_survival_replays"

## Plays a fighter who walks to the right until there is no stage left, or stands still.
class Walker:
	var goes := true
	func think(_w):
		return Pad.make(1, 0, 0) if goes else Pad.new()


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


## Nobody interferes, and the fight has begun.
func to_play() -> void:
	for i in main.cpus.size():
		main.cpus[i] = null
	while main.world.versus.phase == "count":
		await physics_frame


func knock_out(i: int, by: int) -> void:
	var f = main.world.fighters[i]
	f._leave_ground()
	f._set_state("fall", 0)
	f.percent = maxf(f.percent, f.health)
	f.x = main.world.blast.right + 30.0
	f.y = 20.0
	f.hit_by = by
	f.hit_age = 0
	await frames(2)


func until_next(i: int) -> void:
	for n in 200:
		if main.world.fighters[i].state == "revive":
			return
		await physics_frame


## All of this round, until the next screen.
func survive() -> void:
	await to_play()
	while main.world.versus.phase == "play":
		for i in range(1, main.world.fighters.size()):
			if main.world.versus.phase == "play" and not main.world.fighters[i].state in ["gone", "revive"]:
				await knock_out(i, 0)
		await frames(1)
		for i in range(1, main.world.fighters.size()):
			if main.world.fighters[i].state == "revive":
				main.world.fighters[i]._set_state("fall", 0)
	check("the round is survived", main.world.versus.has_won(0), main.world.versus.places)
	await wait_for("round")


func wait_for(screen: String) -> void:
	for i in 500:
		if m.screen == screen:
			return
		await physics_frame
	check("the screen %s comes" % screen, false, m.screen)


func _run() -> void:
	m = main.menus
	check("a script does not touch his runs", main.solo.path == "", main.solo.path)
	await frames(20)
	await _choosing()
	await _newcomers()
	await _healing()
	await _leaving()
	await _three()
	await _the_boss()
	await _falling()
	await _replay()
	await _giving_up()
	await _scores()
	await _both_modes()
	await _files()
	main.queue_free()
	await frames(20)
	OS.delay_msec(300)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _choosing() -> void:
	choose("SOLO")
	check("nothing to go on with yet", names() == ["ARCADE", "SURVIVAL", "BREAK THE TARGETS", "BEST SCORES", "BACK"], names())
	choose("SURVIVAL")
	check("one fighter is chosen", m.screen == "select" and m.picks.size() == 1 and m.picking_for == "survival", [m.screen, m.picks.size()])
	check("teams do not matter here", not m._in_teams())
	await frames(5)
	await key(KEY_ESCAPE)
	check("back from there", m.screen == "solo", m.screen)
	choose("SURVIVAL")
	await frames(5)
	var difficulty: String = main.solo.difficulty
	m.act(KEYS, "down")
	check("there is no difficulty to choose", main.solo.difficulty == difficulty)
	while m.picks[0].id != "halvard":
		m.act(KEYS, "right")
	m.act(KEYS, "color")
	m.act(KEYS, "ok")
	await frames(3)
	m.act(KEYS, "ok")
	check("the first round waits", m.screen == "round" and main.solo.is_survival() and main.solo.run.state.fighter == "halvard" and main.solo.run.state.color == 1, [m.screen, main.solo.run])
	check("with its stage behind", main.data.stage.id == main.solo.run.fight().stage and main.sightseeing)
	await frames(30)


func _newcomers() -> void:
	var line: Array = main.solo.run.state.next.places[0].duplicate(true)
	await key(KEY_ENTER)
	check("into the fight", not m.is_open() and main.mode == "versus" and main.solo.is_survival(), [m.screen, main.mode])
	var world = main.world
	check("against the first of the line", world.fighters.size() == 2 and world.fighters[1].character.id == line[0].id and main.cpus[1].level == line[0].level and main.cpus[0] == null)
	check("the bodies of the others are ready, out of sight", main._bench.size() == 4 and main._bench.values().all(func(v): return not v.visible and v.process_mode == Node.PROCESS_MODE_DISABLED), main._bench.size())
	while world.versus.phase == "count":
		await physics_frame
	main.match_hud.queue_redraw()
	for n in range(1, 3):
		var old = main.fighter_views[1]
		await knock_out(1, 0)
		await until_next(1)
		await frames(2)
		var view = main.fighter_views[1]
		check("number %d has his own body" % (n + 1), view != old and view.visible and not old.visible and view.fighter == world.fighters[1] and world.fighters[1].character.id == line[n].id, line[n].id)
		check("and his own clothes and name", main.colors[1] == Colors.clean(line[n].id, line[n].color) and view.color == main.colors[1] and main.player_names[1] == "CPU %d" % line[n].level, [main.colors, main.player_names])
		check("somebody plays him", main.cpus[1] is Cpu and main.cpus[1].level == line[n].level and main.cpus[0] == null)
		var v = main.sounds.voices
		check("he does not say that he is back", not v._remarks.any(func(r): return r[0] == 1 and r[1] == "back"), v._remarks)
	check("the counter goes up", main.match_hud._beaten[0] == 2, main.match_hud._beaten)
	await key(KEY_ESCAPE)
	check("the pause belongs to Survival", m.screen == "pause" and names() == ["RESUME", "OPTIONS", "CONTROLS", "END THE RUN"], names())
	choose("RESUME")
	check("and it goes on", not m.is_open() and not main.paused)


func _healing() -> void:
	main.world.fighters[0].percent = 88.0
	await survive()
	var s: Dictionary = main.solo.run.state
	check("five beaten, and the next round waits", m.screen == "round" and s.round == 1 and s.beaten == 5 and not s.over, s)
	check("some of it has healed", s.percent == 88.0 - main.solo.survival.heal and main.solo.outcome.before == 88.0, s.percent)
	m.act(KEYS, "ok")
	check("whoever is still hitting buttons does not skip it", m.screen == "round")
	await frames(60)
	check("the next stage is behind it", main.data.stage.id == main.solo.run.fight().stage)


func _leaving() -> void:
	var was: Dictionary = main.solo.run.state.duplicate(true)
	await key(KEY_ESCAPE)
	check("he can leave there", m.screen == "solo" and not main.solo.is_on() and main.mode == "title", [m.screen, main.mode])
	check("and the run waits", names() == ["GO ON WITH SURVIVAL", "ARCADE", "SURVIVAL", "BREAK THE TARGETS", "BEST SCORES", "BACK"] and "round 2" in m.rows()[0].hint and "5 beaten" in m.rows()[0].hint, m.rows()[0])
	choose("GO ON WITH SURVIVAL")
	check("just as he left it", m.screen == "round" and main.solo.run.state == was, main.solo.run.state)
	await frames(25)
	m.act(KEYS, "ok")
	check("his damage is still there", main.world.fighters[0].percent == was.percent and main.world.fighters[1].percent == main.solo.survival.rounds[1].percent, main.world.fighters[0].percent)
	await survive()
	await frames(60)


func to_round(n: int) -> void:
	main.solo.run.state.round = n
	main.solo.run.state.next = main.solo.run.next_from("")
	m.survival_screens.to_round()
	await frames(50)


func _three() -> void:
	check("the third round has pairs", main.solo.run.fight().places == 2)
	await to_round(5)
	var places: Array = main.solo.run.state.next.places
	m.act(KEYS, "ok")
	check("three at once, in a team", main.world.fighters.size() == 4 and main.world.versus.team == [0, 1, 1, 1], main.world.versus.team)
	await to_play()
	await knock_out(2, 0)
	await until_next(2)
	await frames(2)
	check("only one of them is replaced", main.fighter_views[2].fighter.character.id == places[1][1].id and main.world.fighters[1].character.id == places[0][0].id and main._in_picture == [0, 0, 1, 0], main._in_picture)
	await survive()


func _the_boss() -> void:
	await to_round(4)
	check("the boss waits", main.solo.run.fight().kind == "boss" and main.data.stage.id == main.solo.survival.boss_stage)
	m.act(KEYS, "ok")
	check("with a brain of his own and his health", main.cpus[1] is BossBrain and main.world.fighters[1].health == main.solo.survival.rounds[4].health, main.world.fighters[1].health)
	await survive()
	check("beaten like anybody else", main.solo.run.state.round == 5, main.solo.run.state.round)


func _falling() -> void:
	await frames(60)
	await to_round(0)
	var before: int = main.solo.run.state.beaten
	m.act(KEYS, "ok")
	await to_play()
	await frames(20)
	await knock_out(1, 0)
	await until_next(1)
	await frames(20)
	var who: String = main.world.fighters[1].character.id
	await knock_out(0, 1)
	await wait_for("held")
	var e: Dictionary = main.solo.ending
	check("one fall ends it", m.screen == "held" and not main.solo.is_on() and main.solo.survival_kept.is_empty(), m.screen)
	check("with everybody he has beaten", e.beaten == before + 1 and e.by == who and e.fell and e.record and e.fighter == "halvard", e)
	check("that is his best result", main.solo.survival_best.halvard.beaten == e.beaten and main.solo.best_survivor() == "halvard", main.solo.survival_best)
	m.act(KEYS, "ok")
	check("not skipped by accident", m.screen == "held" and m.survival_screens._shown < m.survival_screens._steps())
	await frames(60)
	m.act(KEYS, "ok")
	check("one press shows all of it", m.survival_screens._shown == m.survival_screens._steps() and m.screen == "held")
	m.act(KEYS, "ok")
	check("and another one right after it does nothing yet", m.screen == "held")
	await frames(30)
	check("and then there is a choice", names() == ["ONCE MORE", "ANOTHER FIGHTER", "MAIN MENU"], names())


## From the end of the run: forward over the change, back before it, and there again. Here they really walk off the
## stage, as a recording knows nothing of somebody who is put behind the line.
func _replay() -> void:
	main.replays.folder = TAPES
	main.solo.begin_survival("halvard", 1)
	m.survival_screens.to_round()
	await frames(50)
	m.act(KEYS, "ok")
	var he := Walker.new()
	he.goes = false
	for i in 3000:
		main.cpus[0] = he
		if not main.cpus[1] is Walker:
			main.cpus[1] = Walker.new()
		he.goes = main.world.versus.turn[1] == 1 and main.world.fighters[1].state != "revive"
		if he.goes:
			main.cpus[1].goes = false
		if m.screen == "held":
			break
		await physics_frame
	check("one walked off, and then he did", m.screen == "held" and main.solo.ending.beaten == 1 and main.solo.ending.by == "" and main.solo.ending.fell, main.solo.ending)
	await frames(60)
	m.act(KEYS, "ok")
	await frames(30)
	check("the last round can be watched", main.replays.last != "" and m.survival_screens.can_watch(), main.replays.last)
	var ids := [main.world.versus.line_of(1)[0].id, main.world.versus.line_of(1)[1].id]
	var state := [main.world.versus.stocks.duplicate(), main.world.fighters[1].character.id]
	m.act(KEYS, "more")
	check("from the end of the run", main.mode == "replay" and m.screen == "watch", [main.mode, m.screen])
	check("it begins with the first one", main.world.fighters[1].character.id == ids[0] and main._bench.size() == 4, main.world.fighters[1].character.id)
	var p = main.playback
	var end: int = p.tape.frames
	check("the replay says what it is", main.Replays.result_text(p.tape.head) == "Survival, 1 beaten", main.Replays.result_text(p.tape.head))
	for spot in [[end - 30, 1], [200, 0], [end - 20, 1]]:
		p.go_to(spot[0])
		for i in 400:
			if p._goal < 0:
				break
			await physics_frame
		await frames(2)
		var turn: int = main.world.versus.turn[1]
		check("at frame %d the right one is there" % spot[0], turn == spot[1] and main.world.fighters[1].character.id == ids[turn] and main.fighter_views[1].visible and main._in_picture[1] == turn and not p.is_lost, [turn, main.world.fighters[1].character.id, p.is_lost])
		check("and nobody else", main._bench.values().all(func(v): return not v.visible) and main._bench.size() == 4)
	await frames(60)
	check("it is the same match to the end", not p.is_lost)
	m.act(KEYS, "back")
	check("and it leads back to the end of the run", m.screen == "held" and main.mode == "versus" and [main.world.versus.stocks, main.world.fighters[1].character.id] == state and main._in_picture[1] == 1, [m.screen, main.world.versus.stocks])
	for file in DirAccess.get_files_at(TAPES):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TAPES.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TAPES))
	main.replays.folder = ""
	main.replays.last = ""


func _giving_up() -> void:
	await frames(60)
	m.act(KEYS, "ok")
	await frames(30)
	choose("ONCE MORE")
	check("the same fighter again, from the start", m.screen == "round" and main.solo.run.state.fighter == "halvard" and main.solo.run.state.color == 1 and main.solo.run.state.round == 0 and main.solo.run.state.beaten == 0, main.solo.run.state)
	await frames(50)
	m.act(KEYS, "ok")
	await to_play()
	await knock_out(1, 0)
	await key(KEY_ESCAPE)
	choose("END THE RUN")
	var e: Dictionary = main.solo.ending
	check("he can end it in the middle", m.screen == "held" and main.mode == "title" and not main.solo.is_on() and not main.paused, [m.screen, main.mode])
	check("what he has done counts", e.beaten == 1 and not e.fell and not e.record and e.before.beaten > 1, e)
	check("there is no replay to lead back to", not m.survival_screens.can_watch())
	await frames(60)
	m.act(KEYS, "ok")
	await frames(30)
	choose("ANOTHER FIGHTER")
	check("somebody else may try", m.screen == "select" and m.picking_for == "survival", m.screen)


func _scores() -> void:
	m.open("solo")
	check("the run is over", not "GO ON WITH SURVIVAL" in names(), names())
	choose("BEST SCORES")
	await frames(5)
	check("the results are in the table", m.screen == "scores" and main.solo.survival_best.size() == 1)
	await key(KEY_ESCAPE)


func _both_modes() -> void:
	main.solo.begin("flak", 0)
	main.solo.leave()
	main.solo.begin_survival("yuzu", 0)
	main.solo.run.state.beaten = 3
	main.solo.save()
	main.solo.leave()
	m.open("solo")
	check("a run of each can wait", names().slice(0, 2) == ["GO ON WITH THE ARCADE", "GO ON WITH SURVIVAL"], names())
	choose("GO ON WITH THE ARCADE")
	check("the Arcade is the Arcade", m.screen == "run" and not main.solo.is_survival() and main.solo.run.state.fighter == "flak", m.screen)
	await frames(20)
	m.act(KEYS, "back")
	main.solo.begin_survival("bruno", 0)
	check("a new run ends the one that waited, and it still counts", main.solo.survival_best.yuzu.beaten == 3 and main.solo.survival_kept.fighter == "bruno" and main.solo.kept.fighter == "flak", main.solo.survival_best)
	main.solo.leave()


func _files() -> void:
	main.solo.path = FILE
	main.solo.begin_survival("trotter", 2)
	main.solo.run.state.merge({"beaten": 7, "percent": 33.5}, true)
	main.solo.save()
	var state: Dictionary = main.solo.run.state.duplicate(true)
	var best: Dictionary = main.solo.survival_best.duplicate(true)
	var again = main.Solo.new(main)
	again.path = FILE
	again.recall()
	check("runs and results are still there the next time", again.survival_kept == state and again.survival_best == best and again.kept == main.solo.kept, [again.survival_kept, again.survival_best])
	for bad in ["{\"survival\": 5}", "{\"survival\": {\"run\": 3, \"best\": []}}", "{\"survival\": {\"run\": {\"fighter\": \"flak\"}, \"best\": {\"flak\": 3, \"yuzu\": {\"beaten\": \"x\"}, \"nobody\": {\"beaten\": 3, \"rounds\": 1, \"frames\": 1}}}}", "{\"run\": {}, \"best\": {}, \"difficulty\": \"hard\"}"]:
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		var empty = main.Solo.new(main)
		empty.path = FILE
		empty.recall()
		check("a broken file is as good as none: %s" % bad.left(30), empty.survival_kept == {} and empty.survival_best == {}, [empty.survival_kept, empty.survival_best])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	main.solo.path = ""
	main.solo.leave()
