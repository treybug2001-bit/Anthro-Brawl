extends SceneTree
## Starts the real game and plays through the Arcade by pressing keys: the solo menu, choosing a fighter and a difficulty,
## the map of the run, fights won and lost, points, continues, leaving and going on, the end, and the best scores.

const Colors := preload("res://view/colors.gd")
const Style := preload("res://view/style.gd")
const KEYS := -1
const FILE := "user://test_solo.json"
const TAPES := "user://test_solo_replays"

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


func key(code: int, hold := 2) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(hold if down else 2)


func names() -> Array:
	return m.rows().map(func(r): return r.text)


func choose(text: String) -> void:
	var at: int = names().find(text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, names())
	m._row[m.screen] = maxi(at, 0)
	m.act(KEYS, "ok")


func knock_out(i: int) -> void:
	var f = main.world.fighters[i]
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = main.world.blast.right + 30.0
	f.y = 20.0
	await frames(3)


## Nobody interferes, and the fight has begun.
func to_play() -> void:
	for i in main.cpus.size():
		main.cpus[i] = null
	while main.world.versus.phase == "count":
		await physics_frame


## Lets them have their say, with one press for each sentence. Returns what was on: [[picture, sentence, how many of them, stage]]
func hear_out() -> Array:
	var s = m.run_screens.scenes
	var said := []
	for i in 2000:
		if m.screen != "scene":
			break
		await frames(1)
		if m.screen == "scene" and s.line >= 0 and not s._closing and s._since >= s.TOO_SOON:
			said.append([s.shot, s.line, s.cast.size(), main.data.stage.id])
			m.act(KEYS, "ok")
	return said


## Knocks the others, or himself and his partner, out until it is over, and waits for what comes then.
func finish(won: bool) -> void:
	await to_play()
	var v = main.world.versus
	for i in v.team.size():
		if (v.team[i] == v.team[0]) != won:
			v.stocks[i] = 1
			# A boss stays until there is nothing left of him.
			main.world.fighters[i].percent = maxf(main.world.fighters[i].percent, main.world.fighters[i].health)
			await knock_out(i)
	check("the fight is over", v.phase == "over" and v.has_won(0) == won, [v.phase, v.places])
	for i in 400:
		if m.is_open():
			return
		await physics_frame


func _run() -> void:
	m = main.menus
	check("a script does not touch his runs", main.solo.path == "", main.solo.path)
	await frames(20)
	await _choosing()
	await _first_fight()
	await _partner()
	await _losing()
	await _leaving()
	await _walking_out()
	await _the_end()
	await _giving_up()
	await _scores()
	await _replay()
	await _files()
	await _others()
	main.queue_free()
	await frames(20)
	OS.delay_msec(300)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _choosing() -> void:
	check("the title offers it", "SOLO" in names(), names())
	choose("SOLO")
	check("nothing to go on with yet", m.screen == "solo" and names() == ["ARCADE", "SURVIVAL", "BREAK THE TARGETS", "BEST SCORES", "BACK"], names())
	await key(KEY_ESCAPE)
	check("back leads to the title", m.screen == "title", m.screen)
	choose("SOLO")
	choose("ARCADE")
	check("he chooses for himself only", m.screen == "select" and m.picks.size() == 1 and m.picking_for == "solo", [m.screen, m.picks.size()])
	m.picks[0].id = "flak"
	main.solo.difficulty = "normal"
	await key(KEY_UP)
	check("up is easier", main.solo.difficulty == "easy", main.solo.difficulty)
	await key(KEY_UP)
	check("and there is nothing easier than easy", main.solo.difficulty == "easy", main.solo.difficulty)
	for i in 3:
		await key(KEY_DOWN)
	check("down is harder, up to brutal", main.solo.difficulty == "brutal", main.solo.difficulty)
	m.act(KEYS, "up")
	m.act(KEYS, "up")
	await key(KEY_RIGHT)
	await key(KEY_LEFT)
	check("left and right change the fighter", m.picks[0].id == "flak" and main.solo.difficulty == "normal", [m.picks[0].id, main.solo.difficulty])
	await key(KEY_ESCAPE)
	check("back leads to the solo menu", m.screen == "solo", m.screen)
	choose("ARCADE")
	m.act(7, "color")
	check("any controller will do", m.picks.size() == 1 and m.picks[0].color == 1, m.picks)
	m.act(KEYS, "color_back")
	# Teams in the rules are for versus. They change nothing here.
	main.rules.teams = true
	await frames(3)
	check("teams in the rules do not matter", not m._in_teams() and m.picks[0].team == 0, m.picks)
	await key(KEY_ENTER)
	check("the first press picks him", m.picks[0].ready and m.screen == "select")
	await key(KEY_DOWN)
	check("and then the difficulty is fixed", main.solo.difficulty == "normal", main.solo.difficulty)
	await key(KEY_ENTER)
	check("the second one shows the map", m.screen == "run" and main.solo.is_on() and main.solo.run.state.fight == 0, m.screen)
	check("with the stage of the first fight behind it", main.sightseeing and main.data.stage.id == main.solo.run.fight().stage, main.data.stage.id)
	main.rules.teams = false


func _first_fight() -> void:
	await frames(20)
	await key(KEY_ENTER)
	var f: Dictionary = main.solo.run.fight()
	check("the fight begins", not m.is_open() and main.mode == "versus" and main.world.fighters.map(func(q): return q.character.id) == ["flak"] + f.foes and main.data.stage.id == f.stage, main.mode)
	check("by its own rules", main.world.versus.stocks == [2, 2] and main.world.versus.clock <= 5 * 3600 and main.wins_needed() == 1, [main.world.versus.stocks, main.world.versus.clock])
	check("against a computer of the right level", main.cpus[0] == null and main.cpus[1] != null and main.player_names == ["P1", "CPU 3"], main.player_names)
	check("everything plugged in works for him", main.devices.seats[0].has(KEYS) and main.devices.seats[1].is_empty(), main.devices.seats)
	await to_play()
	await key(KEY_ESCAPE)
	check("the pause belongs to the run", m.screen == "pause" and names() == ["RESUME", "OPTIONS", "CONTROLS", "LEAVE THE RUN"], names())
	choose("OPTIONS")
	await key(KEY_ESCAPE)
	check("options lead back to it", m.screen == "pause", m.screen)
	choose("RESUME")
	check("resume goes on", not m.is_open() and not main.paused)
	main.world.versus.tally[0].dealt = 100.0
	await finish(true)
	check("then come the points", m.screen == "tally", m.screen)
	var o: Dictionary = main.solo.outcome
	check("which count for the run", o.won and o.sum > 0 and main.solo.run.state.score == o.sum and main.solo.run.state.fight == 1, [o, main.solo.run.state])
	check("they come up one by one", m.run_screens._shown < o.lines.size(), m.run_screens._shown)
	await key(KEY_ENTER)
	check("a press shows all of them", m.screen == "tally" and m.run_screens._shown == o.lines.size() + 1, [m.screen, m.run_screens._shown])
	await key(KEY_ENTER)
	check("the next one leads back to the map", m.screen == "run" and main.solo.run.state.fight == 1 and main.data.stage.id == main.solo.run.fight().stage, m.screen)


func _partner() -> void:
	main.solo.run.state.fight = 2
	m.run_screens.to_map()
	await frames(20)
	m.act(KEYS, "ok")
	var run = main.solo.run
	check("two against two", main.world.versus.team == [0, 0, 1, 1] and main.player_names == ["P1", "PARTNER", "CPU 4", "CPU 4"], [main.world.versus.team, main.player_names])
	check("with the one he has beaten first", main.world.fighters[1].character.id == run.state.line[0].foes[0], main.world.fighters[1].character.id)
	await to_play()
	main.cpus[1] = main.Cpu.new(1, 1, 1)
	main.cpus[2] = main.Cpu.new(2, 1, 1)
	main.cpus[3] = main.Cpu.new(3, 1, 1)
	main.world.versus.stocks[0] = 1
	await knock_out(0)
	await frames(5)
	check("when he is out his partner fights on", main.world.versus.phase == "play" and main.only_computers_left(), main.world.versus.phase)
	await key(KEY_ESCAPE)
	check("he need not watch", names().slice(0, 2) == ["RESUME", "END IT HERE"] and m._row.pause == 1, names())
	choose("RESUME")
	main.world.versus.stocks = [0, 2, 1, 1]
	await finish(true)
	check("if the partner wins, he has won", m.screen == "tally" and main.solo.outcome.won, m.screen)
	check("but there are no points for stocks he has not", not main.solo.outcome.lines.any(func(l): return l[0] == "Stocks left"), main.solo.outcome.lines)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	check("on to the rival", m.screen == "run" and main.solo.run.fight().kind == "rival" and main.solo.run.fight().foes == ["talon"], main.solo.run.fight())


func _losing() -> void:
	var run = main.solo.run
	run.state.score = 9000
	await frames(20)
	m.act(KEYS, "ok")
	await _rivals_talk()
	await finish(false)
	check("a lost fight asks whether to go on", m.screen == "run" and run.state.lost and names() == ["CONTINUE", "END THE RUN"], [m.screen, names()])
	m.act(KEYS, "ok")
	check("whoever mashed through the end does not pay by accident", m.screen == "run" and run.state.score == 9000, [m.screen, run.state.score])
	await frames(50)
	check("it says what it costs", "9,000" in m.rows()[0].hint and "4,500" in m.rows()[0].hint, m.rows()[0].hint)
	choose("CONTINUE")
	check("the same fight again, for half of the points", not m.is_open() and run.state.score == 4500 and run.state.continues == 1 and run.state.fight == 3 and main.world.fighters[1].character.id == "talon", run.state)


## Before the rival: four sentences, which come by themselves, and the game waits for them.
func _rivals_talk() -> void:
	var s = m.run_screens.scenes
	check("first the two have something to say", m.screen == "scene" and m.is_open() and s.cast.map(func(c): return c.id) == ["flak", "talon"] and s.lines().size() == 4, [m.screen, s.cast])
	check("seen from close by", main.portraits._live[0].view.size == main.portraits.SCENE_SIZE and main.portraits._live[1].id == "talon", main.portraits._live[0].view.size)
	check("whoever pressed twice misses nothing", s.line == -1 and m.run_screens.act("ok") and s.line == -1, s.line)
	await frames(60)
	check("the rival begins", s.line == 0 and s.lines()[0].who == "talon" and main.sounds.voices.mouth_of("talon") >= 0.0 and s._word[1] > 0.9 and s._word[0] < 0.1, [s.line, s._word])
	check("it lasts as long as he speaks", s._spoken > 1.0 and s._until > s._spoken, [s._spoken, s._until])
	check("the music steps back", main.music.soft > 0.5, main.music.soft)
	for i in 600:
		if s.line == 1:
			break
		await frames(1)
	check("then comes the answer, without a key", s.line == 1 and s.lines()[1].who == "flak", s.line)
	await frames(20)
	check("he who speaks stands in the light", s._word[0] > 0.9 and s._word[1] < 0.1, s._word)
	check("and the other one has closed his mouth", s.lines()[0].face in s.LOUD and main.portraits._live[1].mood == "focus", main.portraits._live[1].mood)
	m.act(KEYS, "ok")
	check("a key leads to the next one at once", s.line == 2, s.line)
	m.act(KEYS, "back")
	check("and another skips the rest", s._closing and m.screen == "scene", m.screen)
	await frames(40)
	check("into the fight", not m.is_open() and main.mode == "versus" and main.world.fighters[1].character.id == "talon", [m.screen, main.mode])


func _leaving() -> void:
	await finish(true)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	check("on the map again", m.screen == "run" and main.solo.run.state.fight == 4, m.screen)
	var was: Dictionary = main.solo.run.state.duplicate(true)
	await key(KEY_ESCAPE)
	check("he can leave there", m.screen == "solo" and not main.solo.is_on() and main.mode == "title", [m.screen, main.mode])
	check("and the run waits", names()[0] == "GO ON WITH THE ARCADE" and "fight 5 of 7" in m.rows()[0].hint, m.rows()[0])
	choose("GO ON WITH THE ARCADE")
	check("just as he left it", m.screen == "run" and main.solo.run.state == was, main.solo.run.state)


func _walking_out() -> void:
	await frames(20)
	m.act(KEYS, "ok")
	check("three at once", main.world.fighters.size() == 4 and main.world.versus.team == [0, 1, 1, 1] and main.world.fighters[1].percent == 40.0, main.world.versus.team)
	await to_play()
	await key(KEY_ESCAPE)
	choose("LEAVE THE RUN")
	check("leaving in the middle of a fight", m.screen == "solo" and main.mode == "title" and not main.solo.is_on(), m.screen)
	choose("GO ON WITH THE ARCADE")
	check("counts as losing it", m.screen == "run" and main.solo.run.state.lost and names()[0] == "CONTINUE", names())
	await frames(50)
	choose("CONTINUE")
	check("and it can still be done", main.solo.run.state.continues == 2 and not m.is_open(), main.solo.run.state)
	await finish(true)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")


func _the_end() -> void:
	var run = main.solo.run
	check("nearly at the end he meets himself", run.fight().kind == "mirror" and run.fight().foes == ["flak"], run.fight())
	await frames(20)
	m.act(KEYS, "ok")
	check("in another colour", main.world.fighters[1].character.id == "flak" and main.colors[1] != main.colors[0], main.colors)
	await finish(true)
	await frames(5)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	await _the_boss(run)
	check("after the last one there is nothing more on the map", m.screen == "tally" and run.is_done() and names() == ["GO ON"], names())
	await frames(5)
	var score: int = run.state.score
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	check("then how it ends for him", m.screen == "scene" and not main.solo.is_on() and main.mode == "title", [m.screen, main.mode])
	var set_: Array = main.portraits._live
	check("with the hat on his head, and the lion without", set_[0].hat != null and set_[0].bare < 0 and set_[1].id == "magnus" and set_[1].bare >= 0 and set_[1].rest == "dizzy", [set_[0].hat, set_[1].bare, set_[1].rest])
	var said := await hear_out()
	check("first in the ring with the lion, then at home", said == [[0, 0, 2, "arena"], [0, 1, 2, "arena"], [1, 0, 1, "airstrip"], [1, 1, 1, "airstrip"], [1, 2, 1, "airstrip"]], said)
	check("but the end", m.screen == "finale" and main.solo.ending.all and main.solo.ending.score == score and main.solo.ending.bonus == 0, main.solo.ending)
	check("it is a new best score", main.solo.ending.record and main.solo.best_of("flak", "normal").score == score and main.solo.best_of("flak", "normal").all, main.solo.best)
	check("no run waits any more", not main.solo.has_kept() and not main.solo.is_on())
	await frames(150)
	check("everything is on show", m.run_screens._shown == m.run_screens._steps(), m.run_screens._shown)
	check("nobody wears the hat there", set_[0].hat == null and set_[0].view.size == main.portraits.BODY_SIZE, set_[0].view.size)
	choose("ONCE MORE")
	check("once more leads to the select", m.screen == "select" and m.picking_for == "solo" and m.picks[0].id == "flak", m.screen)


## The one who waits behind all of them: a bar instead of a card, and a fight that ends with his health.
func _the_boss(run) -> void:
	check("and last of all the boss", m.screen == "run" and run.fight().kind == "boss" and run.fight().foes == ["magnus"] and main.data.stage.id == "arena", [m.screen, run.fight()])
	check("he has a name and a face", main.fighter_name("magnus") == "Ringmaster Magnus" and main.portraits.still("magnus") != null)
	await frames(20)
	m.act(KEYS, "ok")
	var talk := await hear_out()
	check("he talks a good deal before it starts", talk.size() == 4 and not m.is_open(), talk)
	check("somebody else plays him than the others", main.cpus[1] != null and main.cpus[1].get_script() == main.BossBrain and main.cpus[1].level == 5, main.cpus)
	await to_play()
	var boss = main.world.fighters[1]
	await frames(30)
	check("he has a bar and no card", main.match_hud._bar.visible and not main.match_hud._cards[1].visible and main.match_hud._cards[0].visible and boss.health == 270.0, boss.health)
	var whip = main.fighter_views[1]._whip
	check("and a whip, which hangs from his hand to the floor", whip != null and whip._now[0].distance_to(whip.handle()) < 2.0 and whip._now[-1].y < 3.0 and whip._now[-1].distance_to(whip._now[0]) < 29.0, [whip._now[0], whip._now[-1], whip.handle()])
	boss.stagger = 59.0
	main.world.fighters[0].x = boss.x - 12.0
	main.world.fighters[0].facing = 1
	boss.lose_balance(5.0)
	await frames(4)
	check("the bar shows how he reels", boss.open_left > 0 and main.match_hud._boss[0] == 1)
	boss.percent = 140.0
	boss.open_left = 1
	for i in 240:
		if boss.enraged:
			break
		await frames(1)
	await frames(50)
	check("half of it gone: red, hot and angry", boss.enraged and main.match_hud._boss[1] < 0.5 and whip._hot > 0.5, [boss.state, main.match_hud._boss, whip._hot])
	boss.percent = boss.health
	await knock_out(1)
	check("without any left he can go", main.world.versus.phase == "over" and main.world.versus.has_won(0), main.world.versus.phase)
	await frames(40)
	check("and his bar stays empty", main.match_hud._boss[1] == 0.0, main.match_hud._boss)
	for i in 400:
		if m.is_open():
			return
		await frames(1)


func _giving_up() -> void:
	main.solo.difficulty = "hard"
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	await frames(20)
	m.act(KEYS, "ok")
	await finish(true)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	await frames(20)
	m.act(KEYS, "ok")
	await finish(false)
	await frames(50)
	var score: int = main.solo.run.state.score
	choose("END THE RUN")
	check("he can also give up", m.screen == "finale" and not main.solo.ending.all and main.solo.ending.won == 1 and main.solo.ending.score == score, main.solo.ending)
	check("what he has counts", main.solo.best_of("flak", "hard") == {"score": score, "won": 1, "continues": 0, "frames": main.solo.ending.frames, "all": false}, main.solo.best)
	await frames(150)
	choose("MAIN MENU")
	check("and back to the title", m.screen == "title" and main.mode == "title", m.screen)
	# A new run takes the place of the one that waits, which gets what it was worth.
	main.solo.difficulty = "easy"
	main.solo.begin("yuzu", 0)
	main.solo.run.state.merge({"score": 7777, "fight": 2}, true)
	main.solo.save()
	main.solo.leave()
	main.solo.begin("yuzu", 0)
	check("a run that is dropped for a new one still counts", main.solo.best_of("yuzu", "easy").get("score") == 7777 and main.solo.run.state.score == 0, main.solo.best)
	main.solo.leave()


func _scores() -> void:
	m.open("title")
	choose("SOLO")
	choose("BEST SCORES")
	check("there is a table of them", m.screen == "scores", m.screen)
	await frames(5)
	await key(KEY_ESCAPE)
	check("back from it", m.screen == "solo", m.screen)
	check("numbers are easy to read", Style.thousands(0) == "0" and Style.thousands(999) == "999" and Style.thousands(1000) == "1,000" and Style.thousands(1234567) == "1,234,567" and Style.thousands(-4500) == "-4,500")


## The replay of a fight that was not even, from the points and back to them.
func _replay() -> void:
	main.replays.folder = TAPES
	main.solo.difficulty = "easy"
	main.solo.begin("halvard", 0)
	main.solo.run.state.fight = 5
	m.run_screens.to_map()
	await frames(20)
	m.act(KEYS, "ok")
	await finish(true)
	var state: Dictionary = main.solo.run.state.duplicate(true)
	var stocks: Array = main.world.versus.stocks.duplicate()
	check("a fight of the run is kept as a replay", main.replays.last != "" and m._can_watch(), main.replays.last)
	m.act(KEYS, "ok")
	m.act(KEYS, "more")
	check("it can be watched from the points", main.mode == "replay" and m.screen == "watch", [main.mode, m.screen])
	check("with the rules of that fight", main.world.versus.stocks == [3, 2] and near(main.world.launch_rate_on(main.world.fighters[1]), 1.1), main.world.versus.stocks)
	await frames(30)
	m.act(KEYS, "back")
	check("and it leads back to them", m.screen == "tally" and main.mode == "versus" and main.world.versus.stocks == stocks and main.solo.run.state == state, [m.screen, main.mode, main.world.versus.stocks])
	await frames(5)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	check("where the run goes on", m.screen == "run" and main.solo.run.fight().kind == "boss", m.screen)
	await frames(20)
	m.act(KEYS, "ok")
	await hear_out()
	await finish(true)
	check("his own replay is kept as well, health and all", main.replays.last != "" and m._can_watch(), main.replays.last)
	m.act(KEYS, "ok")
	m.act(KEYS, "more")
	check("and can be watched", main.mode == "replay" and main.world.fighters[1].health == main.solo.how.difficulties[0].health, [main.mode, main.world.fighters[1].health])
	await frames(30)
	m.act(KEYS, "back")
	state = main.solo.run.state.duplicate(true)
	await frames(5)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	m.act(KEYS, "back")
	await frames(40)
	check("whoever skips his ending hears him cheer instead", m.run_screens.scenes.was_skipped and main.sounds.voices.mouth_of("halvard") >= 0.0)
	check("and then it is over", m.screen == "finale" and main.solo.ending.all, m.screen)
	check("without a continue there is a bonus", main.solo.ending.bonus == 5000 and main.solo.ending.score == state.score + 5000, main.solo.ending)
	for file in DirAccess.get_files_at(TAPES):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TAPES.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TAPES))
	main.replays.folder = ""
	main.replays.last = ""


func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001


func _files() -> void:
	main.solo.path = FILE
	main.solo.begin("trotter", 2)
	main.solo.run.state.merge({"score": 500, "fight": 1}, true)
	main.solo.save()
	var state: Dictionary = main.solo.run.state.duplicate(true)
	var best: Dictionary = main.solo.best.duplicate(true)
	var again = main.Solo.new(main)
	again.path = FILE
	again.recall()
	check("runs and scores are still there the next time", again.kept == state and again.best == best and again.difficulty == main.solo.difficulty, [again.kept, again.best])
	for bad in ["", "nonsense", "[]", "{\"run\": 5, \"best\": 7, \"difficulty\": 3}", "{\"run\": {\"fighter\": \"flak\"}, \"best\": {\"flak\": 3, \"yuzu\": {\"easy\": {\"score\": \"x\"}}}, \"difficulty\": \"silly\"}"]:
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		var empty = main.Solo.new(main)
		empty.path = FILE
		empty.recall()
		check("a broken file is as good as none: %s" % bad.left(20), empty.kept == {} and empty.best == {} and empty.difficulty == "normal", [empty.kept, empty.best])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	main.solo.path = ""
	main.solo.leave()


## Everything else goes on as before.
func _others() -> void:
	main.to_title()
	m.pick_fighters("versus")
	check("versus has all its fighters again", m.picks.size() == m.many and m.many == 2 and m.picking_for == "versus", m.picks.size())
	main.begin_versus(m.picks)
	m.close()
	check("and its own rules", main.world.versus.stocks == [int(main.rules.stocks), int(main.rules.stocks)] and not main.solo.is_on() and not main.world.versus.rules.has("each"), main.world.versus.stocks)
	await frames(3)
	m.open("pause")
	check("and its own pause", "START OVER" in names() and not "LEAVE THE RUN" in names(), names())
	m.pick_fighters("training")
	check("training has two", m.picks.size() == 2 and m.picks[1].source == -2, m.picks)
