extends SceneTree
## The colours the fighters can wear: the sets themselves, choosing them, and wearing them everywhere. Run all, or a part:
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_color_tests.gd [-- <sets | menu | game>]

const Colors := preload("res://view/colors.gd")
const Menus := preload("res://view/menus.gd")
const Face := preload("res://view/face.gd")
const GameData := preload("res://sim/game_data.gd")
const KEYS := -1
const FILE := "user://color_test_choices.json"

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
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "all"
	if part in ["sets", "all"]:
		_sets()
		_apart()
	if part != "sets":
		main = load("res://main.tscn").instantiate()
		main.choices_path = ""
		root.add_child(main)
		main.rumble.send = func(_device, _weak, _strong, _seconds): pass
		m = main.menus
		await frames(10)
		if part in ["menu", "all"]:
			await _choosing()
			await _two_players()
		if part in ["game", "all"]:
			await _wearing()
			await _training()
			await _lessons()
			_kept()
		main.queue_free()
		await frames(20)
		OS.delay_msec(200)
		await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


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


func button(device: int, index: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = index as JoyButton
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


## The file of the skin a model has on, without its folder and ending.
func skin_on(model: Node) -> String:
	for part in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var mat = part.get_surface_override_material(i)
			if mat is ShaderMaterial and mat.get_shader_parameter("skin"):
				return mat.get_shader_parameter("skin").resource_path.get_file().get_basename()
	return ""


func file_of(id: String, color: int) -> String:
	return Colors.skin(id, color).get_file().get_basename()


func _sets() -> void:
	var settings := GameData.load_json("res://data/settings.json")
	var roster: Array = settings.roster
	var book := GameData.load_json("res://data/colors.json")
	check("every fighter and every boss has colours, and nobody else", book.keys().all(func(id): return id in roster + settings.bosses or id == "_about") and (roster + settings.bosses).all(func(id): return book.has(id)), book.keys())
	check("a boss has only his own", settings.bosses.all(func(id): return Colors.of(id).size() == 1), settings.bosses)
	for id in roster:
		var sets: Array = Colors.of(id)
		check("%s has his own and four more" % id, sets.size() == 5 and sets[0].id == "classic" and sets[0].get("paint", {}).is_empty(), sets.size())
		for what in ["id", "name"]:
			var all := sets.map(func(s): return s[what])
			check("...no %s twice" % what, all.all(func(x): return x != "" and all.count(x) == 1), all)
		check("...each with three colours to show", sets.all(func(s): return s.chips.size() == 3 and s.chips.all(func(c): return Color.html_is_valid(c))))
		check("...and no two that show the same", sets.all(func(s): return sets.filter(func(q): return q.chips == s.chips).size() == 1))
		var script := FileAccess.get_file_as_string("res://art/blender/%s.py" % id)
		var unknown := []
		for s in sets:
			for name in s.get("paint", {}):
				if RegEx.create_from_string("(?m)^[^#\\n]*\\b%s\\b[^=\\n]*=" % name).search(script) == null or not Color.html_is_valid(s.paint[name]):
					unknown.append(name)
		check("...painted in colours that his model has", unknown.is_empty(), unknown)
		var own := Image.load_from_file("res://models/%s_skin.png" % id)
		var pictures := [own]
		for n in range(1, sets.size()):
			var path := Colors.skin(id, n)
			var there := ResourceLoader.exists(path)
			check("%s: the skin %s is there" % [id, sets[n].name], there, path)
			if not there:
				continue
			var picture := Image.load_from_file(path)
			var least := 1.0
			var like := ""
			for k in pictures.size():
				var d := _difference(picture, pictures[k])
				if d < least:
					least = d
					like = sets[k].name
			pictures.append(picture)
			check("...as large as his own", picture.get_size() == own.get_size(), picture.get_size())
			check("...and like none before it", least > 0.03, [least, like])
			print("        %.3f from %s" % [least, like])
			var how := ConfigFile.new()
			how.load(path + ".import")
			check("...smooth from afar", how.get_value("params", "mipmaps/generate") == true)
	check("a number that is not there becomes his own", Colors.clean("flak", 5) == 0 and Colors.clean("flak", -1) == 0 and Colors.clean("flak", 4) == 4)
	check("his eyes may change with the clothes", Colors.eyes("flak", 1).iris != Colors.eyes("flak", 0).iris and Colors.eyes("flak", 0) == Face.eyes_of("flak"))


## How much two skins differ, 0 to 1, where they are painted.
func _difference(a: Image, b: Image) -> float:
	var sum := 0.0
	var count := 0
	for x in range(8, a.get_width(), 32):
		for y in range(8, a.get_height(), 32):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			sum += (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) / 3.0
			count += 1
	return sum / count


func _side(id: String, color: int, ready := false) -> Dictionary:
	return {"id": id, "color": color, "ready": ready}


func _apart() -> void:
	check("different fighters wear what they like", Colors.apart([_side("flak", 2), _side("talon", 2)]) == [2, 2])
	check("two of a kind in different colours keep them", Colors.apart([_side("flak", 2), _side("flak", 3)]) == [2, 3])
	check("in the same ones, the second gives way", Colors.apart([_side("flak", 2), _side("flak", 2)]) == [2, 3])
	check("...even when both have settled", Colors.apart([_side("flak", 4, true), _side("flak", 4, true)]) == [4, 0])
	check("...but not if only the second has settled", Colors.apart([_side("flak", 1), _side("flak", 1, true)]) == [2, 1])
	check("without a colour, it is the first", Colors.apart([{"id": "yuzu"}, {"id": "yuzu"}]) == [0, 1])
	var same := 0
	for a in 5:
		for b in 5:
			for ready in 4:
				var worn := Colors.apart([_side("yuzu", a, ready & 1), _side("yuzu", b, ready & 2)])
				same += int(worn[0] == worn[1])
	check("they never look the same", same == 0, same)
	check("the next one skips what the other has on", Colors.next("flak", 1, 1, [2]) == 3 and Colors.next("flak", 1, -1, [0]) == 4 and Colors.next("flak", 4, 1) == 0)


func _choosing() -> void:
	m.picks[0].id = "flak"
	m.picks[1].id = "halvard"
	m.pick_fighters("versus")
	await frames(5)
	check("everybody starts in his own colours", m.worn() == [0, 0])
	await key(KEY_C)
	check("C puts on the next set", m.worn() == [1, 0], m.worn())
	await frames(3)
	var p = main.portraits
	check("the picture wears it", skin_on(p._live[0].holder) == file_of("flak", 1), skin_on(p._live[0].holder))
	check("...with his eyes", p._live[0].eye.get_shader_parameter("iris") == Color(Colors.eyes("flak", 1).iris))
	var player = p._live[0].player
	await key(KEY_C)
	await frames(3)
	check("he does not start over when he changes", p._live[0].player == player and skin_on(p._live[0].holder) == file_of("flak", 2))
	for i in 3:
		await key(KEY_C)
	check("after the last comes the first", m.worn()[0] == 0, m.worn())
	# Fetching them takes real time, which the frames of a test do not wait for.
	for i in 200:
		await frames(1)
		if p._coming.is_empty():
			break
		OS.delay_msec(10)
	var near: Dictionary = p._near[0]
	check("the skins a press away are at hand", near.size() == 3 and near.values().all(func(t): return t is Texture2D) and near.has(Colors.skin("flak", 1)) and near.has(Colors.skin("flak", 4)), near)
	m.act(KEYS, "color_back")
	check("and there is a way back", m.worn()[0] == 4, m.worn())
	await key(KEY_RIGHT)
	check("the next fighter comes in his own", m.picks[0].id == "halvard" and m.picks[0].color == 0, m.picks[0])
	check("...so the computer's Halvard gives way", m.worn() == [0, 1], m.worn())
	await key(KEY_LEFT)
	check("the first one still has on what he wore", m.picks[0].id == "flak" and m.worn() == [4, 0], m.worn())
	await key(KEY_ENTER)
	check("he is picked in it", m.picks[0].ready and m.picks[0].color == 4)
	await key(KEY_LEFT)
	check("the computer may be the same fighter", m.picks[1].id == "flak" and m.worn() == [4, 0], m.worn())
	m.act(KEYS, "color_back")
	check("...but passes over the colours that are taken", m.worn() == [4, 3], m.worn())
	await key(KEY_C)
	check("...in both directions", m.worn() == [4, 0], m.worn())
	await key(KEY_ENTER)
	await key(KEY_C)
	check("whoever is ready is dressed", m.worn() == [4, 0] and m.picks[1].ready, m.worn())
	check("C did nothing else", m.screen == "select")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check("nothing is kept at hand once the select is closed", m.screen == "title" and p._near.all(func(n): return n.is_empty()), [m.screen, p._near])


func _two_players() -> void:
	for i in 2:
		m.picks[i].merge({"id": "talon", "color": 0, "ready": false}, true)
	m._wore = [{}, {}]
	m._touched = false
	m.pick_fighters("versus")
	await key(KEY_C)
	await button(1, JOY_BUTTON_A)
	check("a controller has the right side", m.picks[1].source == 1, m.picks[1].source)
	check("both are Talon and look different", m.worn()[0] != m.worn()[1], m.worn())
	var before: Array = m.worn()
	await button(1, JOY_BUTTON_X)
	check("X changes only his side", m.worn()[0] == before[0] and m.worn()[1] != before[1], [before, m.worn()])
	var on: int = m.worn()[1]
	await button(1, JOY_BUTTON_RIGHT_SHOULDER)
	await button(1, JOY_BUTTON_LEFT_SHOULDER)
	check("the shoulder buttons go on and back", m.worn()[1] == on and m.screen == "select", [on, m.worn()])
	await button(1, JOY_BUTTON_Y)
	check("Y still opens the rules", m.screen == "rules", m.screen)
	await key(KEY_ESCAPE)
	# The left one takes the very set the right one looks at.
	m.picks[0].color = 2
	m.picks[1].color = 2
	await button(1, JOY_BUTTON_A)
	check("who picks first keeps what he sees", m.picks[1].ready and m.picks[1].color == m.worn()[1] and m.worn()[0] != m.worn()[1], [m.picks, m.worn()])
	var his: int = m.worn()[1]
	for i in 7:
		await key(KEY_C)
		check("he cannot be copied, try %d" % (i + 1), m.worn()[0] != his and m.worn()[1] == his, m.worn())
	await key(KEY_ESCAPE)


func _wearing() -> void:
	seed(5)
	var twins := 0
	for i in 6:
		main.show_fight()
		await frames(2)
		var on: Array = main.world.fighters.map(func(f): return f.character.id)
		twins += int(on[0] == on[1] and main.colors[0] == main.colors[1])
	check("behind the title nobody has a double", twins == 0, twins)
	m.close()
	for ids in [["flak", 1, "talon", 3], ["yuzu", 2, "yuzu", 2]]:
		main.begin_versus([{"id": ids[0], "color": ids[1], "source": Menus.CPU, "level": 3}, {"id": ids[2], "color": ids[3], "source": Menus.CPU, "level": 3}])
		m.close()
		await frames(5)
		var due := [ids[1], ids[3] if ids[0] != ids[2] else ids[3] + 1]
		check("%s and %s fight in colours %s" % [ids[0], ids[2], due], main.colors == due, main.colors)
		for i in 2:
			var id: String = ids[i * 2]
			check("...the fighter", skin_on(main.fighter_views[i]) == file_of(id, due[i]), skin_on(main.fighter_views[i]))
			main.portraits.card(i, id, main.fighter_views[i].face, main.colors[i])
			check("...the head on his card", skin_on(main.portraits._cards[i].holder) == file_of(id, due[i]))
			var head: Texture2D = main.portraits.head(i, id, main.colors[i])
			check("...and those for his stocks", head != main.portraits.heads[id] and skin_on(main.portraits._others[i].holder) == file_of(id, due[i]))
	check("his own colours need no other head", main.portraits.head(0, "flak", 0) == main.portraits.heads["flak"])
	main.world.versus.stocks[1] = 0
	main.rematch()
	await frames(3)
	check("the next match keeps them", main.colors == [2, 3], main.colors)
	# A skin that nobody wears any more leaves the memory.
	var path := Colors.skin("halvard", 3)
	main.begin_versus([{"id": "halvard", "color": 3, "source": Menus.CPU, "level": 3}, {"id": "flak", "color": 0, "source": Menus.CPU, "level": 3}])
	await frames(5)
	check("a skin is there while it is worn", ResourceLoader.has_cached(path))
	main.begin_versus([{"id": "talon", "color": 0, "source": Menus.CPU, "level": 3}, {"id": "flak", "color": 0, "source": Menus.CPU, "level": 3}])
	for i in 2:
		main.portraits.card(i, "flak", main.fighter_views[1].face, 0)
		main.portraits.head(i, "talon", 1)
	await frames(10)
	check("...and gone afterwards", not ResourceLoader.has_cached(path))


func _training() -> void:
	main.begin_training("flak", "halvard", [2, 1])
	await frames(3)
	check("training: both wear what was picked", main.colors == [2, 1] and skin_on(main.fighter_views[0]) == file_of("flak", 2) and skin_on(main.fighter_views[1]) == file_of("halvard", 1), main.colors)
	main.begin_training("flak", "flak", [2, 2])
	await frames(3)
	check("training: the dummy never looks like you", main.colors == [2, 3] and skin_on(main.fighter_views[1]) == file_of("flak", 3), main.colors)
	for i in 5:
		main.change_dummy()
		await frames(1)
		var f: Array = main.world.fighters
		check("...whoever it is, try %d" % (i + 1), f[0].character.id != f[1].character.id or main.colors[0] != main.colors[1], main.colors)
	for i in 5:
		main._switch_character()
		await frames(1)
		var f: Array = main.world.fighters
		check("...and whoever you are, try %d" % (i + 1), f[0].character.id != f[1].character.id or main.colors[0] != main.colors[1], main.colors)
	main.begin_training()
	check("without a word, both wear their own", main.colors == [0, 0], main.colors)


func _lessons() -> void:
	m.picks[0].id = "talon"
	m.picks[0].color = 3
	m.lesson_fighter = "talon"
	main.begin_lesson(main.book.order[2])
	await frames(3)
	check("in a lesson he wears what he last fought in", main.colors[0] == 3 and skin_on(main.fighter_views[0]) == file_of("talon", 3), main.colors)
	check("...and the partner something else", main.world.fighters[1].character.id == main.book.partner and main.colors[1] != 3, main.colors)
	m.lesson_fighter = "yuzu"
	main.begin_lesson(main.book.order[2])
	await frames(3)
	check("somebody else comes in his own colours", main.world.fighters[0].character.id == "yuzu" and main.colors[0] == 0, main.colors)


func _kept() -> void:
	main.choices_path = FILE
	m.picks[0].merge({"id": "yuzu", "color": 4}, true)
	m.picks[1].merge({"id": "flak", "color": 1}, true)
	main.keep_choices()
	for i in 2:
		m.picks[i].merge({"id": "talon", "color": 0}, true)
	main._recall_choices()
	check("the colours are still there the next time", m.picks[0].id == "yuzu" and m.picks[0].color == 4 and m.picks[1].id == "flak" and m.picks[1].color == 1, m.picks)
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for wrong in [[9, -2], ["red", null], "none", [1]]:
		kept.colors = wrong
		for i in 2:
			m.picks[i].color = 0
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(JSON.stringify(kept))
		file.close()
		main._recall_choices()
		check("a damaged file does no harm: %s" % [wrong], m.picks[1].color == 0 and m.picks[0].color == (1 if wrong is Array and wrong.size() == 1 else 0), m.picks)
	kept.erase("colors")
	m.picks[0].color = 0
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(kept))
	file.close()
	main._recall_choices()
	check("nor does one from before there were colours", m.picks[0].id == "yuzu" and m.picks[0].color == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	main.choices_path = ""
