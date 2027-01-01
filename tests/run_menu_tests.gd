extends SceneTree
## Starts the real game and plays through it by pressing keys: title, fighter select, rules, a match, pause,
## results, the next match, and training.

const Menus := preload("res://view/menus.gd")
const KEYS := -1
const OLD_CHOICES := "user://test_old_choices.json"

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
	# The player's own choices stay as they are.
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## Presses a real key for a few frames.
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


func _run() -> void:
	m = main.menus
	await frames(20)
	check("the game opens on its title", m.screen == "title" and main.mode == "title", [m.screen, main.mode])
	check("it is called Anthro Brawl", ProjectSettings.get_setting("application/config/name") == "Anthro Brawl")
	var was: int = main.world.frame
	await frames(30)
	check("two computer players fight behind it", main.world.frame > was and main.cpus[0] != null and main.cpus[1] != null)

	await _rules()
	await _to_a_match()
	await _pause()
	await _to_the_end()
	await _set_of_three()
	await _two_controllers()
	await _quick_taps()
	await _training()
	await _sounds()
	await _first_frame_of_a_charge()
	await _portraits()
	# Let the last sounds go before the program ends.
	main.queue_free()
	await frames(20)
	# The sound thread needs a moment of real time to let go of the last song.
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


## How far a bone in a picture of a fighter has turned from the way the model is made.
func _turned(set_: Dictionary, bone: String) -> float:
	var s: Skeleton3D = set_.holder.find_children("*", "Skeleton3D", true, false)[0]
	var b := s.find_bone(bone)
	return rad_to_deg(s.get_bone_pose(b).basis.get_rotation_quaternion().angle_to(s.get_bone_rest(b).basis.get_rotation_quaternion()))


## The pictures in the menus and on the players' cards. The model is made with shut eyes and an open mouth.
func _portraits() -> void:
	var p = main.portraits
	for id in main.data.settings.roster:
		p.live(0, id)
		p._live[0].mood = "focus"
		await frames(30)
		# Somebody may still be speaking, and that is what mouths are for.
		main.sounds.voices.hush()
		await frames(10)
		check("%s looks out of his picture with open eyes" % id, _turned(p._live[0], "lid_up.L") > 8.0, _turned(p._live[0], "lid_up.L"))
		check("...and keeps his mouth shut", _turned(p._live[0], "jaw") > 18.0, _turned(p._live[0], "jaw"))
	p.show_off(0)
	var widest := 99.0
	for i in 60:
		await frames(1)
		widest = minf(widest, _turned(p._live[0], "jaw"))
	check("...until he shows off", widest < 14.0, widest)
	p.rest()
	for id in ["flak", "halvard", "yuzu", "talon", "bruno", "trotter"]:
		p.card(1, id, p._live[0].face)
		var set_: Dictionary = p._cards[1]
		var s: Skeleton3D = set_.holder.get_child(0).find_children("*", "Skeleton3D", true, false)[0]
		s.force_update_all_bone_transforms()
		var head: Vector3 = set_.holder.get_child(0).transform * (s.get_parent().transform * s.get_bone_global_pose(s.find_bone("head")).origin)
		check("the card shows the head of %s right after a change" % id, absf(set_.camera.position.y - head.y - 0.16 * float(load("res://view/face.gd").eyes_of(id).get("portrait_far", 1.0))) < 0.02, [set_.camera.position.y, head.y])
	# Struck in the very frame his rush began: the sound comes when the move is gone.
	main.world.fighters[0].move = {}
	main.sounds._hear_event({"type": "rush", "x": 0.0, "y": 0.0, "fighter": 0})
	await frames(2)


func _rules() -> void:
	check("the title begins on a real match", m.rows()[m._row.title].text == "VERSUS", m._row)
	for i in 3:
		await key(KEY_DOWN)
	check("the arrow keys go down the rows", m.rows()[m._row.title].text == "TRAINING", m._row)
	m.stand_on("VERSUS")
	await key(KEY_ENTER)
	check("Enter opens the fighter select", m.screen == "select", m.screen)
	await key(KEY_TAB)
	check("and from there Tab opens the rules", m.screen == "rules", m.screen)
	check("three stocks and eight minutes to begin with, and no teams", main.rules.stocks == 3 and main.rules.minutes == 8 and not main.rules.teams and not main.rules.team_damage, main.rules)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_RIGHT)
	check("right adds a stock", main.rules.stocks == 4, main.rules.stocks)
	for i in 4:
		await key(KEY_LEFT)
	check("left takes them away, down to endless", main.rules.stocks == 0, main.rules.stocks)
	m._row.rules = 3
	for i in 8:
		m.act(KEYS, "left")
	check("without stocks there has to be a timer", main.rules.minutes == 0 and main.rules.stocks == 3 or main.rules.minutes > 0, main.rules)
	for row in [0, 1, 4, 5, 6, 7]:
		var before: String = m.rows()[row].text + m.rows()[row].value
		m._row.rules = row
		m.act(KEYS, "right")
		check("%s can be changed" % m.rows()[row].text.to_lower(), m.rows()[row].text + m.rows()[row].value != before)
	choose("BACK TO THE USUAL RULES")
	check("and everything goes back to usual at once", main.rules == main.data.rules and m.many == 2, [main.rules, m.many])
	await key(KEY_ESCAPE)
	check("Escape goes back to the fighter select", m.screen == "select", m.screen)
	await key(KEY_ESCAPE)
	check("and once more to the title", m.screen == "title", m.screen)


func _to_a_match() -> void:
	choose("VERSUS")
	check("versus opens the fighter select", m.screen == "select" and m.picking_for == "versus", m.screen)
	check("the computer waits on the other side", m.picks[1].source == Menus.CPU)
	m.picks[0].id = "flak"
	m.picks[1].id = "halvard"
	await key(KEY_RIGHT)
	check("right moves to the next fighter", m.picks[0].id == "halvard", m.picks[0].id)
	await key(KEY_ENTER)
	check("Enter picks him", m.picks[0].ready)
	await key(KEY_LEFT)
	check("then the same keys choose for the computer", m.picks[1].id == "flak" and m.picks[0].id == "halvard", m.picks)
	await key(KEY_UP)
	check("and up raises its level", m.picks[1].level == 6, m.picks[1].level)
	await key(KEY_ESCAPE)
	check("Escape takes the own pick back", not m.picks[0].ready and m.screen == "select")
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	check("both are ready", m.picks[0].ready and m.picks[1].ready)
	await key(KEY_ENTER, 6)
	check("one more press asks for the stage", m.screen == "stage", m.screen)
	await key(KEY_ENTER, 6)
	check("and the next one starts the match", main.mode == "versus" and not m.is_open(), [main.mode, m.screen])
	var v = main.world.versus
	check("with the rules as they stand", v.stocks == [3, 3] and v.time_text() == "8:00", [v.stocks, v.time_text()])
	check("the fighters are the ones picked", main.world.fighters[0].character.id == "halvard" and main.world.fighters[1].character.id == "flak")
	check("the computer plays only the second one", main.cpus[0] == null and main.cpus[1] != null and main.cpus[1].level == 6)
	check("the numbers for testing are hidden", not main.hud.visible and main.match_hud.visible and main.world.training.is_empty())
	await frames(130)
	check("after the count it is on", v.phase == "play", v.phase)
	var before: String = main.world.fighters[0].character.id
	await key(KEY_9)
	await key(KEY_T)
	check("the testing keys do nothing in a match", main.world.fighters[0].character.id == before and main.world.training.is_empty())


func _pause() -> void:
	await key(KEY_ESCAPE)
	check("Escape pauses", m.screen == "pause" and main.paused, m.screen)
	var was: int = main.world.versus.clock
	await frames(20)
	check("and the clock stands still", main.world.versus.clock == was, was - main.world.versus.clock)
	# U is also the attack button.
	var e := InputEventKey.new()
	e.physical_keycode = KEY_U
	e.pressed = true
	m._row.pause = 0
	Input.parse_input_event(e)
	await frames(3)
	check("resume goes on", not m.is_open() and not main.paused)
	await frames(8)
	check("the press that closed the menu is no attack", main.world.fighters[0].pad.buttons & 16 == 0 and main.world.fighters[0].move_id == "", main.world.fighters[0].move_id)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(3)


func knock_out(i: int) -> void:
	var f = main.world.fighters[i]
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = 260.0
	f.y = 20.0
	await frames(3)


func _to_the_end() -> void:
	main.cpus[1] = null
	for i in 3:
		await knock_out(1)
		if i < 2:
			await frames(90)
	check("three knockouts end it", main.world.versus.phase == "over" and main.world.versus.winner == 0, main.world.versus.phase)
	check("the picture stays on the winner for a moment", not m.is_open())
	await frames(260)
	check("then the results come up", m.screen == "results", m.screen)
	check("they name the winner", m._result.winner == 0 and m._result.sides[0].stocks == 3 and m._result.sides[1].stocks == 0, m._result)
	await frames(60)
	choose("REMATCH")
	await frames(3)
	check("rematch starts afresh with the same fighters", main.mode == "versus" and main.world.versus.stocks == [3, 3] and main.world.fighters[0].character.id == "halvard" and not m.is_open())


func _set_of_three() -> void:
	main.rules.stocks = 1
	main.rules.set_length = 3
	main.begin_versus(m.picks)
	for n in 3:
		main.cpus[1] = null
		await frames(128)
		await knock_out(0 if n == 1 else 1)
		await frames(260)
		check("after match %d of the set" % (n + 1), m.screen == "results" and main.wins == [[1, 0], [1, 1], [2, 1]][n], [m.screen, main.wins])
		await frames(50)
		if n < 2:
			choose("NEXT MATCH")
			await frames(2)
	check("two wins decide a best of three", m.rows()[0].text == "REMATCH", m.rows()[0].text)
	main.rematch()
	check("and the next one starts from nothing", main.wins == [0, 0], main.wins)
	m.close()
	main.rules = main.data.rules.duplicate()


## Gamepads cannot be plugged in here, so their presses come in as the menu gets them.
func _two_controllers() -> void:
	m.pick_fighters("versus")
	m._touched = false
	m.picks[1].source = Menus.CPU
	m.act(KEYS, "right")
	check("the keyboard has the left side", m.picks[0].source == KEYS)
	m.act(1, "ok")
	check("a second controller joins on the right", m.picks[1].source == 1, m.picks[1].source)
	var mine: String = m.picks[0].id
	m.act(1, "right")
	check("and only moves its own fighter", m.picks[0].id == mine)
	m.act(1, "ok")
	for i in 3:
		m.act(KEYS, "ok")
	await frames(3)
	check("then it is one against one", main.mode == "versus" and main.cpus == [null, null] and main.devices.seats == [[KEYS], [1]], [main.cpus, main.devices.seats])
	main.to_title()
	m.pick_fighters("versus")
	m.act(1, "back")
	check("B on the right gives the side back to the computer", m.picks[1].source == Menus.CPU, m.picks[1].source)


## If the game stutters, a key can go down and up again before the next picture. It counts all the same, and only once.
func _quick_taps() -> void:
	main.to_title()
	m.pick_fighters("versus")
	await frames(4)
	var roster: Array = main.data.settings.roster
	var at: int = roster.find(m.picks[0].id)
	var tap := func(code: int, ways: Array) -> void:
		for down in ways:
			var e := InputEventKey.new()
			e.physical_keycode = code
			e.keycode = code
			e.pressed = down
			Input.parse_input_event(e)
		Input.flush_buffered_events()
	tap.call(KEY_RIGHT, [true, false])
	await frames(4)
	check("a tap between two pictures counts", m.picks[0].id == roster[(at + 1) % roster.size()], [roster[at], m.picks[0].id])
	tap.call(KEY_RIGHT, [true, false, true, false])
	await frames(4)
	check("two of them count twice", m.picks[0].id == roster[(at + 3) % roster.size()], [roster[at], m.picks[0].id])
	tap.call(KEY_RIGHT, [true])
	m._process(0.8)
	check("a press that is still held counts once, however long the picture takes", m.picks[0].id == roster[(at + 4) % roster.size()], [roster[at], m.picks[0].id])
	await frames(20)
	tap.call(KEY_RIGHT, [false])
	await frames(2)
	check("...and then again and again", m.picks[0].id != roster[(at + 4) % roster.size()], [roster[at], m.picks[0].id])


func _training() -> void:
	main.to_title()
	choose("TRAINING")
	choose("FREE TRAINING")
	m.picks[0].id = "talon"
	m.picks[1].id = "yuzu"
	for i in 4:
		m.act(KEYS, "ok")
	await frames(5)
	check("training starts with both fighters as chosen", main.mode == "training" and main.world.fighters[0].character.id == "talon" and main.world.fighters[1].character.id == "yuzu", main.mode)
	check("with a dummy and no match", not main.world.training.is_empty() and main.world.versus == null and main.hud.visible)
	await key(KEY_9)
	check("the testing keys work there", main.world.fighters[0].character.id == "yuzu", main.world.fighters[0].character.id)
	await key(KEY_P)
	check("P still stops time for single frames", main.paused and not m.is_open())
	await key(KEY_P)
	await key(KEY_ESCAPE)
	check("and Escape opens the menu", m.screen == "pause", m.screen)
	choose("CONTROLS")
	check("the controls can be read from there", m.screen == "controls" and main.help.visible)
	m.act(KEYS, "back")
	check("and back", m.screen == "pause" and not main.help.visible, m.screen)
	choose("MAIN MENU")
	check("main menu is the title again", m.screen == "title" and main.mode == "title")


func _sounds() -> void:
	var s = main.sounds
	var missing := []
	var used := RegEx.create_from_string("(?:_hear|play)\\(\"([a-z_]+)\"")
	for file in ["res://view/sounds.gd"]:
		for hit in used.search_all(FileAccess.get_file_as_string(file)):
			if not s.has(hit.get_string(1)) and hit.get_string(1) != "menu_":
				missing.append(hit.get_string(1))
	for id in s.FEET.values() + ["grab", "escape", "tech", "shield_break", "counter", "leap", "shot", "reflect", "ko", "count", "go", "game", "revive", "hit_slash", "hit_tip", "hit_light", "hit_medium", "hit_heavy", "swing_light", "swing_heavy", "swing_sword", "menu_move", "menu_ok", "menu_back", "menu_pick"]:
		if not s.has(id):
			missing.append(id)
	for id in main.data.settings.roster:
		for move in main.GameData.load_character(id).moves.values():
			for sound in move.get("sounds", []):
				if not s.has(sound[1]):
					missing.append(sound[1])
	check("every sound the game asks for exists", missing.is_empty(), missing)
	main.begin_training("flak", "halvard")
	var f = main.world.fighters[0]
	var g = main.world.fighters[1]
	f._stand_on(0)
	f._set_state("wait", 0)
	f.x = -7.0
	g.x = 0.0
	s.played.clear()
	await frames(4)
	await key(KEY_U)
	await frames(12)
	check("a jab that lands is heard", "swing_light" in s.played and "hit_light" in s.played, s.played)
	main.sounds.set_volume(0)
	check("volume 0 is silence", AudioServer.is_bus_mute(AudioServer.get_bus_index("Sounds")))
	main.sounds.set_volume(main.data.settings.volume)
	await _voices()


## The fighters have a volume of their own, and let themselves be heard when they are picked.
func _voices() -> void:
	var v = main.sounds.voices
	main.to_title()
	await frames(2)
	m.go_to("options")
	var row: Array = m.rows().filter(func(r): return r.text == "VOICES")
	check("the options have the voices", row.size() == 1 and "voice_volume" in main.KEPT_OPTIONS)
	v.said.clear()
	row[0].turn.call(-10)
	check("they can be turned off", main.data.settings.voice_volume == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Voices")) and m.rows().filter(func(r): return r.text == "VOICES")[0].value == "Off")
	row[0].turn.call(7)
	check("...and whoever turns them up hears one", main.data.settings.voice_volume == 7 and v.said.size() == 2 and "heavy" in v.said[1][0], v.said)
	main.to_title()
	m.pick_fighters("versus")
	await frames(2)
	v.hush()
	v.said.clear()
	m.act(KEYS, "ok")
	check("a fighter says something when he is picked", v.said.size() == 1 and (m.picks[0].id + "_pick") in v.said[0][0], v.said)
	check("...and his mouth moves with it", v.mouth(0) >= 0.0, v.mouth(0))
	v.say(["flak_light_1", 0.0, 1.0, 0])
	check("he does not grunt into his own sentence", v.said.size() == 1, v.said)
	v.say(["talon_pick_1", 0.0, 1.0, 1])
	check("the next one lets him finish", v.said.size() == 1 and v._queue.size() == 1, [v.said, v._queue])
	v._throats[0][0].stop()
	v.converse(1.0)
	check("...and then it is his turn", v.said.size() == 2 and v.said[1][0] == "talon_pick_1" and v._queue.is_empty(), [v.said, v._queue])
	v.say(["flak_gesture_1", 0.0, 1.0, 0])
	v.converse(1000.0)
	check("nobody waits forever for a turn", v.said.size() == 2 and v._queue.is_empty(), [v.said, v._queue])
	v.say(["bruno_hard_1", 0.0, 1.0, 2])
	check("pain does not wait", v.said.size() == 3, v.said)
	var file := FileAccess.open(OLD_CHOICES, FileAccess.WRITE)
	file.store_string(JSON.stringify({"options": {"volume": 0}}))
	file.close()
	main.choices_path = OLD_CHOICES
	main._recall_choices()
	check("whoever played without sound before there were voices is not shouted at", main.data.settings.voice_volume == 0)
	main.data.settings.voice_volume = 7
	main.data.settings.volume = 7
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD_CHOICES))
	main.choices_path = ""
	main.to_title()
	await frames(2)


## A charge that connects, or a dive that lands, on its very first frame is in another move before it is drawn.
func _first_frame_of_a_charge() -> void:
	main.begin_training("talon", "halvard")
	await frames(3)
	var f = main.world.fighters[0]
	for case in ["sspecial", "dspecial"]:
		f.respawn()
		f._stand_on(0)
		f._set_state("wait", 0)
		f._choose(case)
		f.change_state("attack", 0)
		main.world.events.assign([{"type": "rush", "x": f.x, "y": f.y, "fighter": 0}, {"type": "reflect", "x": f.x, "y": f.y}])
		f.move = f.character.moves.sspecial_hit
		var before: int = main.effects._sparks.size()
		main.effects.tick()
		# An error on the first event would swallow the second.
		check("the effects survive a %s that is over at once" % case, main.effects._sparks.size() > before)
