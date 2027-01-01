extends SceneTree
## The lessons. Every step that can be shown is shown with every fighter, and has to work. Whole lessons are played
## through, what goes wrong gets its words, and the real game is taken through its menus by key presses.
##
## Run with "-- flak" and so on for one fighter, "-- words" or "-- game", or with nothing for all of it.

const GameData := preload("res://sim/game_data.gd")
const World := preload("res://sim/world.gd")
const Pad := preload("res://sim/pad.gd")
const Lesson := preload("res://sim/lesson.gd")
const Prompts := preload("res://view/prompts.gd")
const KEYS := -1
const WATCHED := ["reach", "enter", "fast_fall", "hop", "hit", "use", "percent", "ko", "back", "block", "throw", "survive", "tech", "combo", "win"]

var book: Dictionary
var w
var l
var main
var m
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	book = GameData.load_json("res://data/lessons.json")
	var parts := Array(OS.get_cmdline_user_args())
	if parts.is_empty():
		parts = ["flak", "halvard", "talon", "yuzu", "bruno", "trotter", "words", "game"]
	for part in parts:
		match part:
			"words":
				_words()
				_misses()
			"game":
				await _game()
			_:
				_shows(part)
				_whole(part)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


## A lesson with nobody watching, right at this step.
func start(id: String, who: String, at := 0) -> void:
	var d = GameData.new()
	d.load_all()
	d.use_stage(Lesson.stage_of(book, id))
	w = World.new(d)
	w.add_fighter(GameData.load_character(who))
	if book.lessons[id].get("dummy", true):
		w.add_fighter(GameData.load_character(book.partner))
	l = Lesson.new(w, book, id)
	for i in at:
		l.skip()


## One frame with these held by the player. True if anything moved.
func go(x := 0.0, y := 0.0, held := 0) -> bool:
	var pad = Pad.make(x, y, held)
	if l.is_waiting(pad):
		return false
	w.step(l.begin_frame(pad))
	l.end_frame()
	return true


func rest(n: int) -> void:
	for i in n:
		go()


## Out over the side.
func throw_out(i: int) -> void:
	var f = w.fighters[i]
	f._set_state("fall", 0)
	f.grounded = false
	f.surface = -1
	f.x = 500.0
	f.y = 0.0


## The player does himself what is shown for this step. Returns how often it counted.
func imitate() -> int:
	var before: int = l.count
	var at: int = l.at
	if l.phase == "ready":
		# Nothing may be held from before.
		go()
	elif not l.step().get("reset", false):
		rest(40)
	var side := 1.0 if w.fighters[0].x >= 0.0 or l.step().goal.type != "back" else -1.0
	for part in l._script():
		var way := Vector2.ZERO
		var buttons := 0
		for name in part.slice(1):
			way += Lesson.WAYS.get(name, Vector2.ZERO)
			buttons |= Lesson.BUTTONS.get(name, 0)
		if "gently" in part:
			way *= Vector2(0.55, 0.6)
		for i in int(part[0]):
			go(way.x * side, way.y, buttons)
	for i in 40:
		if l.count > before or l.at > at:
			break
		go()
	return l.count - before


# --- Showing ---

func _shows(who: String) -> void:
	for id in book.order:
		start(id, who)
		for n in l.steps().size():
			if n > 0:
				l.skip()
			if not l.can_show():
				continue
			var need: int = l.step().goal.spots.size() if l.step().goal.has("spots") else 1
			var best := 0
			l.show()
			for i in 700:
				if l.phase != "show":
					break
				go()
				if l.phase == "show":
					best = maxi(best, l.count)
			check("%s shows step %d of %s" % [who, n + 1, id], best >= need, best)
			check("...and hands it back to the player", l.phase in ["try", "ready"] and l.count == 0 and l.note == book.your_turn, [l.phase, l.count, l.note])
		check("%s breaks no rule in %s" % [who, id], w.fighters.all(func(f): return f.errors.is_empty()), w.fighters.map(func(f): return f.errors))


## Steps that ask for the same thing several times, done by the player, again and again.
func _whole(who: String) -> void:
	for spot in [["moving", 0], ["moving", 3], ["hops", 0], ["hops", 1], ["back", 0], ["back", 1], ["back", 2], ["guard", 1], ["guard", 2], ["alive", 0], ["alive", 1], ["combo", 0], ["combo", 1]]:
		start(spot[0], who)
		if spot[1] >= l.steps().size() or l.steps()[spot[1]].goal.get("different", false):
			# Left out for whoever lacks the move it needs.
			continue
		start(spot[0], who, spot[1])
		var need: int = l.times()
		for i in need + 1:
			if l.at > spot[1] or l.phase in ["well", "over"]:
				break
			imitate()
			for j in 100:
				if l.phase in ["try", "ready", "well", "over"]:
					break
				go()
		check("%s can do step %d of %s as often as asked" % [who, spot[1] + 1, spot[0]], l.phase in ["well", "over"] or l.at > spot[1], [l.phase, l.count, need, l.note])
		rest(int(book.well_frames) + 2)
		check("...and it goes on from there", l.phase == "over" if spot[1] + 1 == l.steps().size() else l.at == spot[1] + 1, [l.phase, l.at])


# --- What is written in the file ---

func _words() -> void:
	var prompts = Prompts.new()
	for id in book.order:
		var lesson: Dictionary = book.lessons[id]
		check("%s has a name and a line about it" % id, lesson.name != "" and lesson.about != "")
		check("%s takes place on a real stage" % id, FileAccess.file_exists("res://data/stages/%s.json" % Lesson.stage_of(book, id)))
		var lists: Array = lesson.steps.values() if lesson.steps is Dictionary else [lesson.steps]
		if lesson.steps is Dictionary:
			check("%s has steps for every fighter" % id, lesson.steps.keys() == GameData.load_json("res://data/settings.json").roster, lesson.steps.keys())
		for steps in lists:
			for s in steps:
				check("\"%s\" has a goal that somebody watches" % s.say.left(40), s.goal.type in WATCHED, s.goal.type)
				var texts: Array = [s.say, s.why, s.get("say_keys", "A"), s.get("why_keys", "A")] + s.get("misses", {}).values()
				check("...begins every line with a capital letter or a button", texts.all(func(t): return t[0] == "{" or t[0] == t[0].to_upper()), texts)
				check("...knows every button it names", texts.all(func(t): return prompts._cut(t).all(func(p): return not p[0] or p[1].trim_suffix("+") in ["side", "move", "rs", "up", "down", "left", "right", "half", "smash", "attack", "special", "jump", "shield", "grab"])), texts)
	check("every lesson in the order exists, and none is left out", book.order.size() == book.lessons.size() and book.order.all(func(id): return book.lessons.has(id)))


## What is said when something else happens.
func _misses() -> void:
	start("hops", "flak")
	rest(10)
	for i in 20:
		go(0, 0, Pad.JUMP_X)
	check("a full jump does not count as a short one", l.count == 0 and "full jump" in l.note and not l.note_is_good, [l.count, l.note])
	rest(60)
	for i in 3:
		go(0, 0, Pad.JUMP_X)
	rest(8)
	check("a tap does", l.count == 1 and l.note_is_good, [l.count, l.note])

	start("moving", "yuzu")
	for i in 200:
		go(0.4, 0)
		if l.note_age == 0:
			break
	check("whoever walks to the light is told so", l.count == 0 and "walk" in l.note, [l.count, l.note])

	start("attacks", "halvard", 1)
	l._set_up()
	rest(10)
	for i in 4:
		go(1, 0, Pad.ATTACK)
	rest(40)
	check("a smash attack is no tilt", l.count == 0 and "smash" in l.note, [l.count, l.note])
	rest(120)
	check("the dummy walks back to its mark", absf(w.fighters[1].x - 4.0) <= Lesson.ASTRAY, w.fighters[1].x)

	start("guard", "talon")
	for i in 90:
		go()
		if l.note != "":
			break
	check("being hit instead of blocking is no block", l.count == 0 and "hit you" in l.note, [l.count, l.note])

	start("guard", "flak", 1)
	rest(12)
	for i in 4:
		go(0, 0, Pad.ATTACK)
	rest(20)
	check("hitting the shield does not count as a grab", l.count == 0 and "shield stopped" in l.note, [l.count, l.note])

	start("alive", "flak")
	rest(20)
	go(-1, 1)
	go(-1, 1)
	check("holding it too soon has its own words", "Too soon" in l.note and l.phase == "again", [l.note, l.phase])
	rest(int(book.again_frames) + 2)
	check("...and then both are back on their marks", l.phase == "try" and absf(w.fighters[0].x - 25.0) < 0.1 and w.fighters[0].grounded, [l.phase, w.fighters[0].x])
	for i in 400:
		go()
		if l.note.begins_with("Out"):
			break
	check("doing nothing about the hit is the end", l.note.begins_with("Out") and l.count == 0, [l.note, l.count])

	start("alive", "flak")
	l.count = 1
	l.phase = "well"
	throw_out(0)
	rest(3)
	check("falling after a step is done takes nothing back", l.at == 1 and l.count == 0 and l.phase == "try" and w.fighters[0].x == 12.0, [l.at, l.count, l.phase, w.fighters[0].x])
	start("alive", "flak", 1)
	l.phase = "well"
	throw_out(0)
	go()
	check("...nor after the last one", l.phase == "over", l.phase)

	start("alive", "halvard", 1)
	for i in 200:
		go()
		if l.note != "":
			break
	check("lying on the ground is no tech", "Too late" in l.note, l.note)

	start("combo", "flak")
	rest(12)
	for i in 4:
		go(0, 0, Pad.GRAB)
	rest(20)
	for i in 6:
		go(0, 1)
	for i in 200:
		go()
		if l.note != "":
			break
	check("a throw with nothing after it is too late in the end", "Too late" in l.note and l.count == 0, [l.note, l.count])

	start("back", "yuzu")
	check("in the air it waits for the player", l.phase == "ready")
	var from: float = w.fighters[0].y
	for i in 60:
		go(-1, 0, Pad.JUMP_X)
	check("...also for whoever still holds something from before", l.phase == "ready" and w.fighters[0].y == from, [l.phase, w.fighters[0].y])
	go()
	go(-1, 0, 0)
	check("...and goes on with the next press", l.phase == "try" and w.fighters[0].y != from, [l.phase, w.fighters[0].y])
	for i in 400:
		go()
		if l.note != "":
			break
	check("whoever falls is put back", l.phase == "ready" and l.note == book.misses.fell and w.fighters[0].y == from, [l.phase, l.note, w.fighters[0].y])

	start("knockouts", "talon", 1)
	throw_out(1)
	go()
	check("a knockout counts, and the dummy is back at once", l.phase == "well" and absf(w.fighters[1].x - 30.0) < 0.1 and w.fighters[1].percent == 130.0, [l.phase, w.fighters[1].x, w.fighters[1].percent])
	check("a step that was left out is remembered", l.skipped)

	start("fight", "halvard")
	check("the last lesson is a real match", w.versus != null and w.versus.stocks == [1, 1] and w.training.is_empty())
	rest(130)
	throw_out(0)
	for i in 200:
		go()
		if l.note != "":
			break
	check("losing it has its words", l.note == "So close. Once more" and l.count == 0, l.note)
	var old = w.versus
	rest(int(book.again_frames) + 2)
	check("...and then a new match begins", w.versus != old and w.versus.phase == "count" and w.versus.stocks == [1, 1], w.versus.phase)
	rest(130)
	throw_out(1)
	for i in 200:
		go()
		if l.phase == "over":
			break
	check("winning it ends the lesson", l.phase == "over", l.phase)


# --- In the real game ---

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


func choose(text: String) -> void:
	var at: int = m.rows().find_custom(func(r): return r.text == text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, m.rows().map(func(r): return r.text))
	m._row[m.screen] = maxi(at, 0)
	m.act(KEYS, "ok")


func _game() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = "user://lesson_test_choices.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.choices_path))
	# As if nobody had ever played: also not under the old name.
	var older := OS.get_user_data_dir().get_base_dir().path_join(main.OLD_NAME).path_join(main.choices_path.get_file())
	check("no choices are left from an earlier test", not FileAccess.file_exists(older))
	root.add_child(main)
	m = main.menus
	await frames(20)
	check("the very first time, the title begins on the training", m.rows()[m._row.title].text == "TRAINING", m._row)
	m.act(KEYS, "ok")
	check("where the lessons come first", m.screen == "training" and m.rows()[m._row.training].text == "LESSONS", [m.screen, m._row])
	m.act(KEYS, "ok")
	check("they open on the first one", m.screen == "lessons" and m._row.lessons == 1, [m.screen, m._row])
	check("there are nine, a fighter and a way back", m.rows().size() == 11, m.rows().size())
	m._row.lessons = 0
	m.act(KEYS, "right")
	check("the fighter can be changed", m.lesson_fighter == "halvard", m.lesson_fighter)
	m.act(KEYS, "left")
	m._row.lessons = 1
	m.act(KEYS, "ok")
	await frames(8)
	check("the lesson begins", main.mode == "lesson" and main.lesson.id == "moving" and not m.is_open() and main.lesson_hud.visible)
	check("...with nothing of the training on screen", not main.hud.visible and not main.training.visible and not main.debug_draw.allowed and not main.match_hud.visible)
	check("...and alone, as there is nobody to hit", main.world.fighters.size() == 1)

	await key(KEY_H)
	check("H shows how it is done", main.lesson.phase == "show", main.lesson.phase)
	await frames(90)
	check("...at half speed, and with the keys in the picture", main._pace == 2 and not main.lesson_hud._presses.is_empty(), [main._pace, main.lesson_hud._presses])
	await key(KEY_U, 3)
	await frames(4)
	check("any press ends that", main.lesson.phase == "try" and main.lesson.count == 0, main.lesson.phase)

	# The press that ended it was also a jab.
	await frames(40)
	await key(KEY_D, 34)
	check("running to the first light counts", main.lesson.count == 1, [main.lesson.count, main.world.fighters[0].x])
	await key(KEY_P)
	check("P opens the menu, and everything stops", m.screen == "pause" and main.paused)
	choose("SHOW ME HOW")
	await frames(3)
	check("which can show it too", main.lesson.phase == "show" and not main.paused, main.lesson.phase)
	main.lesson._end_show()
	check("what was counted before still counts", main.lesson.count == 1, main.lesson.count)
	for i in 3:
		main._open_pause()
		choose("SKIP THIS STEP")
		await frames(3)
	check("steps can be left out", main.lesson.at == 3 and main.lesson.skipped, main.lesson.at)
	main._open_pause()
	choose("SKIP THIS STEP")
	await frames(6)
	check("after the last one the lesson is over", m.screen == "learned", m.screen)
	check("...but not done, with steps left out", m.learned.is_empty(), m.learned)
	m._screen_age = 1.0
	choose("ONCE MORE")
	await frames(3)
	check("it can be done again", main.lesson.id == "moving" and main.lesson.at == 0 and not main.lesson.skipped)
	main.lesson.at = 3
	main.lesson._next()
	await frames(3)
	check("done to the end, it is ticked off", m.learned == ["moving"] and m.screen == "learned", m.learned)
	m._screen_age = 1.0
	choose("NEXT LESSON")
	await frames(3)
	check("the next one follows", main.lesson.id == "attacks" and main.world.fighters.size() == 2, main.lesson.id)

	m._teach("alive")
	await frames(3)
	main.data.settings.ko_slow_motion = false
	var slow := 1
	for i in 110:
		await frames(1)
		slow = maxi(slow, main._pace)
	check("the hit to survive comes in slow motion, whatever the options say", slow == main.KO_FREEZE_PACE, slow)
	main.data.settings.ko_slow_motion = true

	m.lesson_fighter = "talon"
	m._teach("combo")
	await frames(3)
	check("the combo belongs to the chosen fighter", main.world.fighters[0].character.id == "talon" and main.lesson.steps()[1].goal.moves == ["utilt", "utilt"])
	main.lesson.at = 1
	main.lesson._next()
	await frames(3)
	check("...and is learned for him alone", "combo:talon" in m.learned and m.is_learned("combo"), m.learned)
	m.lesson_fighter = "yuzu"
	check("...not for another", not m.is_learned("combo"))
	m._teach("fight")
	await frames(20)
	check("the first fight looks like a match", main.match_hud.visible and main.cpus[1] == null and main.world.versus.phase == "count")
	check("...without the lamps of a set", main.mode == "lesson")
	var had: Array = m.learned
	m.learned = main.book.order.map(func(id): return m._lesson_key(id))
	main.lesson.phase = "over"
	await frames(3)
	m._screen_age = 1.0
	check("with all of them done there is nothing left to teach", m._next_lesson() == "" and m.screen == "learned", [m._next_lesson(), m.screen])
	choose("A REAL MATCH")
	await frames(3)
	check("...and it leads to the fighters", m.screen == "select" and m.picking_for == "versus" and main.lesson == null, [m.screen, m.picking_for])
	m.learned = had
	m._teach("fight")
	await frames(3)
	main._open_pause()
	choose("BACK TO THE START")
	await frames(3)
	check("a lesson can begin again from the menu", main.mode == "lesson" and main.lesson.id == "fight" and not main.paused)
	m._to_lessons()
	await frames(3)
	check("and back to the list", m.screen == "lessons" and main.mode == "title" and main.lesson == null, [m.screen, main.mode])
	m.act(KEYS, "back")
	check("...and the training menu", m.screen == "training")
	m.act(KEYS, "back")
	check("...and the title", m.screen == "title")

	main.keep_choices()
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(main.choices_path))
	check("what was learned is kept for the next time", kept.lessons.learned == ["moving", "combo:talon"] and kept.lessons.fighter == "yuzu", kept.lessons)
	m.learned = []
	m.lesson_fighter = "flak"
	main.is_first_time = false
	main._recall_choices()
	check("...and comes back", m.learned == ["moving", "combo:talon"] and m.lesson_fighter == "yuzu" and not main.is_first_time, [m.learned, m.lesson_fighter])
	main.begin_training("flak", "talon")
	await frames(5)
	check("training is as it was", main.training.visible and main.hud.visible and not main.lesson_hud.visible and main.lesson == null)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.choices_path))
	main.choices_path = ""
	main.queue_free()
	await frames(20)
	# The sound thread needs a moment of real time to let go of the last song.
	OS.delay_msec(200)
	await frames(2)
