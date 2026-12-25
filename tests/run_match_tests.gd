extends "res://tests/base.gd"
## Real matches: the count, stocks, the clock, coming back, ties, and who wins.

const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")

var g
var v


## A match between two fighters. Rules given here replace the usual ones.
func start(rules := {}, one := "flak", two := "halvard", count := true) -> void:
	fresh()
	var d = GameData.new()
	d.load_all()
	d.settings.input_buffer_frames = 0
	w = World.new(d)
	f = w.add_fighter(GameData.load_character(one))
	g = w.add_fighter(GameData.load_character(two))
	c = f.c
	var how: Dictionary = d.rules.duplicate()
	how.merge(rules, true)
	v = Versus.new(w, how)
	w.versus = v
	if count:
		both(null, null, c.match_count_frames * 3 + 1)


func both(p = null, q = null, frames := 1) -> void:
	for i in frames:
		w.step([p if p else Pad.new(), q if q else Pad.new()])


## Sends somebody over the side line.
func throw_out(who_) -> void:
	who_._leave_ground()
	who_._set_state("fall", 0)
	who_.x = w.blast.right + 5.0
	who_.y = 20.0
	both()


func back_on_stage(who_) -> void:
	who_._set_state("fall", 0)
	who_.x = 0.0 if who_ == f else 10.0
	who_.y = 0.0
	who_._stand_on(0)
	who_._set_state("wait", 0)
	who_.invincible = 0


func seen(type: String) -> bool:
	return w.events.any(func(e): return e.type == type)


func test_usual_rules() -> void:
	start({}, "flak", "halvard", false)
	check("a match is three stocks", v.stocks == [3, 3], v.stocks)
	check("and eight minutes", v.time_text() == "8:00", v.time_text())
	check("both stand on their marks, facing each other", f.x == -40.0 and g.x == 40.0 and f.facing == 1 and g.facing == -1 and f.grounded and g.grounded, [f.x, g.x])


func test_count() -> void:
	start({}, "flak", "halvard", false)
	var numbers := []
	for i in c.match_count_frames * 3:
		both(Pad.make(1, 0), Pad.make(-1, 0))
		for e in w.events:
			if e.type == "count":
				numbers.append(e.number)
	check("it counts 3, 2, 1", numbers == [3, 2, 1], numbers)
	check("nobody moves before GO", f.x == -40.0 and g.x == 40.0)
	check("and the clock waits too", v.clock == 8 * 60 * 60, v.clock)
	both(Pad.make(1, 0))
	check("then it says GO", seen("go") and v.phase == "play")
	check("a stick held through the count dashes at once", f.state == "dash", f.state)


func test_clock() -> void:
	start({"minutes": 1})
	var was: int = v.clock
	both(null, null, 60)
	check("sixty frames take one second off", was - v.clock == 60, was - v.clock)
	check("and it is shown in minutes and seconds", v.time_text() == "0:59", v.time_text())
	start({"minutes": 0})
	both(null, null, 60)
	check("without a clock nothing runs down", v.clock == -1 and v.phase == "play")


func test_losing_a_stock() -> void:
	start()
	f.percent = 80.0
	both()
	throw_out(f)
	check("a knockout takes one stock", v.stocks == [2, 3], v.stocks)
	check("and the match says so", seen("stock") and seen("ko"))
	check("he is out of sight and cannot be hit", f.state == "gone" and f.is_intangible())
	check("wherever he waits, it is inside the blast lines", not w.is_out(f.x, f.y))
	var waited := 0
	while f.state == "gone" and waited < 200:
		both()
		waited += 1
	check("he comes back after %d frames" % c.match_gone_frames, waited == c.match_gone_frames, waited)
	check("with no damage", f.percent == 0.0, f.percent)
	both(Pad.make(1, 0), null, 20)
	check("nothing he presses counts on the way down", f.state == "revive", f.state)
	both(null, null, 30)
	var spot: Array = w.data.stage.revives[0]
	check("his pad stops over its spot", near(f.x, spot[0]) and near(f.y, spot[1]), [f.x, f.y])
	both(null, null, 60)
	check("and waits for him", f.state == "revive" and near(f.y, spot[1]))
	both(Pad.make(1, 0))
	check("a push of the stick steps off", f.state == "fall", f.state)
	check("he cannot be hit for a while after", f.is_intangible())
	both(null, null, c.revive_safe_frames + 1)
	check("but not for ever", f.invincible == 0, f.invincible)


func test_pad_does_not_wait_for_ever() -> void:
	start()
	throw_out(f)
	both(null, null, c.match_gone_frames + c.revive_frames + 4)
	check("the pad goes after five seconds", f.state in ["fall", "wait", "landing"], f.state)


func test_every_way_off_the_pad() -> void:
	for way in [["air_jump", Pad.make(0, 0, J)], ["air_attack", Pad.make(0, 0, Pad.ATTACK)], ["air_attack", Pad.make(0, 0, Pad.SPECIAL)], ["air_dodge", Pad.make(0, 0, S)]]:
		start()
		throw_out(f)
		both(null, null, c.match_gone_frames + c.revive_drop_frames + 5)
		both(way[1])
		check("he can leave with %s" % way[0], f.state == way[0], f.state)
		check("  and still has his jump in the air", f.jumps_used == 1, f.jumps_used)
		check("  and nobody can hit him yet", f.is_intangible())


func test_last_stock() -> void:
	start({"stocks": 1})
	throw_out(g)
	check("losing the last stock ends it", v.phase == "over" and v.winner == 0 and v.ended_by == "stocks", [v.phase, v.winner])
	check("the game says who won", w.events.any(func(e): return e.type == "game" and e.winner == 0))
	var was: int = v.clock
	both(Pad.make(1, 0), null, 40)
	check("nobody can act any more", f.state == "wait", f.state)
	check("and he does not come back", g.state == "gone", g.state)
	check("the clock stops", v.clock == was, v.clock)


func test_three_stocks_in_a_row() -> void:
	start()
	for i in 3:
		check("still playing before knockout %d" % (i + 1), v.phase == "play")
		throw_out(g)
		if i < 2:
			both(null, null, c.match_gone_frames + 5)
			back_on_stage(g)
	check("the third one wins it", v.phase == "over" and v.winner == 0 and v.stocks == [3, 0], v.stocks)


func test_time_runs_out() -> void:
	start({"minutes": 1})
	throw_out(g)
	v.clock = 2
	both(null, null, 2)
	check("more stocks win on time", v.phase == "over" and v.winner == 0 and v.ended_by == "time", [v.phase, v.winner])
	start({"minutes": 1})
	f.percent = 60.0
	g.percent = 41.0
	v.clock = 1
	both()
	check("on equal stocks less damage wins", v.winner == 1 and v.ended_by == "time", v.winner)


func test_sudden_death() -> void:
	start({"minutes": 1, "tie": "sudden death"})
	f.percent = 60.0
	v.clock = 1
	both()
	check("the other tie rule plays on", v.phase == "count" and v.sudden and v.winner == -1, v.phase)
	check("with one stock each", v.stocks == [1, 1], v.stocks)
	check("at 300%", f.percent == 300.0 and g.percent == 300.0, [f.percent, g.percent])
	check("on their marks", f.x == -40.0 and g.x == 40.0)
	both(null, null, c.match_count_frames * 3 + 2)
	check("and no clock", v.clock == -1 and v.phase == "play")
	throw_out(f)
	check("the next knockout decides", v.winner == 1 and v.ended_by == "sudden death", [v.winner, v.ended_by])
	start({"minutes": 1})
	v.clock = 1
	both()
	check("so does a dead heat in percent", v.sudden and v.phase == "count", v.phase)


func test_both_go_at_once() -> void:
	start({"stocks": 1})
	for q in [f, g]:
		q._leave_ground()
		q._set_state("fall", 0)
		q.y = w.blast.bottom - 5.0
	both()
	check("both losing the last stock on one frame is a tie", v.sudden and v.phase == "count" and v.winner == -1, [v.phase, v.winner])
	check("and both are back for it", f.state == "wait" and g.state == "wait", [f.state, g.state])


func test_endless() -> void:
	start({"stocks": 0, "minutes": 2})
	for i in 5:
		g.hit_age = 10
		g.hit_by = 0
		throw_out(g)
		both(null, null, c.match_gone_frames + 5)
		back_on_stage(g)
	check("without stocks nobody runs out", v.phase == "play" and v.tally[0].kos == 5, v.tally)
	throw_out(f)
	check("falling by himself costs a point", v.points(0) == 4 and v.points(1) == -4, [v.points(0), v.points(1)])
	v.clock = 1
	both()
	check("and most points win on time", v.winner == 0 and v.ended_by == "time", v.winner)


func test_who_gets_the_knockout() -> void:
	start()
	g.hit_age = 30
	g.hit_by = 0
	throw_out(g)
	check("a knockout counts for whoever hit him last", v.tally[0].kos == 1 and v.tally[1].selfs == 0, v.tally)
	start()
	throw_out(g)
	check("without a hit it is his own fall", v.tally[0].kos == 0 and v.tally[1].selfs == 1, v.tally)


func test_numbers_for_the_results() -> void:
	start()
	f.x = 0.0
	g.x = 7.0
	both()
	both(Pad.make(0, 0, Pad.ATTACK))
	both(null, null, 20)
	check("damage dealt is counted", near(v.tally[0].dealt, g.percent) and g.percent > 0.0, [v.tally[0].dealt, g.percent])
	check("and the longest combo", v.tally[0].best_combo == 1, v.tally[0].best_combo)


func test_start_percent_and_launch_rate() -> void:
	start({"start_percent": 50})
	check("everyone starts at 50% when told to", f.percent == 50.0 and g.percent == 50.0)
	throw_out(f)
	both(null, null, c.match_gone_frames + 2)
	check("and comes back with it", f.percent == 50.0, f.percent)
	check("which is no damage dealt", v.tally[1].dealt == 0.0, v.tally[1].dealt)
	var kb := []
	for rate in [1.0, 1.5]:
		start({"launch_rate": rate})
		f.x = 0.0
		g.x = 7.0
		both()
		both(Pad.make(0, 0, Pad.ATTACK))
		both(null, null, 8)
		kb.append(w.report.get("knockback", 0.0))
	check("a launch rate of 1.5 knocks back 1.5 times as far", near(kb[1], kb[0] * 1.5) and kb[0] > 0.0, kb)


func test_training_is_unchanged() -> void:
	fresh()
	check("there is no match in training", w.versus == null and w.launch_rate == 1.0)
	air(w.blast.right + 5.0, 20.0)
	go()
	check("a knockout still brings him straight back", f.state == "fall" and near(f.x, w.data.stage.spawns[0][0], 1.0), [f.state, f.x])


func test_same_inputs_same_match() -> void:
	var ends := []
	for run in 2:
		start({"stocks": 1, "minutes": 1}, "yuzu", "talon")
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var pads := [Pad.new(), Pad.new()]
		for i in 2600:
			for k in 2:
				if rng.randf() < 0.12:
					pads[k] = Pad.make(rng.randf_range(-1, 1), rng.randf_range(-1, 1), [0, 0, 16, 32, 1, 4, 64][rng.randi() % 7])
			w.step(pads)
		ends.append([w.state_hash(), v.winner, v.stocks, v.clock])
		check("nothing illegal happened in run %d" % (run + 1), f.errors.is_empty() and g.errors.is_empty(), f.errors + g.errors)
	check("the same inputs play the same match", ends[0] == ends[1], ends)


func test_computer_players_play_a_whole_match() -> void:
	start({"stocks": 2}, "flak", "yuzu", false)
	var minds := [Cpu.new(0, 6, 1), Cpu.new(1, 6, 2)]
	var seen := {}
	while v.phase != "over" and w.frame < 30000:
		w.step([minds[0].think(w), minds[1].think(w)])
		seen[f.state] = true
		seen[g.state] = true
	check("somebody wins it", v.phase == "over" and v.winner >= 0, v.phase)
	check("and stocks are lost and come back on the way", seen.has("gone") and seen.has("revive"), seen.keys())
