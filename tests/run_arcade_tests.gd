extends "res://tests/base.gd"
## The Arcade's own rules: who waits where, uneven fights, points, continues, and what is kept of a run.

const Arcade := preload("res://sim/arcade.gd")
const Versus := preload("res://sim/versus.gd")
const Recording := preload("res://sim/recording.gd")
const Keeper := preload("res://sim/keeper.gd")
const Colors := preload("res://view/colors.gd")

var how: Dictionary = GameData.load_json("res://data/arcade.json")
var roster: Array = GameData.load_json("res://data/settings.json").roster
var stages: Array = GameData.load_json("res://data/settings.json").stages


func new_run(id := "flak", difficulty := "normal", seed_ := 1):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return Arcade.start(how, roster, id, 0, difficulty, rng)


## Everybody of this fight on its stage, ready to go.
func set_up(run) -> void:
	var d = GameData.new()
	d.load_all()
	d.use_stage(run.fight().stage)
	w = World.new(d)
	for s in run.sides():
		w.add_fighter(GameData.load_character(s.id))
	var rules: Dictionary = run.rules()
	w.versus = Versus.new(w, rules, run.sides().map(func(s): return s.team) if rules.teams else [])
	f = w.fighters[0]


func wait(frames: int) -> void:
	for i in frames:
		w.step(w.fighters.map(func(_f): return Pad.new()))


func to_play() -> void:
	while w.versus.phase == "count":
		wait(1)


func drop(i: int) -> void:
	var it = w.fighters[i]
	it._leave_ground()
	it._set_state("fall", 0)
	it.x = w.blast.right + 20.0
	it.y = 20.0
	wait(2)


func test_the_numbers_are_whole() -> void:
	check("there are seven fights and four difficulties", how.fights.size() == 7 and how.difficulties.size() == 4)
	check("every difficulty has a level for every fight", how.difficulties.all(func(d): return d.levels.size() == how.fights.size() and d.levels.all(func(l): return l >= 1 and l <= 9)))
	check("each one is worth more than the one before", range(1, 4).all(func(i): return how.difficulties[i].score > how.difficulties[i - 1].score))
	check("each one is harder than the one before", range(1, 4).all(func(i): return range(how.fights.size()).all(func(n): return how.difficulties[i].levels[n] > how.difficulties[i - 1].levels[n] or how.difficulties[i].levels[n] == 9)))
	check("everybody has a rival, and is the rival's rival", roster.all(func(id): return how.rivals[id] in roster and how.rivals[id] != id and how.rivals[how.rivals[id]] == id))
	check("everybody has a home", roster.all(func(id): return how.homes[id] in stages))
	check("every line begins with a capital letter", (how.fights + how.difficulties).all(func(q): return q.about[0] == q.about[0].to_upper() and not q.about.ends_with(".")), how.fights.map(func(q): return q.about))


func test_who_waits_where() -> void:
	var twice := 0
	var wrong := []
	var fewest := 9
	var orders := {}
	for id in roster:
		for s in 30:
			var run = new_run(id, "normal", s)
			var line: Array = run.state.line
			twice += range(1, line.size()).filter(func(i): return line[i].stage == line[i - 1].stage).size()
			var seen := {}
			for l in line:
				seen[l.stage] = true
			fewest = mini(fewest, seen.size())
			orders[str(line.map(func(l): return l.foes))] = true
			if line[0].foes == line[1].foes or line[3].foes != [how.rivals[id]] or line[5].foes != [id] or line[2].friend != line[0].foes[0] or line[2].friend in line[2].foes or how.rivals[id] in line[0].foes + line[1].foes + line[2].foes:
				wrong.append([id, line])
	check("the first two are different, the rival waits fourth and he himself last, and the first one he beat helps him", wrong.is_empty(), wrong.slice(0, 1))
	check("no stage comes twice in a row", twice == 0, twice)
	check("a run leads over at least four stages", fewest >= 4, fewest)
	check("it is not the same every time", orders.size() > 60, orders.size())


func test_uneven_sides() -> void:
	var run = new_run("flak", "easy")
	run.state.fight = 4
	set_up(run)
	check("three stand against one", w.fighters.size() == 4 and w.versus.team == [0, 1, 1, 1], w.versus.team)
	check("he has more stocks than they", w.versus.stocks == [3, 1, 1, 1], w.versus.stocks)
	check("they are tired from the start, he is not", w.fighters.map(func(q): return q.percent) == [0.0, 40.0, 40.0, 40.0], w.fighters.map(func(q): return q.percent))
	check("they fly further than he does", w.launch_rate_on(w.fighters[1]) == 1.25 and near(w.launch_rate_on(w.fighters[0]), 0.9), [w.launch_rate_on(w.fighters[1]), w.launch_rate_on(w.fighters[0])])
	to_play()
	drop(0)
	wait(200)
	check("he comes back fresh", w.versus.stocks[0] == 2 and w.fighters[0].percent == 0.0, [w.versus.stocks, w.fighters[0].percent])
	for i in [1, 2, 3]:
		drop(i)
	check("one stock each, and they are out", w.versus.phase == "over" and w.versus.has_won(0) and w.versus.stocks == [2, 0, 0, 0], [w.versus.phase, w.versus.stocks])


func test_tired_on_every_stock() -> void:
	fresh()
	w.add_fighter(GameData.load_character("talon"))
	w.versus = Versus.new(w, {"stocks": 3, "minutes": 5, "tie": "percent", "start_percent": 0, "launch_rate": 1.2, "each": [{"stocks": 1}, {"percent": 30.0, "launch": 0.5}]})
	check("what is not said is as in the rules", w.versus.stocks == [1, 3] and w.fighters[0].percent == 0.0, w.versus.stocks)
	to_play()
	drop(1)
	wait(200)
	check("whoever starts with damage does so on every stock", w.fighters[1].percent == 30.0 and w.versus.stocks[1] == 2, w.fighters[1].percent)
	check("his own launch power comes on top of that of the match", near(w.launch_rate_on(w.fighters[1]), 0.6) and near(w.launch_rate_on(w.fighters[0]), 1.2))


## How far one good hit sends him.
func launched(launch: float, by_throw := false) -> float:
	fresh()
	var it = w.add_fighter(GameData.load_character("talon"))
	w.versus = Versus.new(w, {"stocks": 3, "minutes": 5, "tie": "percent", "start_percent": 60, "launch_rate": 1.0, "each": [{}, {"launch": launch}]})
	to_play()
	f.x = 0.0
	it.x = 9.0
	f.facing = 1
	var most := 0.0
	for i in 90:
		var pad = Pad.new()
		if by_throw:
			pad = Pad.make(0.0, 0.0, Pad.GRAB) if i < 2 else Pad.make(1.0 if i % 8 < 3 and i > 20 else 0.0, 0.0, 0)
		elif i < 3:
			pad = Pad.make(1.0, 0.0, Pad.ATTACK)
		w.step([pad, Pad.new()])
		for e in w.events:
			if e.type == "hit" and e.has("knockback"):
				most = maxf(most, e.knockback)
		most = maxf(most, Vector2(it.kx, it.ky).length() if "kx" in it else 0.0)
	return most


func test_launch_power_of_one() -> void:
	var usual := launched(1.0)
	var far := launched(1.25)
	var less := launched(0.9)
	check("the same hit sends him further if his own number says so", usual > 0.0 and near(far / usual, 1.25, 0.02), [usual, far])
	check("and less far if that is below one", near(less / usual, 0.9, 0.02), [usual, less])
	var thrown := launched(1.0, true)
	var thrown_far := launched(1.25, true)
	check("the same goes for a throw", thrown > 0.0 and near(thrown_far / thrown, 1.25, 0.02), [thrown, thrown_far])


func test_time_is_against_him() -> void:
	var run = new_run("flak", "easy")
	set_up(run)
	check("the clock runs for five minutes", w.versus.clock == 5 * 60 * 60, w.versus.clock)
	to_play()
	w.versus.clock = 3
	wait(5)
	check("when time runs out he has lost, even if he was ahead", w.versus.phase == "over" and w.versus.ended_by == "time" and not w.versus.has_won(0), [w.versus.ended_by, w.versus.places])
	run.state.fight = 2
	set_up(run)
	to_play()
	w.versus.clock = 3
	wait(5)
	check("so has his team", w.versus.phase == "over" and w.versus.places == [2, 2, 1, 1], w.versus.places)
	# Everybody else goes on as before.
	fresh()
	w.add_fighter(GameData.load_character("talon"))
	w.versus = Versus.new(w, {"stocks": 3, "minutes": 1, "tie": "percent", "start_percent": 0, "launch_rate": 1.0})
	to_play()
	w.fighters[1].percent = 20.0
	w.versus.clock = 2
	wait(4)
	check("in a usual match whoever is ahead still wins", w.versus.has_won(0), w.versus.places)


func test_points() -> void:
	var run = new_run("flak", "normal")
	set_up(run)
	to_play()
	w.versus.clock = 200 * 60
	w.versus.tally[0].merge({"kos": 2, "dealt": 210.4, "best_combo": 6}, true)
	w.versus.stocks = [2, 1]
	drop(1)
	check("the fight is over", w.versus.phase == "over", w.versus.phase)
	w.versus.tally[0].kos = 2
	var o: Dictionary = run.finish(w.versus)
	var sum := 0
	for line in o.lines:
		sum += line[2]
	check("it counts what he did", o.won and o.lines.map(func(l): return l[0]) == ["Fight won", "Knockouts", "Damage dealt", "Longest combo", "Stocks left", "Time left"], o.lines)
	check("each at its price", o.lines[1][2] == 600 and o.lines[2][2] == 1050 and o.lines[3][2] == 300 and o.lines[4][2] == 1000 and absi(o.lines[5][2] - 995) <= 10, o.lines)
	check("times the difficulty", o.sum == roundi(sum * 1.5) and run.state.score == o.sum, [o.sum, sum])
	check("and on to the next one", run.state.fight == 1 and not run.is_done())
	var second = new_run("flak", "normal")
	second.state.fight = 1
	check("a later fight is worth more", second.points_for(w.versus)[0][2] > o.lines[0][2])


func test_continues() -> void:
	var run = new_run("yuzu", "hard")
	run.state.score = 9001
	run.state.fight = 2
	set_up(run)
	to_play()
	w.versus.clock = 2
	wait(4)
	var o: Dictionary = run.finish(w.versus)
	check("a lost fight brings nothing", not o.won and o.sum == 0 and run.state.score == 9001 and run.state.lost and run.state.fight == 2, run.state)
	run.go_on()
	check("a continue costs half, and the same fight waits", run.state.score == 4500 and run.state.continues == 1 and not run.state.lost and run.state.fight == 2, run.state)
	run.go_on()
	check("nobody pays twice", run.state.score == 4500 and run.state.continues == 1)
	check("whoever needed one gets no bonus", run.bonus() == 0 and new_run("yuzu", "hard").bonus() == 10000, new_run("yuzu", "hard").bonus())


func test_kept_and_found_again() -> void:
	var run = new_run("bruno", "hard", 5)
	run.state.merge({"fight": 3, "score": 12345, "continues": 2, "frames": 9000, "lost": true}, true)
	var text := JSON.stringify(run.state)
	var again = Arcade.recall(how, roster, stages, JSON.parse_string(text))
	check("a run comes back from its file as it was", again != null and again.state == run.state, again.state if again else null)
	check("with whole numbers", again.state.fight is int and again.state.score is int)
	check("and the same fight", again.fight() == run.fight() and again.rules() == run.rules())
	var bad := [["fight", 7], ["fight", -1], ["fight", "2"], ["fighter", "nobody"], ["difficulty", "silly"], ["difficulty", 3.0], ["line", []], ["line", 3], ["lost", 1], ["score", null], ["continues", INF]]
	for b in bad:
		var s: Dictionary = JSON.parse_string(text)
		s[b[0]] = b[1]
		check("one with %s in %s is none" % [b[1], b[0]], Arcade.recall(how, roster, stages, s) == null)
	for b in [["foes", ["nobody"]], ["foes", []], ["stage", "moon"], ["friend", "flak"], ["friend", 2.0]]:
		var s: Dictionary = JSON.parse_string(text)
		s.line[0][b[0]] = b[1]
		check("nor one with %s in a fight's %s" % [b[1], b[0]], Arcade.recall(how, roster, stages, s) == null)
	check("nor nothing at all", Arcade.recall(how, roster, stages, null) == null and Arcade.recall(how, roster, stages, {}) == null)


func test_rollback_keeps_it() -> void:
	var run = new_run("flak", "easy")
	run.state.fight = 4
	set_up(run)
	to_play()
	var kept := Keeper.new(w).save()
	drop(2)
	wait(30)
	var then: int = w.state_hash()
	Keeper.new(w).restore(kept)
	drop(2)
	wait(30)
	check("an uneven match can be taken back and played again", w.state_hash() == then)


func tape_with(rules: Dictionary, many := 2) -> bool:
	var tape = Recording.new()
	tape.begin(many)
	var habit := {"tap_jump": true, "input_buffer_frames": 4}
	tape.head = {"version": "1", "print": 1, "when": 1, "stage": "airstrip", "rules": rules, "fighters": ["flak", "talon"], "colors": [0, 0], "names": ["P1", "CPU 3"], "teams": [], "habits": [habit, habit],
		"numbers": {}, "me": -1, "check_every": 60, "frames": 0, "kos": [], "played": 0, "winner": -1, "kept": false}
	tape.add([Pad.new(), Pad.new()])
	tape.head.frames = 1
	var again = Recording.from_bytes(tape.to_bytes())
	return again != null and again.head.rules == rules


func test_replays_know_the_rules() -> void:
	var run = new_run()
	check("the rules of a fight go through a file unchanged", tape_with(run.rules()), run.rules())
	var usual := {"stocks": 3, "minutes": 8, "tie": "percent", "start_percent": 0, "launch_rate": 1.0}
	check("so do usual ones", tape_with(usual))
	for bad in [{"each": [{}]}, {"each": 3}, {"each": [{}, {"stocks": "x"}]}, {"each": [{}, {"launch": -1.0}]}, {"each": [{}, {"other": 1}]}, {"each": [{}, 4]}, {"against_clock": "x"}]:
		check("a file with %s is none" % bad, not tape_with(usual.merged(bad)))
