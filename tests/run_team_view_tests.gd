extends "res://tests/run_crowd_view_tests.gd"
## Team battles in the real game: the rules, picking sides, the match on screen, the results, and replays.
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_team_view_tests.gd [-- select|match|replay]

const Recording := preload("res://sim/recording.gd")
const SPLIT := [0, 1, 0, 1]


func _run() -> void:
	m = main.menus
	main.replays.folder = "user://team_replay_test_%d" % OS.get_process_id()
	await frames(10)
	var part := "".join(OS.get_cmdline_user_args())
	if part in ["", "select"]:
		_rules()
		_sides()
		_computers_trade_places()
		_two_people()
		_one_side_empty()
		_order()
		_kept()
		_online_sides()
	if part in ["", "match"]:
		await _on_screen()
		await _match()
		await _team_hits()
		await _best_of_three()
		_only_two()
	if part in ["", "replay"]:
		await _replay()
	for file in main.replays._files():
		DirAccess.remove_absolute(main.replays.folder.path_join(file))
	DirAccess.remove_absolute(main.replays.folder)
	main.queue_free()
	await frames(20)
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func teams() -> Array:
	return m.picks.map(func(p): return p.team)


## The select with this many, and teams or not.
func sit(count: int, on := true) -> void:
	main.rules = main.data.rules.duplicate()
	main.rules.teams = on
	afresh()
	while m.picks.size() < count:
		m.act(KEYS, "add")
	for i in count:
		m.picks[i].merge({"team": i % 2, "ready": false}, true)


func turn(text: String) -> void:
	m._row.rules = m.rows().find_custom(func(r): return r.text == text)
	m.act(KEYS, "right")


# --- Rules ---

func _rules() -> void:
	sit(2, false)
	check("nobody has a side to begin with", not m._in_teams() and not main.rules.team_damage)
	check("LB goes through the colors", m._meaning(0, "lb") == "color_back" and m._meaning(KEYS, "T") == "", [m._meaning(0, "lb"), m._meaning(KEYS, "T")])
	m.act(KEYS, "more")
	check("the rules come before the match", m.screen == "rules")
	turn("TEAMS")
	check("teams can be turned on", main.rules.teams)
	turn("TEAM DAMAGE")
	check("...and team damage", main.rules.team_damage)
	check("the rules say so in a line", m.rules_text() == "Teams, 3 stocks, 8 minutes, team damage on", m.rules_text())
	m.act(KEYS, "back")
	check("two become two against two", m.screen == "select" and m.picks.size() == 4 and teams() == SPLIT, [m.screen, teams()])
	check("now LB and T change sides", m._meaning(0, "lb") == "team" and m._meaning(KEYS, "T") == "team")
	check("...and RB still changes colors", m._meaning(0, "rb") == "color")
	m.act(KEYS, "more")
	turn("TEAMS")
	m.act(KEYS, "back")
	check("without teams the two who came along go again", m.picks.size() == 2 and not m._in_teams(), m.picks.size())
	m.act(KEYS, "add")
	m.act(KEYS, "more")
	turn("TEAMS")
	m.act(KEYS, "back")
	check("three stay three", m.picks.size() == 3 and teams() == [0, 1, 0], teams())
	m.act(KEYS, "more")
	turn("TEAMS")
	m.act(KEYS, "back")
	check("...either way", m.picks.size() == 3)
	main.rules.teams = true
	m.pick_fighters("training")
	check("training knows no teams", not m._in_teams() and m.color_of(1) == Style.PLAYER[1])
	m.pick_fighters("versus")


# --- Sides ---

func _sides() -> void:
	sit(4)
	check("everybody has the color of his team", range(4).all(func(i): return m.color_of(i) == Style.TEAM[SPLIT[i]]))
	m.act(KEYS, "team")
	check("we change sides, and a computer comes over for us", teams() == [1, 1, 0, 0] or teams() == [1, 0, 0, 1], teams())
	m.act(KEYS, "team")
	check("...and back", teams().count(0) == 2 and teams()[0] == 0, teams())
	m.act(KEYS, "ok")
	var before := teams()
	m.act(KEYS, "team")
	check("a computer we choose for changes alone", m._side_of(KEYS) == 1 and teams() == [before[0], 1 - before[1], before[2], before[3]], [before, teams()])
	check("three against one is fine", m.teams_fit())
	sit(4)
	m.act(0, "ok")
	m.picks[1].source = 0
	m.picks[1].ready = true
	m.act(0, "team")
	check("one who is ready can still change sides", m.picks[1].team == 0 and m.picks[1].ready, m.picks[1])
	m.picks[1].source = CPU


func _computers_trade_places() -> void:
	sit(3)
	m.picks[0].team = 0
	m.picks[1].team = 1
	m.picks[2].team = 1
	m.act(KEYS, "team")
	check("whoever was alone finds somebody on the other side", teams() == [1, 1, 0], teams())
	sit(4)
	for i in 4:
		m.picks[i].team = [0, 0, 1, 1][i]
	m.act(KEYS, "remove")
	m.act(KEYS, "remove")
	check("if a whole team goes, somebody changes over", m.picks.size() == 2 and m.teams_fit(), teams())
	m.act(KEYS, "add")
	m.act(KEYS, "add")
	check("new ones join the smaller team", teams().count(0) == 2, teams())


func _two_people() -> void:
	sit(2)
	m.act(KEYS, "team")
	check("two swap places", teams() == [1, 0], teams())
	check("...and stand that way", m._in_order() == [1, 0], m._in_order())


func _one_side_empty() -> void:
	sit(4)
	for i in 4:
		m.picks[i].source = [KEYS, 0, 1, 2][i]
	m.act(0, "team")
	m.act(2, "team")
	check("people choose for themselves", teams() == [0, 0, 0, 0], teams())
	for i in 4:
		m.act([KEYS, 0, 1, 2][i], "ok")
	check("all are ready, but on one side", m._all_ready() and not m._can_begin())
	m.act(KEYS, "ok")
	check("it does not begin like that", m.screen == "select", m.screen)
	m.act(1, "team")
	check("as soon as one goes over it can", m._can_begin() and teams() == [0, 0, 1, 0], teams())
	m.act(KEYS, "ok")
	check("...and does", m.screen == "stage", m.screen)
	for i in 4:
		m.picks[i].source = KEYS if i == 0 else CPU
	m.act(KEYS, "back")


func _order() -> void:
	sit(4)
	check("teammates stand side by side, red on the left", m._in_order() == [0, 2, 1, 3], m._in_order())
	main.rules.teams = false
	check("without teams everybody stands on his place", m._in_order() == [0, 1, 2, 3], m._in_order())


func _kept() -> void:
	main.choices_path = FILE
	sit(4)
	main.rules.team_damage = true
	m.many = 4
	var all: Array = m.everyone()
	for i in 4:
		all[i].team = [1, 0, 0, 1][i]
	main.keep_choices()
	main.rules = main.data.rules.duplicate()
	for p in all:
		p.team = 0
	main._recall_choices()
	check("teams, sides and team damage are kept", main.rules.teams and main.rules.team_damage and m.everyone().map(func(p): return p.team) == [1, 0, 0, 1], [main.rules, m.everyone()])
	for wrong in [{"teams": 4}, {"teams": ["x", null, 9, -3]}, {"rules": {"teams": 1, "team_damage": "yes"}}, {"teams": [0, 0, 0, 0, 0, 0]}]:
		main.rules = main.data.rules.duplicate()
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(JSON.stringify(wrong))
		file.close()
		main._recall_choices()
		check("a damaged file does no harm: %s" % wrong, main.rules.teams is bool and main.rules.team_damage is bool and m.everyone().all(func(p): return p.team is int and p.team in [0, 1]), [main.rules, m.everyone()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	main.choices_path = ""


## Stands in for a line to a friend.
class Line extends RefCounted:
	var said: Array = []
	var is_host := true
	var patience := 0
	var ping_ms := 20.0
	var peers: Array = []
	func say(what: Dictionary) -> void:
		said.append(what)
	func close() -> void:
		pass


## The host's side of a lobby. Whole games talk to each other in run_online_crowd_tests.gd.
func _online_sides() -> void:
	var o = main.online
	sit(2)
	var lines := [Line.new(), Line.new()]
	o._own = {"rules": main.rules, "picks": m.everyone().duplicate(true)}
	o.link = Line.new()
	o.state = "lobby"
	o.me = 0
	o.friends = []
	for i in 2:
		o.friends.append({"peer": lines[i], "habits": {}, "id": "yuzu", "color": 0, "team": 0, "ready": true, "side": i + 1, "loaded": false})
	o._show_seats()
	m.picking_for = "online"
	m.screen = "select"
	m.picks[0].merge({"team": 0, "ready": true}, true)
	m.act(KEYS, "ok")
	check("online too, somebody has to be on the other side", m.screen == "select" and not m._can_begin(), [m.screen, teams()])
	m.act(KEYS, "team")
	check("we change sides without moving anybody else", teams() == [1, 0, 0], teams())
	check("...and tell the others", lines[1].said[-1].seats.map(func(s): return s.team) == [1, 0, 0] and lines[1].said[-1].you == 2, lines[1].said)
	o._hear_friend(o.friends[1], {"t": "pick", "id": "talon", "color": 0, "team": 1, "ready": true})
	check("a friend changes sides", teams() == [1, 0, 1], teams())
	for odd in [7, -2, "red", null, 0.5]:
		o._hear_friend(o.friends[1], {"t": "pick", "id": "talon", "color": 0, "team": odd, "ready": true})
		check("nonsense from a friend is a side as well: %s" % [odd], m.picks[2].team is int and m.picks[2].team in [0, 1], m.picks[2].team)
	# After a match the only one of the other team is gone.
	o.state = "results"
	o.friends[0].team = 1
	o.friends[1].team = 1
	o.wants = ["rematch", "rematch", "rematch"]
	o._decide()
	check("without anybody on the other side a rematch leads back to the select", o.state == "lobby" and m.screen == "select" and o.note == "Somebody has to be on the other team" and not m._all_ready(), [o.state, m.screen, o.note])
	var fair := {"fighters": ["flak", "yuzu", "talon"], "habits": [{}, {}, {}], "wins": [0, 0, 0], "colors": [0, 0, 0], "teams": [0, 1, 1], "reach": [0, 0, 0], "stage": "airstrip", "you": 0, "rules": main.rules}
	check("a start with two sides is fair", o._is_fair(fair))
	for odd in [[1, 1, 1], [0, 1], [0, 1, 2], [0, 1, "1"], [0.0, 1.0, 0.0], null]:
		check("one with %s is not" % [odd], not o._is_fair(fair.merged({"teams": odd}, true)))
	check("...unless there are no teams", o._is_fair(fair.merged({"teams": [1, 1, 1], "rules": main.data.rules}, true)))
	o.leave()
	main.to_title()


# --- The match ---

## Nobody of them does anything.
func fight(sides: Array, rules := {}, idle := true) -> void:
	m.close()
	main.rules = main.data.rules.duplicate()
	main.rules.merge({"teams": true}, true)
	main.rules.merge(rules, true)
	var ids: Array = main.data.settings.roster
	main.begin_versus(range(sides.size()).map(func(i): return {"id": ids[i], "color": 0, "source": KEYS if i == 0 else CPU, "level": 7, "team": sides[i]}))
	if idle:
		main.cpus.fill(null)


func _on_screen() -> void:
	var hud = main.match_hud
	for sides in [[0, 1], [1, 0], [0, 1, 1], [1, 1, 0], SPLIT, [0, 1, 1, 1], [1, 1, 0, 0]]:
		fight(sides)
		await frames(4)
		var order: Array = main.in_order()
		var cards := order.map(func(i): return hud._card_area(i))
		check("%s: red cards on the left, blue ones on the right, all on the screen" % [sides], order.map(func(i): return sides[i]) == [0, 1].reduce(func(out, t): return out + sides.filter(func(s): return s == t), []) \
			and cards.all(func(r): return r.position.x >= 8.0 and r.end.x <= hud.size.x - 18.0), [order, cards])
		var gaps := range(1, cards.size()).map(func(n): return cards[n].position.x - cards[n - 1].end.x)
		var between: int = sides.count(0) - 1
		check("...apart, and most of all between the teams", gaps.min() >= 6.0 and range(gaps.size()).all(func(n): return n == between or gaps[n] < gaps[between]), gaps)
		check("...in the colors of the teams", range(sides.size()).all(func(i): return main.color_of(i) == Style.TEAM[sides[i]]))
	begin(3)
	check("without teams everybody has his own", range(3).all(func(i): return main.color_of(i) == Style.PLAYER[i]) and main.in_order() == [0, 1, 2])


func _match() -> void:
	fight(SPLIT, {"stocks": 1})
	await frames(130)
	var v = main.world.versus
	check("no blow ends it while both teams have two", not main.is_decisive(0) and not main.is_decisive(1))
	await knock_out(1)
	check("one of two is out, and his team fights on", v.phase == "play" and v.is_beaten(1) and v.places == [0, 0, 0, 0], v.places)
	check("now it hangs on his mate", main.is_decisive(3) and not main.is_decisive(0))
	await frames(60)
	await knock_out(3)
	check("then the other team has won", v.phase == "over" and v.has_won(0) and v.has_won(2) and not v.has_won(1), [v.phase, v.places])
	var heroes := []
	for i in 260:
		await frames(1)
		if main._heroes().size() > heroes.size():
			heroes = main._heroes().map(func(f): return f.index)
	check("the picture is of both who won", heroes == [0, 2], heroes)
	check("...and both cheer", main.world.fighters[0].pose.cheered and main.world.fighters[2].pose.cheered and not main.world.fighters[1].pose.cheered)
	check("both of them count the win", main.wins == [1, 0, 1, 0], main.wins)
	check("the results are for teams", m.screen == "results" and m._result.teams and not m._result.own and m._result.sides.map(func(s): return s.team) == SPLIT and m._heroes().size() == 2, m._result)
	await frames(50)
	choose("REMATCH")
	await frames(3)
	check("the same sides again", main.world.versus.team == SPLIT and main.world.versus.stocks == [1, 1, 1, 1], main.world.versus.team)
	main._open_pause()
	choose("CHANGE FIGHTERS")
	check("changing fighters goes back to the sides", m.screen == "select" and m._in_teams())
	main.to_title()


## With team damage, whatever he did to his own is in the results.
func _team_hits() -> void:
	fight([0, 1, 0], {"stocks": 1, "team_damage": true})
	await frames(130)
	var w = main.world
	w.fighters[1].x = 60.0
	w.fighters[2].x = w.fighters[0].x + 7.0
	w.fighters[0].facing = 1
	var hit = main.controls.key_code(main.controls.names("keyboard", "attack")[0])
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = hit
		e.keycode = hit
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)
	await frames(20)
	check("we hit our own mate", w.fighters[2].percent > 0.0 and w.versus.tally[0].own > 0.0, w.versus.tally[0])
	await knock_out(1)
	await frames(260)
	check("the results have a line for it", m.screen == "results" and m._result.own and m._result.sides[0].tally.own > 0.0, m._result)
	main.to_title()


func _best_of_three() -> void:
	fight([0, 1, 1], {"stocks": 1, "set_length": 3})
	for turn_ in [[0], [1, 2], [0]]:
		main.cpus.fill(null)
		await frames(128)
		for i in turn_:
			await knock_out(i)
		await frames(310)
		if m._set_goes_on():
			choose("NEXT MATCH")
			await frames(2)
	check("a team wins a set together", main.wins == [1, 2, 2] and m.screen == "results" and not m._set_goes_on(), [main.wins, m.screen])
	main.to_title()


## However it comes about, a match is never for one team alone.
func _only_two() -> void:
	fight([1, 1, 1])
	check("with all on one side they are shared out", main.world.versus.team == [0, 1, 0], main.world.versus.team)
	main.rules.teams = false
	main.begin_versus([{"id": "flak", "source": KEYS, "team": 0}, {"id": "yuzu", "source": CPU, "level": 3, "team": 0}])
	check("without teams, sides do not count", not main.in_teams() and main.world.versus.can_hurt(0, 1))
	main.to_title()


# --- Replays ---

func _replay() -> void:
	fight(SPLIT, {"stocks": 1, "team_damage": true, "start_percent": 100}, false)
	main.cpus[0] = Cpu.new(0, 8, 3)
	for i in 9000:
		await frames(1)
		if m.screen == "results":
			break
	check("four computers play a team battle to its end", m.screen == "results", m.screen)
	var v = main.world.versus
	var truth: Array = [v.places.duplicate(), v.winner, v.tally.duplicate(true), v.played]
	var path: String = main.replays.last
	main.to_title()
	var head: Dictionary = main.replays._head_of(path)
	check("the replay knows the teams", head.teams == SPLIT and head.rules.teams and head.rules.team_damage, head)
	check("...and says which one won", main.replays.result_text(head) == Style.TEAM_NAMES[SPLIT[truth[1]]] + " won", main.replays.result_text(head))
	check("...online, whether it was ours", main.replays.result_text(head.merged({"me": truth[1]}, true)) == "Your team won" and main.replays.result_text(head.merged({"me": 1 - truth[1] % 2}, true)) == "The other team won")
	check("it can be watched", main.watch(path) and main.in_teams() and main.color_of(2) == Style.TEAM[0])
	main.playback.go_to(main.playback.tape.frames)
	while main.playback._goal >= 0:
		await physics_frame
	v = main.world.versus
	check("...and is the same battle", not main.playback.is_lost and [v.places, v.winner, v.tally, v.played] == truth, [v.places, truth])
	main.leave_replay()
	# From before there were teams.
	m.close()
	main.rules = main.data.rules.duplicate()
	main.rules.merge({"stocks": 1, "start_percent": 100}, true)
	main.rules.erase("teams")
	main.rules.erase("team_damage")
	main.begin_versus([{"id": "flak", "source": CPU, "level": 8}, {"id": "halvard", "source": CPU, "level": 7}])
	for i in 9000:
		await frames(1)
		if m.screen == "results":
			break
	var winner: int = main.world.versus.winner
	path = main.replays.last
	head = main.replays._head_of(path)
	var bytes := FileAccess.get_file_as_bytes(path)
	head.erase("teams")
	main.rules = main.data.rules.duplicate()
	main.to_title()
	main.replays._write(main.replays.folder.path_join("older.replay"), Recording.with_head(bytes, head))
	check("one from before there were teams still plays", main.watch(main.replays.folder.path_join("older.replay")) and not main.in_teams())
	main.playback.go_to(main.playback.tape.frames)
	while main.playback._goal >= 0:
		await physics_frame
	check("...to its end", main.world.versus.phase == "over" and main.world.versus.winner == winner and not main.playback.is_lost, [main.world.versus.phase, main.world.versus.winner, winner])
	main.leave_replay()
