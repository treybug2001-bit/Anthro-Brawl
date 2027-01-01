extends SceneTree
## Starts the real game and uses nothing but the mouse: every list, the fighter select, the stages and courses, the
## controls, replays, a code, and the labels at the bottom. Then it looks at every menu for places that cannot be clicked.

const KEYS := -1
const CPU := -2

var main
var m
var p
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
		await process_frame


func move(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.global_position = to
	root.push_input(e, true)
	await frames(1)


func click(to: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await move(to)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = to
		e.global_position = to
		e.button_index = button
		e.pressed = down
		root.push_input(e, true)
	await frames(2)


## Long enough for a menu to have come in.
func settle() -> void:
	m._screen_age = maxf(m._screen_age, 2.0)
	await frames(12)


func names() -> Array:
	return m.rows().map(func(r): return r.text)


func row(text: String) -> Rect2:
	var at := names().find(text)
	check("there is a row %s in %s" % [text, m.screen], m._row_rects.has(at), names())
	return m._row_rects.get(at, Rect2())


func click_row(text: String) -> void:
	await settle()
	# At its left end, away from any value.
	var r := row(text)
	await click(r.position + Vector2(50, r.size.y * 0.5))


## The labels written with an icon in front.
func labels() -> Array:
	return p.spots.filter(func(s): return s.is_label)


## A label that does this, found by trying what it would do.
func click_label(n: int) -> void:
	await settle()
	var all := labels()
	check("there is a label %d in %s" % [n, m.screen], n < all.size(), all.size())
	if n < all.size():
		await click(all[n].rect.get_center())


func _run() -> void:
	m = main.menus
	p = m.pointer
	await frames(5)
	await _lists()
	await _select()
	await _others()
	await _controls()
	await _replays()
	await _watching()
	await _manners()
	await _everywhere()
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _lists() -> void:
	m.open("opening")
	await click(Vector2(600, 400))
	check("a click is as good as any button", m.screen == "title", m.screen)
	await settle()
	m.stand_on("VERSUS")
	main.sounds.played.clear()
	await move(row("ONLINE").get_center())
	check("moving onto a row chooses it", names()[m._row.title] == "ONLINE" and main.sounds.played == ["menu_move"], [m._row, main.sounds.played])
	await move(row("ONLINE").get_center() + Vector2(4, 2))
	check("but only once", main.sounds.played.size() == 1, main.sounds.played)
	await move(Vector2(1100, 300))
	check("beside the rows nothing changes", names()[m._row.title] == "ONLINE")
	await click(Vector2(1100, 300))
	check("nor does a click there do anything", m.screen == "title", m.screen)
	await click_row("OPTIONS")
	check("a click on a row opens it", m.screen == "options", m.screen)
	await settle()
	var s: Dictionary = main.data.settings
	m.stand_on("RUMBLE")
	s.rumble = 5
	await settle()
	var r := row("RUMBLE")
	await click(Vector2(r.end.x - 18, r.get_center().y))
	check("the right end of a value makes it more", s.rumble == 6, s.rumble)
	var wide: float = load("res://view/style.gd").width("<  6  >", 23)
	await click(Vector2(r.end.x - 14 - wide + 2, r.get_center().y))
	await click(Vector2(r.end.x - 14 - wide + 2, r.get_center().y))
	check("and the left end less", s.rumble == 4, s.rumble)
	await click(Vector2(600, 300), MOUSE_BUTTON_WHEEL_DOWN)
	check("the wheel goes down the list", names()[m._row.options] != "RUMBLE", m._row)
	await click(Vector2(1200, 400), MOUSE_BUTTON_RIGHT)
	check("the right button goes back", m.screen == "title", m.screen)
	await click(Vector2(1200, 400), MOUSE_BUTTON_RIGHT)
	check("but not out of the title", m.screen == "title", m.screen)
	for way in [["SOLO", "solo"], ["ONLINE", "online"], ["TRAINING", "training"], ["REPLAYS", "replays"]]:
		await click_row(way[0])
		check("%s opens with a click" % way[0].capitalize(), m.screen == way[1], m.screen)
		await click(Vector2(1200, 300), MOUSE_BUTTON_RIGHT)
	m.open("solo")
	m._screen_age = 0.0
	var e := InputEventMouseButton.new()
	e.position = Vector2(200, 300)
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	root.push_input(e, true)
	check("the second click of a double click does not go through to the next menu", m.screen == "solo", m.screen)


func card(id: String) -> Vector2:
	var at: int = main.data.settings.roster.find(id)
	return Vector2(m.size.x * 0.5 + (at - (main.data.settings.roster.size() - 1) * 0.5) * 132.0, m.size.y - 104.0)


func _select() -> void:
	m.open("title")
	await click_row("VERSUS")
	check("the fighter select", m.screen == "select", m.screen)
	await settle()
	await move(card("trotter"))
	check("moving onto a face shows him", m.picks[0].id == "trotter" and not m.picks[0].ready, m.picks[0])
	await move(card("yuzu"))
	var discs: Array = p.spots.filter(func(s): return s.rect.size == Vector2(26, 26))
	check("all colors of both can be clicked", discs.size() == 10, discs.size())
	await click(discs[2].rect.get_center())
	check("a click on a disc changes his color", m.picks[0].id == "yuzu" and m.picks[0].color == 2, m.picks[0])
	await click(discs[7].rect.get_center())
	check("but not that of somebody whose turn it is not", m.picks[1].color == 0, m.picks[1])
	await click(card("yuzu"))
	check("a click on a face picks him", m.picks[0].ready and m.picks[0].id == "yuzu" and m.picks[0].source == KEYS, m.picks[0])
	await move(card("bruno"))
	check("then it is the turn of the computer", m.picks[1].id == "bruno" and m.picks[0].id == "yuzu", m.picks)
	var level: int = m.picks[1].level
	await click(Vector2(640, 300), MOUSE_BUTTON_WHEEL_UP)
	check("the wheel changes its level", m.picks[1].level == level + 1, m.picks[1].level)
	await click(card("bruno"))
	check("another click, and both are ready", m._can_begin() and m.screen == "select", m.picks)
	await click(card("talon"))
	check("one more changes the last one after all", m.picks[1].id == "talon" and m._can_begin(), m.picks[1])
	var panel: Rect2 = p.spots.filter(func(s): return s.rect.size.y > 300.0)[0].rect
	await click(panel.position + Vector2(60, 90))
	check("a click on his own panel opens his choice again", not m.picks[0].ready and m.picks[1].ready, m.picks)
	await click(card("flak"))
	check("and he can take somebody else", m.picks[0].id == "flak" and m._can_begin(), m.picks[0])
	# The sign in the middle.
	await click(Vector2(m.size.x * 0.5, m.size.y * 0.5 - 20.0))
	check("a click on the sign goes on to the stage", m.screen == "stage", m.screen)
	await settle()
	m._stage_at = 0
	await settle()
	var cards: Array = p.spots.filter(func(s): return not s.is_label)
	check("every stage has a card, and so has chance", cards.size() == main.data.settings.stages.size() + 1, cards.size())
	await click(cards[2].rect.get_center())
	check("a click chooses a stage", m._stage_at == 2 and m.screen == "stage" and main.data.stage.id == main.data.settings.stages[2], [m._stage_at, main.data.stage.id])
	await click(Vector2(640, 200), MOUSE_BUTTON_WHEEL_DOWN)
	check("the wheel takes the next one", m._stage_at == 3, m._stage_at)
	await settle()
	await click(p.spots.filter(func(s): return not s.is_label)[3].rect.get_center())
	check("and a click on the chosen one begins the match", not m.is_open() and main.mode == "versus" and main.data.stage.id == main.data.settings.stages[3], [m.screen, main.mode])
	main._open_pause()
	await click_row("MAIN MENU")
	check("the pause menu takes clicks too", m.screen == "title", m.screen)
	# A controller plays on the left, and the mouse belongs to the same person.
	m.pick_fighters("versus")
	m.picks[0].source = 0
	m._touched = true
	m.gamepads = func(): return [0]
	check("for somebody with a controller the mouse works as well", m.mouse_source() == 0)
	await settle()
	await click(card("halvard"))
	check("without making him a second player", m.picks[0].source == 0 and m.picks[0].ready and m.picks[0].id == "halvard" and m.picks[1].source == CPU, m.picks)
	m.picks[0].source = KEYS
	m.gamepads = Input.get_connected_joypads
	m.open("title")
	m.pick_fighters("versus")
	await settle()
	var count: int = m.picks.size()
	# In the order they are written: the rules, add and remove, and those at the bottom.
	var all := labels()
	check("add and remove are labels to click", all.size() >= 6, all.size())
	await click(all[1].rect.get_center())
	check("a click on Add brings one more", m.picks.size() == count + 1, m.picks.size())
	await settle()
	await click(labels()[2].rect.get_center())
	check("and one on Remove takes him away", m.picks.size() == count, m.picks.size())
	await settle()
	await click(labels()[0].rect.get_center())
	check("the rules open with a click", m.screen == "rules", m.screen)
	await click_row("DONE")
	check("and lead back", m.screen == "select", m.screen)
	m.open("title")


func _others() -> void:
	m.pick_fighters("solo")
	await settle()
	m.picks[0].ready = false
	var levels: Array = p.spots.filter(func(s): return s.rect.size == Vector2(300, 44))
	check("every difficulty can be clicked", levels.size() == main.solo.how.difficulties.size(), levels.size())
	await click(levels[0].rect.get_center())
	check("and is chosen then", main.solo.difficulty == main.solo.how.difficulties[0].id, main.solo.difficulty)
	m.pick_fighters("targets")
	await settle()
	await click(card("halvard"))
	await settle()
	await click(Vector2(m.size.x * 0.5, m.size.y * 0.5 - 20.0))
	check("on to the courses", m.screen == "course", m.screen)
	await settle()
	var cards: Array = p.spots.filter(func(s): return not s.is_label)
	check("there is a card for each", cards.size() == main.solo.courses().size(), cards.size())
	var other: int = (main.solo.courses().find(main.solo.course) + 1) % cards.size()
	await click(cards[other].rect.get_center())
	check("a click chooses a course", main.solo.course == main.solo.courses()[other] and m.screen == "course", main.solo.course)
	await settle()
	await click(p.spots.filter(func(s): return not s.is_label)[other].rect.get_center())
	check("and a click on the chosen one begins", not m.is_open() and main.solo.is_targets(), m.screen)
	main.to_title()
	m.go_to("online")
	m.go_to("join")
	await settle()
	var boxes: Array = p.spots.filter(func(s): return not s.is_label)
	check("the places of a code can be clicked", boxes.size() == 5, boxes.size())
	await click(boxes[3].rect.get_center())
	check("to write there", m._entry.at == 3, m._entry.at)
	await click(Vector2(1000, 600), MOUSE_BUTTON_RIGHT)
	check("and the right button leads back", m.screen == "online", m.screen)
	m.open("title")
	m.go_to("solo")
	m.go_to("scores")
	await settle()
	var page: int = m.run_screens._page
	await click_label(0)
	check("the best scores have a label for the next page", m.run_screens._page != page, m.run_screens._page)
	m.open("title")


func _controls() -> void:
	m.go_to("options")
	await click_row("CONTROLS")
	check("the pages of the controls", m.screen == "controls", m.screen)
	await settle()
	var tabs: Array = p.spots.filter(func(s): return not s.is_label)
	check("every page has its tab", tabs.size() == main.help.PAGES.size(), tabs.size())
	await click(tabs[3].rect.get_center())
	check("and opens with a click", main.help.page == 3, main.help.page)
	await click(Vector2(640, 400), MOUSE_BUTTON_WHEEL_DOWN)
	check("the wheel turns to the next one", main.help.page == 4, main.help.page)
	main.help.page = 0
	m.change_controls(KEYS)
	await settle()
	tabs = p.spots.filter(func(s): return s.rect.size.y == 32.0)
	await click(tabs[1].rect.get_center())
	check("the pages to change them open the same way", m._bind.set == "controller_1", m._bind.set)
	await settle()
	await click(tabs[0].rect.get_center())
	await settle()
	var cells: Array = p.spots.filter(func(s): return s.rect.size.x == 120.0)
	check("every key can be clicked", cells.size() == m._bind_actions().size() * m._bind_slots(), cells.size())
	await click(cells[5].rect.get_center())
	check("and then asks for a new one", m.is_listening() and m._bind.row == 2 + 5 / m._bind_slots() - 1 and m._bind.slot == 5 % m._bind_slots(), m._bind)
	await click(Vector2(300, 300))
	check("a click is no key", m.is_listening())
	await click(Vector2(300, 300), MOUSE_BUTTON_RIGHT)
	check("the right button leaves everything as it was", not m.is_listening() and m.screen == "bind" and main.controls.is_usual("keyboard"), m._bind)
	await settle()
	var rows: Array = p.spots.filter(func(s): return s.rect.size.x == 760.0)
	await click(rows[-1].rect.position + Vector2(80, 8))
	check("the last row leads back", m.screen == "controls", m.screen)
	m.open("title")


func _tape(n: int) -> Dictionary:
	return {"path": "", "file": "%d" % n, "trouble": "Only a test", "head": {"fighters": ["flak", "bruno"], "names": ["YOU", "CPU 5"], "colors": [0, 0], "teams": [0, 1], "rules": {}, "stage": "airstrip", "played": 3600, "when": 1798761600, "me": -1, "kept": false, "kos": [], "winner": 0, "by": "stocks", "places": [1, 2], "stocks": [1, 0], "version": "test"}}


func _replays() -> void:
	m.go_to("replays")
	m._tapes = range(20).map(_tape)
	m._row.replays = 0
	await settle()
	await click(Vector2(m.size.x * 0.5, 104.0 + 3 * m.TAPE_HIGH + 20.0))
	check("a click chooses a replay", m._row.replays == 3 and m._tape_note == "", [m._row, m._tape_note])
	await move(Vector2(m.size.x * 0.5, 104.0 + 5 * m.TAPE_HIGH + 20.0))
	check("moving over the others does not", m._row.replays == 3, m._row)
	await click(Vector2(m.size.x * 0.5, 104.0 + 3 * m.TAPE_HIGH + 20.0))
	check("and a click on the chosen one would show it", m._tape_note == "Only a test", m._tape_note)
	for i in 9:
		await click(Vector2(m.size.x * 0.5, 300.0), MOUSE_BUTTON_WHEEL_DOWN)
	check("the wheel goes through all of them", m._row.replays == 12 and m._tapes_from > 0, [m._row, m._tapes_from])
	await settle()
	await click(Vector2(m.size.x * 0.5 + 577.0, 104.0 + 8 * m.TAPE_HIGH - 12.0))
	check("the bar beside them leads to the end", m._row.replays >= 18, m._row)
	m.open("title")


func _watching() -> void:
	# A short match, watched right away.
	m.seat(2)
	m.picks[0].merge({"id": "flak", "source": CPU, "level": 5}, true)
	m.picks[1].merge({"id": "halvard", "source": CPU, "level": 5}, true)
	var folder := "user://test_mouse_replays"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	main.replays.folder = folder
	m.close()
	main.begin_versus(m.picks)
	while main.world.frame < 420:
		await physics_frame
	main.world.versus.called = true
	while m.screen != "results":
		await physics_frame
	await settle()
	check("the results have a label for the replay", labels().size() >= 1, labels().size())
	await click_label(0)
	check("which opens it", m.screen == "watch" and main.mode == "replay", [m.screen, main.mode])
	main.playback._idle = 99.0
	await move(Vector2(500, 500))
	check("moving the mouse brings up the line", main.playback._idle < 1.0, main.playback._idle)
	await settle()
	var line: Array = p.spots.filter(func(s): return not s.is_label)
	check("the line of time can be clicked", line.size() == 1, line.size())
	var r: Rect2 = line[0].rect.grow_individual(-6.0, -14.0, -6.0, -12.0)
	await click(Vector2(r.position.x + r.size.x * 0.75, r.get_center().y))
	while main.playback._goal >= 0:
		await physics_frame
	check("and leads to that moment", absf(main.world.frame - main.playback.tape.frames * 0.75) < 45.0, [main.world.frame, main.playback.tape.frames])
	await click(Vector2(500, 500), MOUSE_BUTTON_RIGHT)
	check("the right button ends it", m.screen == "results", m.screen)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	main.replays.folder = ""
	main.to_title()


func _manners() -> void:
	m.open("title")
	await settle()
	await move(Vector2(700, 300))
	check("the arrow shows as soon as the mouse moves", p.is_used)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_DOWN
	e.keycode = KEY_DOWN
	e.pressed = true
	root.push_input(e, true)
	check("and goes away with the first key", not p.is_used)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e, true)
	var before: int = m._row.title
	await move(p.at)
	check("a mouse that lies still chooses nothing", m._row.title == before and not p.is_used, m._row)
	main.devices.last_source = 1
	await move(Vector2(705, 305))
	check("one that only moves does not take the icons from a controller", main.devices.last_source == 1)
	main.devices.last_source = KEYS


## Every menu: whatever can be pressed on it can also be clicked, and lies on the screen.
func _everywhere() -> void:
	var menus := ["title", "solo", "online", "training", "lessons", "options", "picture", "rules", "replays", "controls", "bind", "scores", "join"]
	for screen in menus:
		m.open("title")
		if screen != "title":
			m.go_to(screen)
		await settle()
		var all: Array = p.spots
		var inside := Rect2(Vector2.ZERO, m.size)
		check("%s: everything to click lies on the screen" % screen, not all.is_empty() and all.all(func(s): return inside.encloses(s.rect.grow(-16.0)) and s.rect.has_area()), all.map(func(s): return s.rect).filter(func(r): return not inside.encloses(r.grow(-16.0))))
		var has_rows: int = m.rows().size()
		check("%s: every row can be clicked" % screen, m._row_rects.size() == has_rows, [m._row_rects.size(), has_rows])
		check("%s: and the labels say how" % screen, labels().size() >= 2, labels().size())
	m.open("title")
