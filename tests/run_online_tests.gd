extends SceneTree
## Two real games on this computer play each other over the network, by pressing keys: a lobby, its code, fighters,
## a stage, a match over a bad line, a rematch, goodbye, and then each watches the replay that his own game has saved.
## This one is the host and starts the other one itself. They have to find each other through a small meeting place, as
## over the internet: the friend does not look in the house. Run:
##   Godot --headless --path . --script res://tests/run_online_tests.gd

const SlowWire := preload("res://tests/slow_wire.gd")
const Code := preload("res://net/code.gd")
const FakeMeeting := preload("res://tests/fake_meeting.gd")
const KEYS := -1

var main
var m
var o
var passed := 0
var failed := 0
var guest := false
var told := {}
var there
var rng := RandomNumberGenerator.new()


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	if not guest or not ok:
		print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])
	if guest:
		told[what] = ok


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	m = main.menus
	o = main.online
	var args := OS.get_cmdline_user_args()
	guest = args.size() == 5
	_run.call_deferred(args)


func _run(args: Array) -> void:
	o.make_wire = func(): return SlowWire.new()
	o.how.open_router = false
	if guest:
		o.how.ports = []
		_use_meeting(int(args[3]), int(args[4]))
	else:
		there = FakeMeeting.new()
		there.open()
		physics_frame.connect(there.tick)
		_use_meeting(there.port, there.address_port)
	main.data.settings.ko_slow_motion = true
	# Each brings other options along.
	main.data.settings.tap_jump = guest
	main.data.settings.input_buffer_frames = 6 if guest else 2
	main.replays.folder = "user://online_replay_test_%d" % OS.get_process_id()
	await frames(10)
	if guest:
		await _be_guest(args[1], args[2])
	else:
		await _be_host()
	for f in DirAccess.get_files_at(main.replays.folder) if DirAccess.dir_exists_absolute(main.replays.folder) else []:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(main.replays.folder.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.replays.folder))
	print("\n%d passed, %d failed" % [passed, failed])
	if there:
		physics_frame.disconnect(there.tick)
		there.close()
	# Closes the game properly, music and all.
	main.queue_free()
	await frames(5)
	# The sound thread needs a moment of real time to let go of the last song.
	OS.delay_msec(200)
	await frames(2)
	quit(1 if failed else 0)


func _use_meeting(port: int, address_port: int) -> void:
	o.how.meeting_places = ["http://127.0.0.1:%d" % port]
	o.how.address_servers = [["127.0.0.1", address_port]]


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## Waits until this is so, for so many seconds at most.
func until(what: String, is_so: Callable, seconds := 8.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not is_so.call() and Time.get_ticks_msec() < end:
		await physics_frame
	var ok: bool = is_so.call()
	check(what, ok, [o.state, m.screen, o.note, "" if o.link == null else o.link.state, m.picks])
	return ok


func press(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.unicode = code if code < 256 else 0
	e.pressed = down
	Input.parse_input_event(e)


func key(code: int) -> void:
	press(code, true)
	await frames(2)
	press(code, false)
	await frames(2)


func choose(text: String) -> void:
	var at: int = m.rows().find_custom(func(r): return r.text == text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, m.rows().map(func(r): return r.text))
	m._row[m.screen] = maxi(at, 0)
	await key(KEY_ENTER)


## Presses all kinds of keys, like somebody who has never held a controller.
func mash(seconds: float) -> void:
	var keys := []
	for action in ["left", "right", "up", "down", "attack", "special", "jump", "shield", "grab"]:
		keys.append(main.controls.key_code(main.controls.names("keyboard", action)[0]))
	var held := []
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and o.state == "playing":
		if held.size() > 2 or held and rng.randf() < 0.4:
			press(held.pop_front(), false)
		else:
			var k: int = keys[rng.randi() % keys.size()]
			if not k in held:
				press(k, true)
				held.append(k)
		await frames(1 + rng.randi() % 6)
	for k in held:
		press(k, false)


func sound_is_fine() -> bool:
	return main.sounds.played.size() > 8


## How a match has ended, as it stands in the world.
func the_end() -> Array:
	var v = main.world.versus
	return [v.winner, v.places.duplicate(), v.tally.duplicate(true), v.played, v.quit.duplicate(), main.world.fighters.map(func(f): return [f.character.id, f.percent])]


## Once we are home again: the replay this game has saved, to its end.
func watch_again(path: String, end: Array, called: Array, side: int) -> void:
	check("the match online was saved", FileAccess.file_exists(path), path)
	check("and can be watched", main.watch(path) and main.mode == "replay" and m.screen == "watch")
	if main.playback.tape == null:
		return
	var h: Dictionary = main.playback.tape.head
	check("with everybody's name, and it knows which side was ours", main.player_names == called and h.me == side, [main.player_names, h.me])
	check("and everybody's own options", main.world.fighters.map(func(f): return f.habit("tap_jump")) == h.habits.map(func(q): return q.tap_jump))
	main.playback.go_to(h.frames)
	await until("it plays to the end", func(): return main.playback._goal < 0, 12.0)
	check("and is the match that was played", not main.playback.is_lost and the_end() == end and main.world.frame == h.frames, [main.playback.is_lost, main.world.frame, h.frames, the_end(), end])
	check("somebody was knocked out in it, or left", h.kos.size() + main.world.versus.quit.count(true) > 0, h.kos)
	main.leave_replay()
	check("then we are in the list of replays", m.screen == "replays" and m._tapes.any(func(t): return t.path == path), m.screen)
	main.to_title()


# --- The host ---

func _be_host() -> void:
	rng.seed = 7
	check("the title offers to play online", m.rows().any(func(r): return r.text == "ONLINE"))
	await choose("ONLINE")
	check("there you can make a lobby or join one", m.screen == "online" and m.rows().size() == 4, m.screen)
	await choose("MAKE A LOBBY")
	check("the lobby is open", m.screen == "lobby" and o.state == "hosting", [m.screen, o.state])
	check("it has a code of five letters at once", o.code.length() == 5 and Code.tidy(o.code) == o.code, o.code)
	var first: String = o.code
	await choose("CLOSE THE LOBBY")
	check("a closed lobby is gone", o.state == "off" and o.finder == null and m.screen == "online", [o.state, m.screen])
	await choose("MAKE A LOBBY")
	check("the next one has another code", o.code != first, o.code)
	await until("it can be found", func(): return o.finder and o.finder.is_open())
	var file := OS.get_user_data_dir().path_join("online_test_%d.json" % OS.get_process_id())
	var other := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/run_online_tests.gd", "--", "guest", o.code, file, str(there.port), str(there.address_port)])
	if not await until("a friend with the code gets in", func(): return o.state == "lobby", 35.0):
		OS.kill(other)
		return
	check("they have met at the meeting place, where the host stays for others", there.said.size() >= 2 and o.finder != null and not o.finder.is_found, there.said.size())
	check("both choose their fighters now", m.screen == "select" and m.picking_for == "online", m.screen)
	check("the left one is ours", m.who_is(0) == "YOU" and m.who_is(1) == "FRIEND")
	# One stock and a hard hit: that is quick.
	await key(KEY_TAB)
	check("the host sets the rules", m.screen == "rules")
	main.rules.stocks = 1
	main.rules.launch_rate = 1.5
	main.rules.set_length = 3
	await key(KEY_ESCAPE)
	await key(KEY_RIGHT)
	while m.worn()[0] != 3:
		await key(KEY_C)
	await key(KEY_ENTER)
	check("ready", m.picks[0].ready and m.picks[0].id == "halvard" and m.picks[0].color == 3, m.picks[0])
	await until("the friend is ready, as a fighter of their own", func(): return m.picks[1].ready and m.picks[1].id == "yuzu")
	check("in colours of their own", m.picks[1].color == 2 and m.worn() == [3, 2], m.picks)
	await key(KEY_ENTER)
	check("the host picks the stage", m.screen == "stage")
	await frames(12)
	check("and is still connected", o.link.peers.size() == 1 and o.link.peers[0].state == "joined")
	while m._stages()[m._stage_at] != "springs":
		await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await until("the match begins", func(): return o.state == "playing")
	check("on the chosen stage, with both fighters", main.data.stage.id == "springs" and main.world.fighters.map(func(f): return f.character.id) == ["halvard", "yuzu"])
	check("and wear what they chose", main.colors == [3, 2], main.colors)
	check("each with their own options", not main.world.fighters[0].habit("tap_jump") and main.world.fighters[1].habit("tap_jump") and main.world.fighters[1].habit("input_buffer_frames") == 6)
	check("no computer plays along", main.cpus == [null, null])
	await until("the count is over", func(): return main.world.versus.phase == "play")
	await key(KEY_ESCAPE)
	var was: int = main.world.frame
	await frames(20)
	check("the menu does not stop the match", m.screen == "pause" and main.world.frame > was + 12 and not main.paused, [m.screen, main.world.frame - was])
	await key(KEY_ESCAPE)
	await mash(9.0)
	# The friend's presses go out after one frame already, so they always come too late here.
	check("frames were played again", o.roll.rollbacks > 20, o.roll.rollbacks)
	check("our own wait as long as the line asks for", o.roll.delay in [3, 4], o.roll.delay)
	check("the two games never differed", o.roll.epoch == 0, o.roll.epoch)
	check("sounds are heard", sound_is_fine(), main.sounds.played)
	check("and so are the fighters", main.sounds.voices.said.any(func(n): return "gesture" in n[0]), main.sounds.voices.said)
	print("        rollbacks %d, deepest %d, again %d of %d, stalled %d, sat out %d, delay %d, ping %d" % [o.roll.rollbacks, o.roll.deepest, o.roll.played_again, main.world.frame, o.roll.stalled, o.roll.sat_out, o.roll.delay, o.ping_ms()])
	# Off the stage, until it is over.
	var left: int = main.controls.key_code(main.controls.names("keyboard", "left")[0])
	press(left, true)
	await until("somebody falls and the match is over", func(): return main.world.versus.phase == "over" or o.state != "playing", 14.0)
	press(left, false)
	await until("the results come up", func(): return m.screen == "results")
	var result := [main.world.versus.winner, main.world.versus.tally, main.wins, main.world.versus.played]
	var end := the_end()
	var saved: String = main.replays.last
	await frames(50)
	await key(KEY_TAB)
	check("the replay has to wait until we are home again", m.screen == "results" and main.mode == "versus", m.screen)
	await choose("NEXT MATCH")
	check("the host waits for the friend", o.wants[0] == "rematch" or o.state != "results")
	await until("the next match begins when both want it", func(): return o.state == "playing", 10.0)
	check("the score of the set is kept", main.wins == result[2] and main.wins.max() == 1, main.wins)
	await until("the friend leaves in the middle, and we are back in the lobby", func(): return o.state == "hosting" and m.screen == "lobby", 12.0)
	check("and are told in words", o.note == "Your friend has left. The lobby is still open", o.note)
	check("the rules are still ours", main.rules.stocks == 1)
	check("the code still works", o.finder != null and o.finder.is_open() and o.link.state == "open" and o.link.peers.is_empty())
	await choose("CLOSE THE LOBBY")
	check("until we close it", o.state == "off" and m.picks[0].id == "flak" and m.picks[1].source == m.CPU, [o.state, m.picks])
	await until("the friend's game has said how it went", func(): return FileAccess.file_exists(file) and JSON.parse_string(FileAccess.get_file_as_string(file)) != null)
	var said = JSON.parse_string(FileAccess.get_file_as_string(file))
	if said is Dictionary:
		check("both saw the same end", JSON.stringify(said.result) == JSON.stringify(JSON.parse_string(JSON.stringify(result))), [said.result, result])
		for what in said.told:
			check("friend: " + what, said.told[what])
		print("        friend: ", said.line)
		DirAccess.remove_absolute(file)
	await watch_again(saved, end, ["YOU", "FRIEND"], 0)
	check("a match of a few seconds was not saved", main.replays._files().size() == 1, main.replays._files())


# --- The friend ---

func _be_guest(code: String, file: String) -> void:
	main.data.settings.online_delay_frames = 1
	rng.seed = 8
	await choose("ONLINE")
	await choose("JOIN WITH A CODE")
	check("a place to type the code in", m.screen == "join")
	for letter in "AB":
		await key(letter.unicode_at(0))
	await key(KEY_BACKSPACE)
	await key(KEY_BACKSPACE)
	check("letters can be taken back", m.entered() == "", m.entered())
	await key(KEY_O)
	check("a letter that is in no code is explained", m.entered() == "" and "never have" in o.note, [m.entered(), o.note])
	for letter in "WASD":
		await key(letter.unicode_at(0))
	check("letters that mean something else in menus are letters here", m.entered() == "WASD" and m._entry.at == 4 and o.note == "", [m.entered(), o.note])
	await key(KEY_ENTER)
	check("four letters are not enough", o.state == "off" and m.screen == "join", o.state)
	await key(KEY_J if code != "WASDJ" else KEY_K)
	o.how.nobody_after_ms = 3000
	await key(KEY_ENTER)
	check("we look for that lobby", o.state == "joining", o.state)
	await key(KEY_X)
	check("while looking, keys change nothing", m.entered().begins_with("WASD") and m._entry.at == 4)
	await until("a wrong code leads nowhere, and we are told", func(): return o.state == "off" and "no lobby with this code" in o.note)
	check("the code is still there to be corrected", m.screen == "join" and m.entered().begins_with("WASD"), [m.screen, m.entered()])
	for i in 5:
		await key(KEY_BACKSPACE)
	check("backspace takes all of it back", m.entered() == "" and m._entry.at == 0, [m.entered(), m._entry.at])
	for letter in code.to_lower():
		await key(letter.to_upper().unicode_at(0))
	check("the friend's code is typed in", m.entered() == code, [m.entered(), code])
	await key(KEY_ENTER)
	await until("the code leads into the lobby", func(): return o.state == "lobby")
	check("we are on the right", m.who_is(1) == "YOU" and m.who_is(0) == "FRIEND" and o.me == 1)
	await key(KEY_TAB)
	check("only the host changes the rules", m.screen == "select", m.screen)
	while m.picks[1].id != "yuzu":
		await key(KEY_RIGHT)
	check("our fighter moves, not the other one", m.picks[0].id != "yuzu", m.picks[0].id)
	while m.worn()[1] != 2:
		await key(KEY_C)
	check("we change our clothes", m.picks[1].color == 2, m.picks)
	await key(KEY_ENTER)
	await until("the host is ready", func(): return m.picks[0].ready)
	check("the host's rules count", main.rules.stocks == 1 and main.rules.set_length == 3, main.rules)
	await key(KEY_ENTER)
	check("the stage is not ours to pick", m.screen in ["select", ""], m.screen)
	await until("the match begins", func(): return o.state == "playing")
	check("both wear the same here as there", main.colors == [3, 2], main.colors)
	await until("the count is over", func(): return main.world.versus.phase == "play")
	await mash(10.0)
	check("the two games never differed", o.roll.epoch == 0, o.roll.epoch)
	var line := "rollbacks %d, deepest %d, again %d of %d, stalled %d, sat out %d, delay %d, ping %d" % [o.roll.rollbacks, o.roll.deepest, o.roll.played_again, main.world.frame, o.roll.stalled, o.roll.sat_out, o.roll.delay, o.ping_ms()]
	await until("the results come up", func(): return m.screen == "results", 20.0)
	var result := [main.world.versus.winner, main.world.versus.tally, main.wins, main.world.versus.played]
	var end := the_end()
	var saved: String = main.replays.last
	await frames(100)
	await choose("NEXT MATCH")
	await until("the next match begins", func(): return o.state == "playing" and main.world.versus.phase == "count", 10.0)
	await frames(60)
	await key(KEY_ESCAPE)
	await choose("LEAVE THE MATCH")
	check("back on the title", m.screen == "title" and o.state == "off", [m.screen, o.state])
	check("with our own rules", main.rules.stocks == 3 and main.rules.launch_rate == 1.0, main.rules)
	await watch_again(saved, end, ["FRIEND", "YOU"], 1)
	check("our own rules are still there", main.rules.stocks == 3 and main.rules.launch_rate == 1.0, main.rules)
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"result": result, "told": told, "line": line}))
	f.close()
	await frames(5)
