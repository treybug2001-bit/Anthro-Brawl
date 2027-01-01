extends SceneTree
## Changing the controls, what each key and button then does, and the icons for them. Run:
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_controls_tests.gd

const Controls := preload("res://view/controls.gd")
const DeviceInput := preload("res://view/device_input.gd")
const Icons := preload("res://view/icons.gd")
const Help := preload("res://view/help.gd")
const GameData := preload("res://sim/game_data.gd")
const Pad := preload("res://sim/pad.gd")
const KEYS := -1
const KEPT := "user://controls_test.json"

var main
var m
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func usual():
	return Controls.new(GameData.load_json("res://data/controls.json"))


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func press(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func key(code: int, hold := 2) -> void:
	press(code, true)
	await frames(hold)
	press(code, false)
	await frames(2)


func button(device: int, index: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = index
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func axis(device: int, index: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = index
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _run() -> void:
	m = main.menus
	await frames(10)
	_the_usual()
	_trading()
	_what_is_saved()
	await _keyboard()
	_gamepad()
	await _menu()
	await _saving()
	_icons()
	main.queue_free()
	await frames(20)
	# The sound thread needs a moment of real time to let go of the last song.
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


# --- The bindings ---

func _the_usual() -> void:
	var c = usual()
	for set_ in Controls.SETS:
		var all := []
		for action in c.sets[set_]:
			all.append_array(c.names(set_, action))
			check("%s has a name for the menu" % action, m.BIND_NAMES.has(action))
		check("%s: every name is a real key or button" % set_, all.all(func(n): return c.is_known(set_, n)), all)
		check("...and none is there twice", all.size() == c._where[set_].size(), all)
	check("playing and testing share no key", c._where.keyboard.keys().all(func(n): return not c._where.training.has(n)))
	for name in c._where.keyboard.keys() + c._where.training.keys():
		if Controls.key_name(c.key_code(name)) != name:
			check("the key %s is written the way the engine writes it" % name, false, Controls.key_name(c.key_code(name)))


func _trading() -> void:
	var c = usual()
	var said: Dictionary = c.bind("keyboard", "attack", 0, "F")
	check("a free key is simply taken", said == {"done": true} and c.names("keyboard", "attack") == ["F"] and c.action("keyboard", "U") == "", [said, c.sets.keyboard.attack])
	said = c.bind("keyboard", "attack", 0, "I")
	check("a key in use trades places", said.other == "special" and said.now == "F" and c.action("keyboard", "I") == "attack" and c.action("keyboard", "F") == "special", said)
	said = c.bind("keyboard", "grab", 1, "K")
	check("into an empty slot it just moves over", said.other == "jump" and said.now == "" and c.names("keyboard", "jump") == ["Space"] and c.names("keyboard", "grab") == ["O", "K"], [said, c.sets.keyboard])
	said = c.bind("keyboard", "shield", 0, "L")
	check("two keys of the same action can swap", said == {"done": true} and c.sets.keyboard.shield == ["L", "J"], c.sets.keyboard.shield)
	said = c.bind("keyboard", "attack", 0, "R")
	check("a key for testing gives way, and testing gets the old one", said.other == "reset" and said.other_set == "training" and c.sets.training.reset == ["I"], said)
	said = c.bind("training", "boxes", 0, "R")
	check("but testing cannot take a key that is needed to play", not said.done and said.why == "taken" and c.action("keyboard", "R") == "attack" and c.names("training", "boxes") == ["1"], said)
	check("Escape stays what it is", c.bind("keyboard", "jump", 0, "Escape").why == "reserved" and c.names("keyboard", "jump") == ["Space"])
	check("a key that does not exist is refused", not c.bind("keyboard", "jump", 0, "Nonsense").done)

	said = c.bind("controller_1", "attack", 1, "start")
	check("the last button for Pause stays", said.why == "needed" and c.names("controller_1", "pause") == ["start"], said)
	check("...and cannot be emptied", not c.clear("controller_1", "pause", 0))
	said = c.bind("controller_1", "pause", 0, "back")
	check("but it can trade", said.done and c.names("controller_1", "pause") == ["back"] and c.names("controller_1", "step") == ["start"], said)
	c.bind("controller_1", "jump", 2, "lb")
	check("the other controller is left alone", c.names("controller_2", "jump") == ["x", "y"] and c.names("controller_1", "jump") == ["x", "y", "lb"] and c.names("controller_1", "shield") == ["lt", "rt"], c.sets.controller_1)
	check("a slot can be emptied", c.clear("controller_1", "grab", 0) and c.names("controller_1", "grab").is_empty() and c.action("controller_1", "rb") == "")
	c.reset("controller_1")
	check("and one page put back", c.is_usual("controller_1") and not c.is_usual("keyboard"))
	c.reset("keyboard")
	check("putting the keyboard back frees the keys for testing", c.is_usual("keyboard") and c.names("training", "reset") == ["I"] == false and c.names("training", "reset") == ["R"], c.sets.training.reset)

	# Anything goes, in any order, and still no key does two things.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var pool := ["A", "D", "F", "U", "R", "N", "Space", "Shift", "Enter", "1", "Tab", "Kp 5", "Comma"]
	var good := true
	for i in 3000:
		var set_: String = ["keyboard", "training"][rng.randi() % 2]
		var actions: Array = c.sets[set_].keys()
		var action: String = actions[rng.randi() % actions.size()]
		var slot: int = rng.randi() % c.sets[set_][action].size()
		if rng.randf() < 0.15:
			c.clear(set_, action, slot)
		else:
			c.bind(set_, action, slot, pool[rng.randi() % pool.size()])
		var all := []
		for s in ["keyboard", "training"]:
			for a in c.sets[s]:
				all.append_array(c.names(s, a))
		var once := {}
		for n in all:
			once[n] = true
		good = good and once.size() == all.size() and not c.names("keyboard", "pause").is_empty()
	check("3000 random changes never leave a key with two jobs, or no way to pause", good)


func _what_is_saved() -> void:
	var c = usual()
	c.bind("keyboard", "attack", 0, "F")
	c.bind("controller_2", "jump", 0, "a")
	var d = usual()
	d.recall(JSON.parse_string(JSON.stringify(c.sets)))
	check("saving and loading brings back the same", d.sets == c.sets, d.sets)
	for junk in [null, 5, {}, {"keyboard": 3}, {"keyboard": {"attack": 7}}, {"keyboard": {"attack": ["Nonsense", 5, "F"]}}]:
		d = usual()
		d.recall(junk)
		check("a broken file does no harm: %s" % [junk], not d.names("keyboard", "jump").is_empty() and not d.names("keyboard", "pause").is_empty())
	d = usual()
	d.recall({"keyboard": {"attack": ["F"], "special": ["F"], "pause": ["P"]}})
	check("a key written down twice counts once", d.names("keyboard", "attack") == ["F"] and d.names("keyboard", "special").is_empty(), d.sets.keyboard)
	d = usual()
	d.recall({"keyboard": {"pause": []}})
	check("without a way to pause, the page goes back to usual", d.is_usual("keyboard"), d.sets.keyboard)
	d = usual()
	d.recall({"keyboard": {"attack": ["R", ""]}})
	check("a testing key that is taken for playing is dropped", d.action("keyboard", "R") == "attack" and d.names("training", "reset").is_empty(), d.sets.training.reset)


# --- What the game sees ---

func _keyboard() -> void:
	main.begin_training("flak", "halvard")
	await frames(3)
	var pad_of := func(): return main.devices.read(0, main.data.settings, true)
	for q in [[KEY_U, Pad.ATTACK], [KEY_I, Pad.SPECIAL], [KEY_SPACE, Pad.JUMP_X], [KEY_K, Pad.JUMP_Y], [KEY_J, Pad.SHIELD_L], [KEY_L, Pad.SHIELD_R], [KEY_O, Pad.GRAB]]:
		press(q[0], true)
		check("%s still does what it did" % Controls.key_name(q[0]), pad_of.call().buttons == q[1], pad_of.call().buttons)
		press(q[0], false)
		await frames(2)
	main.controls.bind("keyboard", "attack", 0, "F")
	press(KEY_F, true)
	check("a new key works at once", pad_of.call().buttons == Pad.ATTACK)
	press(KEY_F, false)
	main.devices.clear_latched()
	press(KEY_U, true)
	check("...and the old one no longer does", pad_of.call().buttons == 0)
	press(KEY_U, false)
	press(KEY_F, true)
	press(KEY_F, false)
	check("a tap shorter than a frame is not lost", pad_of.call().buttons == Pad.ATTACK)
	main.devices.clear_latched()

	main.controls.bind("keyboard", "left", 0, "Q")
	press(KEY_D, true)
	press(KEY_Q, true)
	check("the newest direction wins, on a new key too", pad_of.call().sx == -80, pad_of.call().sx)
	press(KEY_Q, false)
	check("...until it is let go", pad_of.call().sx == 80, pad_of.call().sx)
	press(KEY_SHIFT, true)
	check("half tilt halves it", pad_of.call().sx == 40, pad_of.call().sx)
	press(KEY_SHIFT, false)
	press(KEY_SEMICOLON, true)
	check("the smash key is the right stick", pad_of.call().cx == 80 and pad_of.call().cy == 0)
	press(KEY_D, false)
	press(KEY_W, true)
	check("...upward too", pad_of.call().cx == 0 and pad_of.call().cy == 80)
	press(KEY_W, false)
	press(KEY_SEMICOLON, false)
	main.controls.reset("keyboard")
	main.devices.clear_latched()
	await frames(2)

	main.controls.bind("training", "character", 0, "G")
	await key(KEY_G)
	check("a new key for testing works", main.world.fighters[0].character.id == "halvard", main.world.fighters[0].character.id)
	await key(KEY_9)
	check("...instead of the old one", main.world.fighters[0].character.id == "halvard", main.world.fighters[0].character.id)
	main.controls.reset("training")
	main.controls.bind("keyboard", "special", 1, "R")
	main.world.fighters[0].x = 33.0
	await key(KEY_R)
	check("a testing key that became a move only does the move", absf(main.world.fighters[0].x) > 20.0, main.world.fighters[0].x)
	main.controls.reset("keyboard")
	await key(KEY_H)
	check("H opens the controls", m.screen == "controls" and main.paused, m.screen)
	await key(KEY_ESCAPE)
	check("and Escape goes straight back to training", not m.is_open() and not main.paused and main.mode == "training", m.screen)


## No gamepad is plugged in here, but its events and its state can still be made.
func _gamepad() -> void:
	var d = main.devices
	var read := func(device):
		var pad = Pad.new()
		d._read_gamepad(pad, device, main.data.settings)
		return pad
	for q in [[JOY_BUTTON_A, Pad.ATTACK], [JOY_BUTTON_B, Pad.SPECIAL], [JOY_BUTTON_X, Pad.JUMP_X], [JOY_BUTTON_Y, Pad.JUMP_Y], [JOY_BUTTON_LEFT_SHOULDER, Pad.SHIELD_L], [JOY_BUTTON_RIGHT_SHOULDER, Pad.GRAB]]:
		button(0, q[0], true)
		check("button %d still does what it did" % q[0], read.call(0).buttons == q[1], read.call(0).buttons)
		button(0, q[0], false)
		d.clear_latched()
	check("the last thing touched is a gamepad", d.last_source == 0, d.last_source)
	axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.8)
	check("a trigger counts as a press", d.fresh == "rt" and read.call(0).buttons == Pad.SHIELD_R, [d.fresh, read.call(0).buttons])
	axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.9)
	check("...once, not again for every movement", d.fresh == "", d.fresh)
	axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	d.clear_latched()
	main.controls.bind("controller_1", "attack", 0, "rt")
	axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.8)
	axis(1, JOY_AXIS_TRIGGER_RIGHT, 0.8)
	check("each controller has its own arrangement", read.call(0).buttons == Pad.ATTACK and read.call(1).buttons == Pad.SHIELD_R, [read.call(0).buttons, read.call(1).buttons])
	axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	axis(1, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	d.clear_latched()

	main.controls.bind("controller_1", "smash", 0, "lb")
	button(0, JOY_BUTTON_LEFT_SHOULDER, true)
	axis(0, JOY_AXIS_LEFT_X, -0.9)
	check("a smash button turns the left stick into the right one", read.call(0).cx == -80 and read.call(0).cy == 0 and read.call(0).buttons == 0, [read.call(0).cx, read.call(0).cy])
	axis(0, JOY_AXIS_LEFT_X, 0.1)
	axis(0, JOY_AXIS_LEFT_Y, 0.95)
	check("...downward too", read.call(0).cx == 0 and read.call(0).cy == -80, [read.call(0).cx, read.call(0).cy])
	axis(0, JOY_AXIS_LEFT_X, 0.0)
	axis(0, JOY_AXIS_LEFT_Y, 0.0)
	check("...and without a direction goes the way he last went", read.call(0).cx == -80, read.call(0).cx)
	button(0, JOY_BUTTON_LEFT_SHOULDER, false)
	d.clear_latched()
	check("let go, it is over", read.call(0).cx == 0)
	main.controls.reset("controller_1")
	button(0, JOY_BUTTON_DPAD_UP, true)
	check("up on the cross opens the menu in training", m.screen == "pause", m.screen)
	button(0, JOY_BUTTON_DPAD_UP, false)
	button(0, JOY_BUTTON_B, true)
	button(0, JOY_BUTTON_B, false)
	check("and the right button closes it", not m.is_open(), m.screen)


# --- The menu ---

func _menu() -> void:
	main.to_title()
	await frames(3)
	d_keys()
	m._row.title = m.rows().find_custom(func(r): return r.text == "OPTIONS")
	await key(KEY_ENTER)
	check("options", m.screen == "options", m.screen)
	m._row.options = m.rows().find_custom(func(r): return r.text == "CHANGE CONTROLS")
	await key(KEY_ENTER)
	check("lead to changing the controls, on the keyboard's page", m.screen == "bind" and m._bind.set == "keyboard", [m.screen, m._bind.set])
	for i in 5:
		await key(KEY_DOWN)
	check("the arrows go down the list", m._bound_action() == "attack", m._bound_action())
	await key(KEY_ENTER)
	check("Enter waits for a key", m._bind.listen > 0.0)
	await key(KEY_F)
	check("the next key is the new one", main.controls.names("keyboard", "attack") == ["F"] and m._bind.listen == 0.0, main.controls.sets.keyboard.attack)
	check("and it did not do anything else", m.screen == "bind" and m._bound_action() == "attack", m.screen)
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	check("Escape leaves it as it was", main.controls.names("keyboard", "attack") == ["F"] and m.screen == "bind" and m._bind.listen == 0.0)
	await key(KEY_ENTER)
	press(KEY_DOWN, true)
	await frames(40)
	press(KEY_DOWN, false)
	check("an arrow can be a control, and holding it does not run down the list", main.controls.names("keyboard", "attack") == ["Down"] and m._bound_action() == "attack", [main.controls.sets.keyboard.attack, m._bound_action()])
	check("the one that lost it has the other key now", main.controls.names("keyboard", "down") == ["S", "F"], main.controls.sets.keyboard.down)
	check("the arrows still work in menus", m._meaning(KEYS, "Down") == "")
	await key(KEY_UP)
	check("...all of them", m._bound_action() == "down", m._bound_action())
	await key(KEY_RIGHT)
	check("right goes to the next slot", m._bind.slot == 1)
	await key(KEY_TAB)
	check("Tab empties it", main.controls.names("keyboard", "down") == ["S"], main.controls.sets.keyboard.down)
	await key(KEY_ENTER)
	m._bind.listen = 0.05
	await frames(8)
	check("waiting too long changes nothing", m._bind.listen <= 0.0 and main.controls.names("keyboard", "down") == ["S"], m._bind.listen)
	await key(KEY_ENTER)
	button(0, JOY_BUTTON_A, true)
	button(0, JOY_BUTTON_A, false)
	check("a controller cannot answer for the keyboard", m._bind.listen > 0.0 and main.controls.names("keyboard", "down") == ["S"], main.controls.sets.keyboard.down)
	await key(KEY_ESCAPE)

	m._bind.row = 0
	await key(KEY_RIGHT)
	check("the tabs go to the first controller", m._bind.set == "controller_1", m._bind.set)
	m._bind.row = 3
	if m._bind_source() == -2:
		await key(KEY_ENTER)
		check("without a controller it says so", m._bind.listen <= 0.0 and "Plug" in m._bind.note, m._bind.note)
	m._bind.listen = 5.0
	button(1, JOY_BUTTON_A, true)
	button(1, JOY_BUTTON_A, false)
	check("the wrong controller cannot answer either", m._bind.listen > 0.0 and main.controls.is_usual("controller_1"))
	button(0, JOY_BUTTON_A, true)
	button(0, JOY_BUTTON_A, false)
	check("the right one can: jump and attack trade", main.controls.names("controller_1", "jump") == ["a", "y"] and main.controls.names("controller_1", "attack") == ["x"], main.controls.sets.controller_1)
	m._bind.listen = 5.0
	axis(0, JOY_AXIS_TRIGGER_LEFT, 0.9)
	axis(0, JOY_AXIS_TRIGGER_LEFT, 0.0)
	check("a trigger is a button too", main.controls.names("controller_1", "jump") == ["lt", "y"], main.controls.sets.controller_1.jump)
	check("A still says yes in menus, wherever attack is", m._meaning(0, "a") == "ok" and m._meaning(0, "b") == "back")
	m._bind.row = m._bind_rows() - 2
	await key(KEY_ENTER)
	check("the usual controls come back with one press", main.controls.is_usual("controller_1") and not main.controls.is_usual("keyboard"))

	m._bind.set = "training"
	m._bind.row = 1
	await key(KEY_ENTER)
	await key(KEY_S)
	check("testing cannot take S", main.controls.is_usual("training") and "needed" in m._bind.note, m._bind.note)
	m._bind.row = m._bind_rows() - 1
	await key(KEY_ENTER)
	check("done goes back to the options", m.screen == "options", m.screen)
	await key(KEY_ESCAPE)
	check("and from there to the title", m.screen == "title", m.screen)
	main.controls.reset("keyboard")
	check("the title itself has no list of controls any more", m.rows().all(func(r): return r.text != "CONTROLS"))
	m.stand_on("OPTIONS")
	await key(KEY_ENTER)
	m.stand_on("CONTROLS")
	await key(KEY_ENTER)
	check("the options have the list of moves", m.screen == "controls" and main.help.visible)
	await key(KEY_RIGHT)
	check("right turns the page", main.help.page == 1, main.help.page)
	await key(KEY_TAB)
	check("and the controls can be changed from here as well", m.screen == "bind", m.screen)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check("back and back again are the options", m.screen == "options" and not main.help.visible, m.screen)
	await key(KEY_ESCAPE)
	check("and then the title", m.screen == "title" and not main.help.visible, m.screen)
	main.help.page = 0

	main.controls.bind("keyboard", "attack", 0, "R")
	main.controls.bind("keyboard", "special", 0, "Space")
	check("in menus, attack says yes and special goes back, on any key", m._meaning(KEYS, "R") == "ok" and m._meaning(KEYS, "Space") == "back" and m._meaning(KEYS, "Enter") == "ok" and m._meaning(KEYS, "Escape") == "back")
	main.controls.reset("keyboard")
	main.data.settings.icons = "nintendo"
	check("on a Nintendo controller A says yes, which is on the right", m._meaning(0, "b") == "ok" and m._meaning(0, "a") == "back")
	main.data.settings.icons = "auto"


func d_keys() -> void:
	main.devices.last_source = KEYS


func _saving() -> void:
	main.choices_path = KEPT
	main.controls.bind("keyboard", "grab", 0, "G")
	main.data.settings.icons = "playstation"
	main.keep_choices()
	var other = load("res://main.tscn").instantiate()
	other.choices_path = KEPT
	root.add_child(other)
	await frames(2)
	check("the next start has the same controls", other.controls.names("keyboard", "grab") == ["G"] and other.controls.sets == main.controls.sets, other.controls.sets.keyboard)
	check("and the same icons", other.data.settings.icons == "playstation", other.data.settings.icons)
	other.queue_free()
	await frames(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEPT))
	main.choices_path = ""
	main.controls.reset("keyboard")
	main.data.settings.icons = "auto"


# --- Icons ---

func _icons() -> void:
	var p = main.prompts
	for style in Icons.STYLES:
		var fine := true
		for name in Controls.BUTTONS.keys() + Controls.TRIGGERS.keys():
			fine = fine and Icons.wide(name, 20.0, style) >= 20.0
			if name in ["lb", "rb", "lt", "rt", "l3", "r3"]:
				fine = fine and Icons.WORDS[style].has(name)
		check("%s has an icon for every button" % style, fine)
	check("a controller is known by its name", p.maker("Xbox Series X Controller") == "xbox" and p.maker("DualSense Wireless Controller") == "playstation" and p.maker("PS4 Controller") == "playstation" and p.maker("Nintendo Switch Pro Controller") == "nintendo" and p.maker("Nintendo GameCube Controller") == "gamecube" and p.maker("") == "xbox")
	d_keys()
	check("with the keyboard in use, attack is a key", p.icons_for("attack", p.source()) == ["U"] and p._style_of("attack", p.source()) == "keys")
	button(0, JOY_BUTTON_X, true)
	button(0, JOY_BUTTON_X, false)
	check("with a controller in use, it is a button", p.icons_for("attack", p.source()) == ["a"] and p._style_of("attack", p.source()) == "xbox")
	check("keys for testing stay keys", p._style_of("character", 0) == "keys" and p.icons_for("character", 0) == ["9"])
	main.controls.bind("keyboard", "attack", 0, "F")
	check("the icons follow the player's own keys", p.icons_for("attack", KEYS) == ["F"])
	main.controls.reset("keyboard")
	main.controls.clear("keyboard", "attack", 0)
	check("an action without a key shows an empty icon", p.icons_for("attack", KEYS) == [""])
	main.controls.reset("keyboard")

	# Every word in braces, in every text, has to mean something for both kinds of device.
	var words := {}
	var braces := RegEx.create_from_string("\\{([a-z_+]+)\\}")
	for file in ["res://view/help.gd", "res://view/menus.gd", "res://view/hud.gd"]:
		for hit in braces.search_all(FileAccess.get_file_as_string(file)):
			words[hit.get_string(1)] = true
	for row in Help.BASICS:
		words[row[1]] = true
	var lost := []
	for word in words:
		for from in [KEYS, 0]:
			if from == 0 and word.trim_suffix("+") in ["half", "smash"] or from == KEYS and word in ["rs", "menu"]:
				# Only ever written for the other device.
				continue
			var names: Array = p.icons_for(word, from)
			if names.is_empty() or "" in names:
				lost.append([word, from])
	check("every icon in every text exists (%d of them)" % words.size(), lost.is_empty() and words.size() > 25, lost)
	for page in Help.PAGES.slice(1):
		for row in page.rows:
			var wide: float = page.get("wide", 470.0) - 28.0 + (60.0 - 190.0 if page.has("id") else 0.0)
			for from in [KEYS, 0]:
				var text: String = row[1] if row.size() == 4 and from == KEYS else row[0]
				var needs: float = p.width(text, 15 if page.has("step") else 18, from)
				if needs > wide:
					check("%s, %s: the keys fit their column" % [page.name, row[-2]], false, [text, needs, wide])
	check("the pages have room for everything", true)
