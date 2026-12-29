extends SceneTree
## Three and four players in the real game: the select, controllers that join and leave, the match on screen, and the
## results. Gamepads cannot be plugged in here, so their presses come in as the menu gets them.

const Menus := preload("res://view/menus.gd")
const Colors := preload("res://view/colors.gd")
const Style := preload("res://view/style.gd")
const Cpu := preload("res://sim/cpu.gd")
const KEYS := -1
const CPU := Menus.CPU
const FILE := "user://crowd_test_choices.json"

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


func sources() -> Array:
	return m.picks.map(func(p): return p.source)


func choose(text: String) -> void:
	var at: int = m.rows().find_custom(func(r): return r.text == text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, m.rows().map(func(r): return r.text))
	m._row[m.screen] = maxi(at, 0)
	m.act(KEYS, "ok")


## As it is when the game has just been started.
func afresh() -> void:
	m.seat(2)
	m.many = 2
	m._touched = false
	m.picks[0].source = KEYS
	m.picks[1].source = CPU
	m.pick_fighters("versus")


func _run() -> void:
	m = main.menus
	await frames(10)
	var part := "".join(OS.get_cmdline_user_args())
	if part in ["", "select"]:
		await _count()
		await _picking()
		await _joining()
		await _colors()
		await _elsewhere()
		_kept()
	if part in ["", "match"]:
		await _on_screen()
		await _match()
		await _only_computers()
		await _best_of_three()
	main.queue_free()
	await frames(20)
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


# --- The select ---

func _count() -> void:
	afresh()
	check("a match is for two to begin with", m.picks.size() == 2)
	for name in ["E", "rt"]:
		check("%s adds somebody" % name, m._meaning(KEYS if name == "E" else 0, name) == "add")
	for name in ["Q", "lt"]:
		check("%s takes somebody away" % name, m._meaning(KEYS if name == "Q" else 0, name) == "remove")
	m.act(KEYS, "remove")
	check("fewer than two there cannot be", m.picks.size() == 2)
	m.act(KEYS, "add")
	check("the third one is a computer", sources() == [KEYS, CPU, CPU], sources())
	m.act(KEYS, "add")
	m.act(KEYS, "add")
	check("four at the most", m.picks.size() == 4 and sources() == [KEYS, CPU, CPU, CPU], sources())
	check("everyone is a fighter of the roster", m.picks.all(func(p): return p.id in main.data.settings.roster))
	m.picks[3].id = "flak"
	m.act(KEYS, "remove")
	check("the last one goes first", m.picks.size() == 3)
	m.act(KEYS, "add")
	check("...and comes back as he was", m.picks[3].id == "flak", m.picks[3])
	await frames(3)
	var live: Array = main.portraits._live.map(func(s): return s.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	check("everyone has a picture", live == [true, true, true, true], live)
	m.act(KEYS, "remove")
	m.act(KEYS, "remove")
	await frames(3)
	live = main.portraits._live.map(func(s): return s.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	check("pictures nobody sees stand still", live == [true, true, false, false], live)


func _picking() -> void:
	afresh()
	m.act(KEYS, "add")
	m.act(KEYS, "add")
	for i in 4:
		m.picks[i].id = "flak"
	m.act(KEYS, "ok")
	check("player one picks first", m.picks.map(func(p): return p.ready) == [true, false, false, false])
	for i in [1, 2, 3]:
		check("...then for computer %d" % i, m._side_of(KEYS) == i and m._turn() == i, m._side_of(KEYS))
		for k in i:
			m.act(KEYS, "right")
		m.act(KEYS, "up")
		m.act(KEYS, "ok")
	check("each got a fighter of his own", m.picks.map(func(p): return p.id) == ["flak", "halvard", "talon", "yuzu"], m.picks.map(func(p): return p.id))
	check("...and a level", m.picks.map(func(p): return p.level).slice(1) == [6, 6, 6], m.picks.map(func(p): return p.level))
	check("then all are ready", m._all_ready())
	m.act(KEYS, "back")
	check("back opens the last one again", m.picks.map(func(p): return p.ready) == [true, true, true, false], m.picks)
	m.act(KEYS, "back")
	check("...then the one before", m.picks.map(func(p): return p.ready) == [true, true, false, false], m.picks)
	m.act(KEYS, "back")
	m.act(KEYS, "back")
	check("...and at last his own", m.picks.all(func(p): return not p.ready) and m.screen == "select")
	m.act(KEYS, "back")
	check("one more leads to the title", m.screen == "title", m.screen)
	m.pick_fighters("versus")
	check("the select remembers how many there were", m.picks.size() == 4)
	for i in 4:
		m.act(KEYS, "ok")
	m.act(KEYS, "add")
	check("a computer added later still has to be picked", m._all_ready() and m.picks.size() == 4)
	m.act(KEYS, "remove")
	m.act(KEYS, "add")
	check("...when there is room for it", not m._all_ready() and m._side_of(KEYS) == 3)
	m.act(KEYS, "ok")
	m.act(KEYS, "ok")
	check("on to the stage", m.screen == "stage", m.screen)
	m.act(KEYS, "ok")
	await frames(4)
	check("four of them fight", main.mode == "versus" and main.world.fighters.size() == 4 and main.world.versus.stocks == [3, 3, 3, 3], main.world.fighters.size())
	check("one is a person, three are computers", main.cpus.map(func(q): return q != null) == [false, true, true, true] and main.cpus[3].level == 6, main.cpus)
	check("alone, everything plugged in is his", main.devices.seats[0].has(KEYS) and main.devices.seats.slice(1) == [[], [], []], main.devices.seats)
	check("they are called what they are", main.player_names == ["P1", "CPU 6", "CPU 6", "CPU 6"], main.player_names)
	main.to_title()


func _joining() -> void:
	afresh()
	m.gamepads = func(): return [5, 6, 7, 8]
	m.act(KEYS, "right")
	m.act(5, "ok")
	check("a controller takes the place of a computer", sources() == [KEYS, 5], sources())
	m.act(6, "ok")
	m.act(7, "ok")
	check("the next ones make room for themselves", sources() == [KEYS, 5, 6, 7], sources())
	check("each controls his own fighter", [KEYS, 5, 6, 7].map(func(s): return m._side_of(s)) == [0, 1, 2, 3])
	m.act(8, "right")
	check("whoever does not play moves nothing", m._side_of(8) == -1)
	m.act(6, "back")
	check("whoever leaves is replaced by a computer", sources() == [KEYS, 5, CPU, 7], sources())
	m.act(8, "ok")
	check("...until somebody else comes", sources() == [KEYS, 5, 8, 7], sources())
	m.act(6, "ok")
	check("a fourth controller gets the place of the keyboard", sources() == [6, 5, 8, 7], sources())
	m.act(9, "ok")
	check("a fifth has to wait", sources() == [6, 5, 8, 7], sources())
	m.gamepads = func(): return [5, 6, 7, 9]
	m.act(9, "ok")
	check("a controller that was pulled out leaves its place to the next one", sources() == [6, 5, 9, 7], sources())
	m.act(KEYS, "remove")
	check("nobody can throw out people", m.picks.size() == 4)
	afresh()
	m.act(KEYS, "right")
	m.act(5, "ok")
	m.act(6, "ok")
	m.act(6, "add")
	check("a computer joins three people", sources() == [KEYS, 5, 6, CPU], sources())
	m.act(5, "ok")
	m.act(6, "ok")
	check("it waits for player one", m._turn() == -1 and m._is_waiting(3), m._turn())
	m.act(KEYS, "ok")
	check("...who picks for it", m._side_of(KEYS) == 3 and m._turn() == 3)
	m.act(KEYS, "ok")
	m.unplugged(5)
	check("a controller pulled out here makes room for a computer", sources() == [KEYS, CPU, 6, CPU] and not m._all_ready(), sources())
	m.act(5, "ok")
	m.act(5, "ok")
	m.act(5, "ok")
	m.act(5, "ok")
	await frames(3)
	check("three people and a computer play", main.mode == "versus" and main.cpus.map(func(q): return q != null) == [false, false, false, true] and main.devices.seats == [[KEYS], [5], [6], []], main.devices.seats)
	check("every controller has a page of controls", [0, 1, 2, 3].map(func(d): return main.devices.set_of(d)) == ["controller_1", "controller_2", "controller_3", "controller_4"] and Menus.BIND_TABS.keys() == main.controls.SETS, Menus.BIND_TABS.keys())
	main.to_title()


func _colors() -> void:
	afresh()
	m.act(KEYS, "add")
	m.act(KEYS, "add")
	var twins := 0
	for id in main.data.settings.roster:
		for n in 40:
			for i in 4:
				m.picks[i].merge({"id": id, "color": (n * (i + 3) + i * n) % 5, "ready": (n >> i) & 1 == 1}, true)
			var on: Array = m.worn()
			twins += int(range(4).any(func(i): return on.count(on[i]) > 1))
			for i in 4:
				if m.picks[i].ready and not range(4).any(func(k): return k != i and m.picks[k].ready and m.picks[k].color == m.picks[i].color):
					twins += int(on[i] != m.picks[i].color)
	check("four of a kind never look the same, and whoever is ready keeps his", twins == 0, twins)
	for i in 4:
		m.picks[i].merge({"id": "yuzu", "color": i, "ready": i > 0}, true)
	for i in 4:
		m.act(KEYS, "color")
		check("the only one left is his, try %d" % (i + 1), m.worn() == [[4, 1, 2, 3], [0, 1, 2, 3]][i % 2], m.worn())
	m.close()
	main.begin_versus(range(4).map(func(_i): return {"id": "talon", "color": 2, "source": CPU, "level": 3}))
	await frames(4)
	check("nor do they in the match", range(4).all(func(i): return main.colors.count(main.colors[i]) == 1), main.colors)
	main.to_title()


func _elsewhere() -> void:
	afresh()
	m.act(KEYS, "add")
	m.act(KEYS, "right")
	m.act(5, "ok")
	m.pick_fighters("training")
	check("training is for one and a dummy", m.picks.size() == 2 and m.picks[1].source == CPU, sources())
	m.act(KEYS, "add")
	check("...and stays that way", m.picks.size() == 2)
	m.pick_fighters("versus")
	check("the match is still for three", m.picks.size() == 3)
	_online()
	check("...which changes nothing here", m.picks.size() == 3 and m.everyone().size() == 4 and m.picks[0].id == "halvard", m.everyone())
	main.to_title()


## Friends far away sit on the other seats for a while. Who really comes and goes is in run_online_crowd_tests.gd.
func _online() -> void:
	var o = main.online
	m.picks[0].id = "halvard"
	var before: Array = sources()
	var home: Array = m.everyone().duplicate(true)
	m.close()
	o._own = {"rules": main.rules, "picks": home}
	o.state = "lobby"
	o.me = 1
	var seats := ["flak", "yuzu", "talon", "talon"].map(func(id): return {"id": id, "color": 0, "team": 0, "ready": false})
	m.seat_friends(seats, 0)
	m.picking_for = "online"
	check("online everybody has a seat", m.picks.size() == 4 and sources() == [m.AWAY, KEYS, m.AWAY, m.AWAY], sources())
	check("our fighter comes along to our seat", m.picks[1].id == "halvard" and m.picks[0].id == "flak", m.picks)
	check("the others are numbered", range(4).map(func(i): return m.who_is(i)) == ["P1", "YOU", "P3", "P4"], range(4).map(func(i): return m.who_is(i)))
	check("two of a kind look different", m.worn()[2] != m.worn()[3], m.worn())
	check("what is kept is ours, not theirs", o.own_picks().map(func(p): return p.id)[0] == "halvard" and o.own_picks().size() == 4, o.own_picks())
	o.me = 2
	seats.remove_at(3)
	m.seat_friends(seats, 1)
	check("somebody goes, we move, and our fighter with us", m.picks.size() == 3 and m.picks[2].id == "halvard" and m.who_is(2) == "YOU", m.picks)
	check("three friends in words", o.names_of([1, 2, 3], 4) == "P2, P3 and P4" and o.names_of([1], 2, false) == "your friend" and o.names_of([], 4) == "", o.names_of([1, 2, 3], 4))
	o.state = "off"
	o.me = 0
	m.sit_again(home)
	m.picking_for = "versus"
	check("afterwards everybody here is back", sources() == before.slice(0, 2), sources())
	m.pick_fighters("versus")


func _kept() -> void:
	main.choices_path = FILE
	m.seat(3)
	m.many = 3
	var ids := ["talon", "yuzu", "flak", "halvard"]
	var all: Array = m.everyone()
	for i in 4:
		all[i].merge({"id": ids[i], "color": i, "level": i + 2}, true)
	main.keep_choices()
	m.many = 2
	for p in all:
		p.merge({"id": "flak", "color": 0, "level": 5}, true)
	main._recall_choices()
	all = m.everyone()
	check("fighters, colors, levels and how many are kept", m.many == 3 and range(4).all(func(i): return all[i].id == ids[i] and all[i].color == i and all[i].level == i + 2), [m.many, all])
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify({"fighters": ["yuzu", "talon"], "colors": [1, 2], "level": 8}))
	file.close()
	main._recall_choices()
	all = m.everyone()
	check("what an older version has kept still works", all[0].id == "yuzu" and all[1].id == "talon" and all[1].level == 8 and all[1].color == 2 and all.size() == 4, all)
	for wrong in [{"many": 9}, {"many": "x"}, {"levels": "x"}, {"levels": [null, "a", 99, -4]}, {"fighters": [1, 2, 3, 4, 5]}]:
		file = FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(JSON.stringify(wrong))
		file.close()
		main._recall_choices()
		check("a damaged file does no harm: %s" % wrong, m.many >= 2 and m.many <= 4 and m.everyone().size() == 4 and m.everyone().all(func(p): return p.level >= 1 and p.level <= 9 and p.id in ids), [m.many, m.everyone()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	main.choices_path = ""


# --- The match ---

func begin(count: int, rules := {}) -> void:
	m.close()
	main.rules = main.data.rules.duplicate()
	main.rules.merge(rules, true)
	var ids: Array = main.data.settings.roster
	main.begin_versus(range(count).map(func(i): return {"id": ids[i], "color": 0, "source": KEYS if i == 0 else CPU, "level": 7}))


func knock_out(i: int) -> void:
	var f = main.world.fighters[i]
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = 260.0
	f.y = 20.0
	await frames(3)


func _on_screen() -> void:
	var hud = main.match_hud
	for count in [2, 3, 4]:
		begin(count)
		main.cpus[0] = Cpu.new(0, 7, 5)
		await frames(4)
		var cards := range(count).map(func(i): return hud._card_area(i))
		check("%d cards fit side by side on the screen" % count, cards.all(func(r): return r.position.x >= 8.0 and r.end.x <= hud.size.x - 18.0) and range(1, count).all(func(i): return cards[i].position.x >= cards[i - 1].end.x + 14.0), cards)
		check("...and no others are there", hud._cards.map(func(n): return n.visible) == range(4).map(func(i): return i < count))
		var lost := []
		for i in 900:
			await frames(1)
			var view: Rect2 = main.camera_rig.view(main._aspect())
			var b: Dictionary = main.world.blast
			for f in main.world.fighters:
				# Whoever goes out over the top has his head past the line before the rest of him.
				if not f.info().get("out_of_play", false) and not view.grow(1.0).has_point(Vector2(f.x, minf(f.y + 8.0, b.top))):
					lost.append([main.world.frame, f.index, f.x, f.y, view])
			if view.position.x < b.left - 0.5 or view.end.x > b.right + 0.5 or view.position.y < b.bottom - 0.5 or view.end.y > b.top + 0.5:
				lost.append(["past the line", main.world.frame, view])
		check("...the camera has all %d in the picture, and never shows what is past the blast lines" % count, lost.is_empty(), lost.slice(0, 3))
	check("every player has a color of his own", range(4).all(func(i): return range(i).all(func(k): return Vector3(Style.PLAYER[i].r - Style.PLAYER[k].r, Style.PLAYER[i].g - Style.PLAYER[k].g, Style.PLAYER[i].b - Style.PLAYER[k].b).length() > 0.45)))


func _match() -> void:
	begin(4, {"stocks": 1})
	for i in 4:
		main.cpus[i] = null
	await frames(130)
	var v = main.world.versus
	check("a blow that ends one of four is not the last", not main.is_decisive(2))
	await knock_out(2)
	await frames(60)
	check("the match goes on without him", v.phase == "play" and v.places == [0, 0, 4, 0], v.places)
	var gone = main.world.fighters[2]
	check("the camera forgets about him", gone.info().get("out_of_play", false) and gone.state == "gone")
	var view = main.fighter_views[0]
	main.world.fighters[1].x = main.world.fighters[0].x + 14.0
	check("everyone looks at whoever is closest", view._opponent() == main.world.fighters[1], view._opponent().index)
	await knock_out(1)
	check("with two left it is", main.is_decisive(0) and main.is_decisive(3))
	await knock_out(0)
	check("the last one standing wins", v.phase == "over" and v.winner == 3 and v.places == [2, 3, 4, 1], [v.phase, v.places])
	await frames(260)
	check("the results are for four", m.screen == "results" and m._result.sides.size() == 4 and m._result.sides.map(func(s): return s.place) == [2, 3, 4, 1] and m._result.winner == 3, m._result)
	check("the winner is counted", main.wins == [0, 0, 0, 1], main.wins)
	await frames(50)
	choose("REMATCH")
	await frames(3)
	check("the same four again", main.world.fighters.size() == 4 and main.world.versus.stocks == [1, 1, 1, 1])
	main._open_pause()
	choose("CHANGE FIGHTERS")
	check("changing fighters goes back to the select", m.screen == "select")
	main.to_title()


func _only_computers() -> void:
	begin(4, {"stocks": 1})
	await frames(130)
	main._open_pause()
	check("while a person plays nobody can cut it short", not m.rows().any(func(r): return r.text == "END IT HERE"))
	m.resume()
	await knock_out(0)
	check("a person is out, and only computers go on", main.only_computers_left() and main.world.versus.phase == "play")
	main._open_pause()
	check("the pause menu offers to end it", m.rows()[m._row.pause].text == "END IT HERE", m._row)
	await frames(2)
	m.act(KEYS, "ok")
	await frames(6)
	check("then whoever is ahead wins", main.world.versus.phase == "over" and main.world.versus.winner > 0 and main.world.versus.places[0] == 4, main.world.versus.places)
	await frames(260)
	check("and the results come up", m.screen == "results", m.screen)
	main.to_title()


func _best_of_three() -> void:
	begin(3, {"stocks": 1, "set_length": 3})
	for turn in [[1, 2], [0, 2], [0, 1]]:
		for i in 3:
			main.cpus[i] = null
		await frames(128)
		await knock_out(turn[0])
		await knock_out(turn[1])
		await frames(260)
		if turn != [0, 1]:
			await frames(50)
			check("nobody has two wins yet", m._set_goes_on(), main.wins)
			choose("NEXT MATCH")
			await frames(2)
	check("three winners in three matches: the set goes on", main.wins == [1, 1, 1] and m._set_goes_on(), main.wins)
	main.to_title()
	main.rules = main.data.rules.duplicate()
