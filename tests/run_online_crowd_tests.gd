extends "res://tests/run_online_tests.gd"
## Four real games on this computer, over the network: three friends with one code, a match for four in which one leaves,
## a rematch for three while he comes back and waits, and the lobby again with all of them. The host starts the others.
## With "crash" at the end: one leaves the select, the game of another one breaks off in the middle of the match, and the
## last one goes after it. With "teams" it is the first course again as a team battle: two change sides in the lobby.
##   Godot --headless --path . --script res://tests/run_online_crowd_tests.gd [-- crash|teams]

const HERE_FILE := "res://tests/run_online_crowd_tests.gd"
## Everything that is checked after a match, on every computer.
var ends: Array = []


func how_it_ended() -> Array:
	var v = main.world.versus
	return [v.winner, v.places, v.tally, v.played, v.quit, main.wins]


func _run(args: Array) -> void:
	# Whatever goes wrong, no game of this test stays behind.
	create_timer(75.0).timeout.connect(quit.bind(1))
	await super._run(args)


func walk_off(seconds := 14.0) -> void:
	var left: int = main.controls.key_code(main.controls.names("keyboard", "left")[0])
	press(left, true)
	await until("the match is over", func(): return main.world.versus.phase == "over" or o.state != "playing", seconds)
	press(left, false)


func enter(code: String) -> void:
	for letter in code:
		await key(letter.unicode_at(0))
	await key(KEY_ENTER)


func pick(id: String, color: int) -> void:
	for i in 4:
		if m.picks[o.me].id != id:
			await key(KEY_RIGHT)
	for i in 5:
		if m.worn()[o.me] != color:
			await key(KEY_C)
	await key(KEY_ENTER)


# --- The host ---

func _be_host() -> void:
	rng.seed = 7
	var crash := "crash" in OS.get_cmdline_user_args()
	var teams := "teams" in OS.get_cmdline_user_args()
	await choose("ONLINE")
	await choose("MAKE A LOBBY")
	await until("the lobby can be found", func(): return o.finder and o.finder.is_open())
	var files := []
	var others := []
	for i in 3:
		files.append(OS.get_user_data_dir().path_join("%s_test_%d_%d.json" % ["crash" if crash else "teams" if teams else "crowd", OS.get_process_id(), i + 1]))
		others.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", HERE_FILE, "--", "guest", o.code, files[i], str(there.port), str(there.address_port)]))
	if not await until("three friends get in with the same code", func(): return o.friends.size() == 3 and m.picks.size() == 4, 35.0):
		for other in others:
			OS.kill(other)
		return
	if crash:
		await _lose_them(files)
		return
	check("all sit in the select", m.screen == "select" and range(4).map(func(i): return m.who_is(i)) == ["YOU", "P2", "P3", "P4"], m.screen)
	main.rules.stocks = 1
	main.rules.launch_rate = 1.5
	main.rules.set_length = 5
	main.rules.teams = teams
	main.rules.team_damage = teams
	if teams:
		check("whoever comes sits where somebody is missing", sides() == [0, 1, 0, 1], sides())
	o.tell_rules()
	await pick("halvard", 1)
	await until("everybody is ready", func(): return m._all_ready() and (not teams or sides() == [0, 0, 1, 1]))
	check("two who want the same clothes get different ones", m.picks.filter(func(p): return p.id == "halvard").size() == 2 and m.worn().size() == 4 and range(4).all(func(i): return range(i).all(func(k): return m.picks[i].id != m.picks[k].id or m.worn()[i] != m.worn()[k])), [m.picks, m.worn()])
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	await until("the match begins for all four", func(): return o.state == "playing" and main.world.fighters.size() == 4)
	check("everybody is called by his place", main.player_names == ["YOU", "P2", "P3", "P4"], main.player_names)
	if teams:
		check("two against two, as they have chosen", main.in_teams() and main.world.versus.team == [0, 0, 1, 1] and main.world.versus.rules.team_damage, main.world.versus.team)
	check("every fighter is played by one computer", o.friends.map(func(f): return f.side) == [1, 2, 3] and main.cpus.all(func(q): return q == null))
	await until("the count is over", func(): return main.world.versus.phase == "play")
	await mash(4.0)
	await until("one leaves in the middle, and the others play on", func(): return main.world.versus.quit.count(true) == 1 and o.friends.size() == 2, 10.0)
	check("he is out in the match", main.world.versus.is_beaten(3) and main.world.versus.quit[3] and (teams or main.world.versus.places.max() >= 3 or main.world.versus.phase == "over"), main.world.versus.places)
	print("        rollbacks %d, deepest %d, again %d of %d, stalled %d, sat out %d, delay %d, ping %d" % [o.roll.rollbacks, o.roll.deepest, o.roll.played_again, main.world.frame, o.roll.stalled, o.roll.sat_out, o.roll.delay, o.ping_ms()])
	check("the games never differed", o.roll.epoch == 0, o.roll.epoch)
	await walk_off()
	await until("the results come up", func(): return m.screen == "results")
	ends.append(how_it_ended())
	var end := the_end()
	var saved: String = main.replays.last
	check("...for all who began", m._result.sides.size() == 4)
	await frames(50)
	await choose("NEXT MATCH")
	await until("the rest wants the next match too", func(): return o.state == "playing" and main.world.fighters.size() == 3, 10.0)
	if teams:
		check("...on the same sides", main.world.versus.team == [0, 0, 1], main.world.versus.team)
	check("those who are left keep what they have won", main.wins.size() == 3 and main.wins[0] == ends[0][5][0], [main.wins, ends])
	await until("the one who left comes back with the same code, and waits", func(): return o.waiting == 1 and o.friends.size() == 3, 12.0)
	check("the match does not mind", o.state == "playing" and main.world.fighters.size() == 3)
	await until("the count is over again", func(): return main.world.versus.phase == "play")
	await walk_off()
	await until("the results come up again", func(): return m.screen == "results")
	ends.append(how_it_ended())
	await frames(50)
	await choose("CHANGE FIGHTERS")
	await until("all four sit together again", func(): return o.state == "lobby" and m.screen == "select" and m.picks.size() == 4 and o.waiting == 0)
	await until("...and see it", func(): return o.friends.all(func(f): return f.ready), 10.0)
	if teams:
		check("the one who came back fills the smaller team", sides() == [0, 0, 1, 1], sides())
	o.leave()
	main.to_title()
	for i in 3:
		await until("friend %d has said how it went" % (i + 1), func(): return FileAccess.file_exists(files[i]) and JSON.parse_string(FileAccess.get_file_as_string(files[i])) != null)
		var said = JSON.parse_string(FileAccess.get_file_as_string(files[i])) if FileAccess.file_exists(files[i]) else null
		if said is Dictionary:
			for what in said.told:
				check("friend %d: %s" % [i + 1, what], said.told[what])
			var mine = JSON.parse_string(JSON.stringify(ends))
			check("friend %d saw the same ends" % (i + 1), said.ends.size() == (0 if said.left else 2) and said.ends.all(func(e): return e in mine), [said.ends, mine])
			print("        friend %d: %s" % [i + 1, said.line])
			DirAccess.remove_absolute(files[i])
	await watch_again(saved, end, ["YOU", "P2", "P3", "P4"], 0)
	check("the one who left is gone in it as well", end[4] == [false, false, false, true] or end[4].count(true) == 1, end[4])


func _lose_them(files: Array) -> void:
	main.rules.stocks = 1
	o.tell_rules()
	await until("the second one leaves the select", func(): return m.picks.size() == 3 and o.friends.size() == 2, 12.0)
	check("and we are told who it was", o.note == "P2 has left" and o.state == "lobby" and m.screen == "select", [o.note, o.state, m.screen])
	await key(KEY_ENTER)
	await until("the others are ready", func(): return m._all_ready())
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	await until("the match begins for three", func(): return o.state == "playing" and main.world.fighters.size() == 3)
	await until("the count is over", func(): return main.world.versus.phase == "play")
	await until("one game breaks off, and we see whom we wait for", func(): return o.waits_for() == "P3", 12.0)
	var began := Time.get_ticks_msec()
	await until("after a while he is given up, and we play on", func(): return main.world.versus.quit == [false, false, true] and o.friends.size() == 1 and o.waits_for() == "", 8.0)
	check("...which does not take long", Time.get_ticks_msec() - began < 6500, Time.get_ticks_msec() - began)
	check("...and we know why", o.note == "The connection to P3 is gone", o.note)
	await walk_off()
	await until("the results come up", func(): return m.screen == "results")
	check("with him on the last place", main.world.versus.places[2] == 3 and main.world.versus.phase == "over", main.world.versus.places)
	var end := the_end()
	var saved: String = main.replays.last
	await frames(50)
	await choose("REMATCH")
	await until("the last one leaves, and we wait in the lobby again", func(): return o.state == "hosting" and m.screen == "lobby", 10.0)
	check("with word of it", "has left. The lobby is still open" in o.note, o.note)
	await choose("CLOSE THE LOBBY")
	check("our own fighters are back", m.picks.size() == 2 and m.picks[1].source == m.CPU and m.everyone().size() == 4, m.everyone())
	# Two of them have something to tell.
	await until("the other two have said how it went", func(): return files.filter(func(f): return FileAccess.file_exists(f)).size() == 2)
	for file in files.filter(func(f): return FileAccess.file_exists(f)):
		var said = JSON.parse_string(FileAccess.get_file_as_string(file))
		for what in said.told:
			check("a friend: " + what, said.told[what])
		DirAccess.remove_absolute(file)
	await watch_again(saved, end, ["YOU", "P2", "P3"], 0)


func sides() -> Array:
	return m.picks.map(func(p): return p.team)


# --- The friends ---

func _be_lost(code: String, file: String) -> void:
	await until("all four are here", func(): return o.state == "lobby" and m.picks.size() == 4, 35.0)
	if o.me == 1:
		# Not before both others have seen all four: a slow one would hear of us coming and going at once.
		await until("the other two have chosen", func(): return m.picks.size() == 4 and m.picks[2].id == "bruno" and m.picks[3].id == "bruno", 12.0)
		await key(KEY_ESCAPE)
		check("back leaves the lobby", o.state == "off" and m.screen == "online", [o.state, m.screen])
	else:
		var was: int = o.me
		m.picks[was].id = "bruno"
		o.tell_pick()
		await until("somebody leaves, and we move up a seat", func(): return m.picks.size() == 3 and o.me == was - 1, 12.0)
		check("our fighter with us", m.picks[o.me].id == "bruno" and m.who_is(o.me) == "YOU" and m.who_is(0) == "P1", m.picks)
		await key(KEY_ENTER)
		await until("the match begins", func(): return o.state == "playing" and main.world.fighters.size() == 3, 15.0)
		await until("the count is over", func(): return main.world.versus.phase == "play")
		await frames(40)
		if o.me == 2:
			# No goodbye.
			OS.kill(OS.get_process_id())
			return
		await until("we wait for the one who is gone as well", func(): return o.waits_for() == "P3", 10.0)
		await until("and play on without him", func(): return main.world.versus.quit == [false, false, true] and o.waits_for() == "", 10.0)
		await until("the results come up", func(): return m.screen == "results", 25.0)
		await until("the host wants to go on, and we are told", func(): return o.wants == ["rematch", "", "gone"] and m._others_want() == "P1 wants to go on", 6.0)
		await choose("LEAVE")
		check("back on the title", m.screen == "title" and o.state == "off", [m.screen, o.state])
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"told": told}))
	f.close()
	await frames(5)


func _be_guest(code: String, file: String) -> void:
	var n := int(file.get_file().get_slice("_", 3))
	rng.seed = 8 + n
	var line := ""
	await choose("ONLINE")
	await choose("JOIN WITH A CODE")
	await enter(code)
	if file.get_file().begins_with("crash"):
		await _be_lost(code, file)
		return
	await until("the code leads into the lobby", func(): return o.state == "lobby", 20.0)
	await until("all four are here", func(): return m.picks.size() == 4, 25.0)
	check("our seat is ours", m.who_is(o.me) == "YOU" and m.picks[o.me].source == KEYS, [o.me, m.picks])
	var teams := file.get_file().begins_with("teams")
	var is_leaver: bool = o.me == 3
	var side: int = o.me
	var end := []
	var saved := ""
	if teams:
		await until("it is going to be a team battle", func(): return m._in_teams())
		if side in [1, 2]:
			await key(KEY_T)
			await until("two change sides, and everybody sees it", func(): return sides() == [0, 0, 1, 1])
	if side == 2:
		# Wants to be the same as the host, who has been quicker by the time it takes to hear of it.
		await until("the host is ready", func(): return m.picks[0].ready)
		m.picks[side].merge({"id": "halvard", "color": 1, "ready": true}, true)
		o.tell_pick()
	else:
		await pick(["", "yuzu", "", "talon"][side], 1)
	await until("the match begins", func(): return o.state == "playing", 15.0)
	check("our rules are the host's", main.rules.stocks == 1 and main.world.versus.stocks == [1, 1, 1, 1])
	if teams:
		check("on the side we have chosen", main.in_teams() and main.world.versus.team == [0, 0, 1, 1] and main.world.versus.can_hurt(0, 1) and main.world.versus.are_mates(0, 1), main.world.versus.team)
	check("we are one of four", main.world.fighters.size() == 4 and main.player_names[side] == "YOU" and main.player_names[0] == "P1", main.player_names)
	await until("the count is over", func(): return main.world.versus.phase == "play")
	await mash(3.0 if is_leaver else 5.0)
	line = "rollbacks %d, deepest %d, again %d of %d, stalled %d, sat out %d, delay %d, ping %d" % [o.roll.rollbacks, o.roll.deepest, o.roll.played_again, main.world.frame, o.roll.stalled, o.roll.sat_out, o.roll.delay, o.ping_ms()]
	check("the games never differed", o.roll.epoch == 0, o.roll.epoch)
	if is_leaver:
		await key(KEY_ESCAPE)
		await choose("LEAVE THE MATCH")
		check("we have left", o.state == "off" and m.screen == "title", [o.state, m.screen])
		await frames(420)
		await choose("ONLINE")
		await choose("JOIN WITH A CODE")
		await enter(code)
		await until("we are back, but a match is on", func(): return o.state == "joining" and o.waiting == 1, 12.0)
		await until("after it we sit with the others", func(): return o.state == "lobby" and m.screen == "select" and m.picks.size() == 4, 40.0)
	else:
		if side == 2:
			await walk_off(20.0)
		await until("the results come up", func(): return m.screen == "results", 25.0)
		ends.append(how_it_ended())
		end = the_end()
		saved = main.replays.last
		await frames(60)
		await choose("NEXT MATCH")
		await until("three play on", func(): return o.state == "playing" and main.world.fighters.size() == 3, 10.0)
		check("on the right seats", main.player_names[o.me] == "YOU" and o.me == side, [main.player_names, o.me])
		await until("the count is over again", func(): return main.world.versus.phase == "play")
		if side == 2:
			await walk_off(20.0)
		await until("the results come up again", func(): return m.screen == "results", 25.0)
		ends.append(how_it_ended())
		await until("the host wants others, and we follow", func(): return o.state == "lobby" and m.screen == "select" and m.picks.size() == 4, 15.0)
	await key(KEY_ENTER)
	await until("the host closes the lobby, and we are told", func(): return o.state == "off" and m.screen == "online" and o.note == "The host has closed the lobby", 15.0)
	check("our own rules are back", main.rules.stocks == 3 and m.picks.size() == 2 and m.picks[1].source == m.CPU, main.rules)
	if not is_leaver:
		await watch_again(saved, end, ["P1", "YOU" if side == 1 else "P2", "YOU" if side == 2 else "P3", "P4"], side)
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ends": ends, "told": told, "line": line, "left": is_leaver}))
	f.close()
	await frames(5)
