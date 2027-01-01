extends "res://tests/base.gd"
## The rules of Survival: who comes in which round, opponents who take each other's place in a running match, damage that
## stays, healing, the end, and what is kept of a run.

const Survival := preload("res://sim/survival.gd")
const Versus := preload("res://sim/versus.gd")
const Recording := preload("res://sim/recording.gd")
const Keeper := preload("res://sim/keeper.gd")

var how: Dictionary = GameData.load_json("res://data/survival.json")
var settings: Dictionary = GameData.load_json("res://data/settings.json")
var all := {"roster": settings.roster, "stages": settings.stages, "sets": {"flak": 5, "halvard": 5, "talon": 5, "yuzu": 5, "bruno": 5, "trotter": 5}}


func new_run(id := "flak", seed_ := 1):
	return Survival.start(how, all, id, 0, seed_)


func to_round(run, n: int) -> void:
	run.state.round = n
	run.state.next = run.next_from("")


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


## Over the line with him, and this one is to blame.
func drop(i: int, by := -1) -> void:
	var it = w.fighters[i]
	it._leave_ground()
	it._set_state("fall", 0)
	it.percent = maxf(it.percent, it.health)
	it.x = w.blast.right + 20.0
	it.y = 20.0
	if by >= 0:
		it.hit_by = by
		it.hit_age = 0
	wait(1)


## Until somebody else stands in this place.
func until_next(i: int) -> int:
	for n in 200:
		if w.fighters[i].state == "revive":
			return n
		wait(1)
	return -1


func test_the_numbers_are_whole() -> void:
	check("there are ten rounds, and it goes on with one of them", how.rounds.size() == 10 and how.again_from > 1 and how.again_from <= 10)
	check("at most three come at the same time", how.rounds.all(func(r): return r.places >= 1 and r.places <= 3 and r.each >= 1))
	check("their levels make sense", how.rounds.all(func(r): return r.levels.size() == 2 and r.levels[0] >= 1 and r.levels[0] <= r.levels[1] and r.levels[1] <= 9))
	check("every fifth round is the boss", range(10).all(func(n): return how.rounds[n].has("health") == (n % 5 == 4)))
	check("the boss comes alone", how.rounds.all(func(r): return not r.has("health") or r.places == 1 and r.each == 1))
	check("he has somewhere to fight", how.boss_stage in all.stages and FileAccess.file_exists("res://data/characters/%s.json" % how.boss))
	check("every line begins with a capital letter", how.rounds.all(func(r): return r.about[0] == r.about[0].to_upper() and r.title[0] == r.title[0].to_upper() and not r.about.ends_with(".")))


func test_it_goes_on_for_ever() -> void:
	var run = new_run()
	var many := 10 - int(how.again_from) + 1
	check("after the last round it starts over from the middle", run.round_of(10).title == run.round_of(how.again_from - 1).title and run.round_of(10 + many).title == run.round_of(10).title)
	check("every fifth one is still the boss", range(40).all(func(n): return run.round_of(n).has("health") == (n % 5 == 4)))
	check("they play better each time", range(10, 40).all(func(n): return run.round_of(n).levels[0] >= run.round_of(n - many).levels[0]))
	check("but nobody better than the best", range(400).all(func(n): return run.round_of(n).levels.max() <= 9))
	check("they do not fly as far", run.round_of(10).launch < run.round_of(how.again_from - 1).launch and range(400).all(func(n): return run.round_of(n).launch >= how.harder.least_launch))
	check("there are more of them", run.round_of(10).each == run.round_of(how.again_from - 1).each + int(how.harder.each))
	check("and the boss has more health", run.round_of(14).health == run.round_of(9).health + how.harder.health)


func test_who_comes() -> void:
	for n in [0, 2, 4, 5, 8, 10, 20]:
		var run = new_run("yuzu", n + 3)
		to_round(run, n)
		var r: Dictionary = run.round_of()
		var next: Dictionary = run.state.next
		check("round %d has the right number of places and names" % (n + 1), next.places.size() == r.places and next.places.all(func(line): return line.size() == r.each) and run.fight().many == r.places * r.each)
		if r.has("health"):
			check("the boss waits at home", next.stage == how.boss_stage and next.places[0][0].id == how.boss)
			continue
		var order := []
		for k in r.each:
			for p in r.places:
				order.append(next.places[p][k])
		check("nobody comes twice in a row", range(1, order.size()).all(func(i): return order[i].id != order[i - 1].id), order.map(func(o): return o.id))
		check("the first one is the weakest, the last one the best", order[0].level == r.levels[0] and order[-1].level == r.levels[1], order.map(func(o): return o.level))
		check("nobody wears what he wears", order.all(func(o): return o.id != "yuzu" or o.color != 0))
		if order.size() <= 30:
			var looks := order.map(func(o): return [o.id, o.color])
			check("nobody looks like one before him", looks.all(func(l): return looks.count(l) == 1), looks)
	var run = new_run()
	var before := ""
	var same := 0
	for n in 30:
		run.state.round = n
		run.state.next = run.next_from(before)
		same += int(run.state.next.stage == before and not run.round_of().has("health"))
		before = run.state.next.stage
	check("never twice on the same stage", same == 0)
	check("the same start gives the same opponents", new_run("flak", 8).state == new_run("flak", 8).state and new_run("flak", 8).state != new_run("flak", 9).state)


func test_one_after_the_other() -> void:
	var run = new_run("flak", 4)
	set_up(run)
	var line: Array = run.state.next.places[0]
	check("he has one stock, they have one each", w.versus.stocks == [1, 5], w.versus.stocks)
	check("they come with some damage, and fly further", w.fighters[1].percent == how.rounds[0].percent and w.launch_rate_on(w.fighters[1]) == how.rounds[0].launch and w.launch_rate_on(f) == how.launch)
	check("no clock runs", w.versus.clock < 0)
	to_play()
	f.percent = 42.0
	for n in 4:
		check("number %d is there" % (n + 1), w.fighters[1].character.id == line[n].id and w.versus.turn == [0, n] and w.versus.outlasted(0) == n, w.versus.turn)
		var was = w.fighters[1]
		drop(1, 0)
		check("knocked out", w.fighters[1].state == "gone" and w.versus.outlasted(0) == n + 1 and w.versus.phase == "play", w.fighters[1].state)
		check("the next one comes soon", until_next(1) in range(20, 90))
		var new_ = w.fighters[1]
		check("it is somebody else in the same place", new_ == was and new_.character.id == line[n + 1].id and new_.a == new_.character.flat, new_.character.id)
		check("as fresh as the first one was", new_.percent == how.rounds[0].percent and new_.stale.is_empty(), [new_.percent, new_.stale])
		check("he comes down away from him", absf(new_.x - f.x) >= w.versus._spots("revives", 2).map(func(s): return absf(s[0] - f.x)).max() - 0.01, [new_.x, f.x])
		check("nobody else has changed", f.percent == 42.0 and f.character.id == "flak" and w.versus.stocks == [1, 4 - n], w.versus.stocks)
		wait(40)
	drop(1, 0)
	wait(2)
	check("after the last one it is over", w.versus.phase == "over" and w.versus.has_won(0) and w.versus.outlasted(0) == 5, [w.versus.phase, w.versus.stocks])


func test_in_pairs() -> void:
	var run = new_run("bruno", 6)
	to_round(run, 2)
	set_up(run)
	var places: Array = run.state.next.places
	check("two against one", w.fighters.size() == 3 and w.versus.team == [0, 1, 1] and w.versus.stocks == [1, 3, 3], w.versus.stocks)
	to_play()
	drop(2, 0)
	until_next(2)
	check("only the one who was knocked out is replaced", w.fighters[2].character.id == places[1][1].id and w.fighters[1].character.id == places[0][0].id and w.versus.turn == [0, 0, 1], w.versus.turn)
	drop(1, 0)
	drop(2, 0)
	until_next(1)
	until_next(2)
	check("everybody counts", w.versus.outlasted(0) == 3 and w.versus.turn == [0, 1, 2], [w.versus.outlasted(0), w.versus.turn])
	check("they do not hurt each other", not w.can_hurt(1, 2) and w.can_hurt(0, 1) and w.can_hurt(2, 0))
	drop(2, 0)
	wait(120)
	check("a place stays empty once its line is through", w.fighters[2].state == "gone" and w.versus.phase == "play" and w.versus.turn == [0, 1, 2], w.versus.turn)


func test_projectiles_go_with_him() -> void:
	var run = new_run("flak", 4)
	run.state.next.places[0][0].id = "yuzu"
	set_up(run)
	to_play()
	for who in [0, 1]:
		w.projectiles.list.append({"owner": who, "kind": "test", "id": who, "x": 0.0, "y": 0.0})
	w.versus._bring_next(1)
	check("what he has thrown is gone with him, and nothing else", w.projectiles.list.map(func(p): return p.owner) == [0], w.projectiles.list)


func test_damage_and_healing() -> void:
	var run = new_run("halvard", 2)
	set_up(run)
	to_play()
	f.percent = 90.0
	for n in 5:
		drop(1, 0)
		until_next(1) if n < 4 else wait(2)
	var o: Dictionary = run.finish(w.versus)
	check("a round survived", o.won and not o.left and o.beaten == 5 and run.state.beaten == 5 and run.state.round == 1 and not run.state.over, run.state)
	check("some of the damage heals", o.before == 90.0 and o.after == 90.0 - how.heal and run.state.percent == o.after, o)
	set_up(run)
	check("and the rest comes along", f.percent == 90.0 - how.heal and w.versus.stocks == [1, 5], f.percent)
	to_play()
	check("it is still there when it begins", f.percent == 90.0 - how.heal)
	f.percent = 20.0
	for n in 5:
		drop(1, 0)
		until_next(1) if n < 4 else wait(2)
	o = run.finish(w.versus)
	check("nobody gets better than unhurt", o.after == 0.0 and run.state.percent == 0.0)
	to_round(run, 4)
	run.state.percent = 120.0
	set_up(run)
	check("the boss has his health", w.fighters[1].health == how.rounds[4].health and w.fighters[1].percent == 0.0, w.fighters[1].health)
	to_play()
	drop(1, 0)
	wait(2)
	o = run.finish(w.versus)
	check("after him more of it heals", o.won and o.after == 120.0 - how.rounds[4].heal, o)


func test_the_end() -> void:
	var run = new_run("talon", 3)
	set_up(run)
	to_play()
	drop(1, 0)
	until_next(1)
	var who: String = w.fighters[1].character.id
	drop(0, 1)
	wait(2)
	check("one fall, and it is over", w.versus.phase == "over" and not w.versus.has_won(0), w.versus.phase)
	var o: Dictionary = run.finish(w.versus)
	check("whom he has beaten still counts", run.state.over and not o.won and o.beaten == 1 and run.state.beaten == 1 and run.state.round == 0, run.state)
	check("and it is known who did it", run.state.by == who, run.state.by)
	run = new_run("talon", 3)
	set_up(run)
	to_play()
	drop(0)
	wait(2)
	run.finish(w.versus)
	check("nobody is blamed for a fall of his own", run.state.by == "" and run.state.beaten == 0, run.state)
	run = new_run("talon", 3)
	set_up(run)
	to_play()
	drop(1, 0)
	o = run.finish(w.versus)
	check("whoever leaves keeps what he has", o.left and not o.won and run.state.over and run.state.beaten == 1, [o, run.state])


func test_both_at_once() -> void:
	var run = new_run("flak", 5)
	to_round(run, 4)
	set_up(run)
	to_play()
	for i in 2:
		var it = w.fighters[i]
		it._leave_ground()
		it._set_state("fall", 0)
		it.percent = 500.0
		it.x = w.blast.right + 20.0
		it.y = 20.0
	wait(3)
	check("if the last two fall together there is no sudden death", w.versus.phase == "over" and not w.versus.sudden, [w.versus.phase, w.versus.sudden])
	var o: Dictionary = run.finish(w.versus)
	check("he is out, and the other one counts", not o.won and run.state.over and o.beaten == 1, o)


func test_which_is_better() -> void:
	var a := {"beaten": 12, "frames": 5000}
	check("more of them is better", Survival.is_better({"beaten": 13, "frames": 9000}, a) and not Survival.is_better({"beaten": 11, "frames": 10}, a))
	check("as many in less time as well", Survival.is_better({"beaten": 12, "frames": 4999}, a) and not Survival.is_better(a, a))
	check("anything is better than nothing, except nothing", Survival.is_better(a, {}) and not Survival.is_better({"beaten": 0, "frames": 5}, {}))


func test_kept_and_found_again() -> void:
	var run = new_run("bruno", 5)
	to_round(run, 7)
	run.state.merge({"beaten": 31, "percent": 61.5, "frames": 9000, "dealt": 1234.5, "combo": 6}, true)
	var text := JSON.stringify(run.state)
	var again = Survival.recall(how, all, JSON.parse_string(text))
	check("a run comes back from its file as it was", again != null and again.state == run.state, again.state if again else null)
	check("with whole numbers", again.state.round is int and again.state.beaten is int and again.state.next.places[0][0].level is int)
	check("and the same round", again.fight() == run.fight() and again.rules() == run.rules() and again.sides() == run.sides())
	for b in [["round", -1], ["round", "2"], ["beaten", INF], ["percent", null], ["fighter", "nobody"], ["fighter", "magnus"], ["over", true], ["over", 1], ["by", 3], ["next", []], ["next", null], ["color", "red"]]:
		var s: Dictionary = JSON.parse_string(text)
		s[b[0]] = b[1]
		check("one with %s in %s is none" % [b[1], b[0]], Survival.recall(how, all, s) == null)
	check("nor nothing at all", Survival.recall(how, all, null) == null and Survival.recall(how, all, {}) == null)
	for b in [["stage", "moon"], ["places", []], ["places", 4], ["places", [[], []]], ["places", [[{"id": "nobody", "color": 0, "level": 3}]]]]:
		var s: Dictionary = JSON.parse_string(text)
		s.next[b[0]] = b[1]
		var fresh = Survival.recall(how, all, s)
		check("if the rounds have changed, others wait: %s" % [b], fresh != null and fresh._is_fair(fresh.state.next) and fresh.state.beaten == 31, fresh.state.next if fresh else null)


func test_rollback_keeps_it() -> void:
	var run = new_run("flak", 4)
	set_up(run)
	to_play()
	var first := Keeper.new(w).save()
	drop(1, 0)
	until_next(1)
	wait(200)
	var second := Keeper.new(w).save()
	var ids := [run.state.next.places[0][0].id, run.state.next.places[0][1].id]
	wait(30)
	var then: int = w.state_hash()
	Keeper.new(w).restore(first)
	check("back before he came, the one before him is there", w.fighters[1].character.id == ids[0] and w.fighters[1].a == w.fighters[1].character.flat and w.versus.turn == [0, 0], w.fighters[1].character.id)
	drop(1, 0)
	until_next(1)
	wait(230)
	check("played again it is the same match", w.state_hash() == then)
	Keeper.new(w).restore(first)
	Keeper.new(w).restore(second)
	check("and forward again he is", w.fighters[1].character.id == ids[1] and w.versus.turn == [0, 1])
	wait(30)
	check("with the same end", w.state_hash() == then)


func tape_with(rules: Variant) -> bool:
	var tape = Recording.new()
	tape.begin(2)
	var habit := {"tap_jump": true, "input_buffer_frames": 4}
	tape.head = {"version": "1", "print": 1, "when": 1, "stage": "airstrip", "rules": rules, "fighters": ["flak", "talon"], "colors": [0, 0], "names": ["P1", "CPU 3"], "teams": [], "habits": [habit, habit],
		"numbers": {}, "me": -1, "check_every": 60, "frames": 0, "kos": [], "played": 0, "winner": -1, "kept": false}
	tape.add([Pad.new(), Pad.new()])
	tape.head.frames = 1
	var again = Recording.from_bytes(tape.to_bytes())
	return again != null and again.head.rules == rules


func test_replays_know_the_line() -> void:
	var run = new_run("flak", 4)
	var rules: Dictionary = run.rules()
	check("a recording keeps the whole line", tape_with(rules))
	to_round(run, 4)
	check("and the boss", tape_with(run.rules()))
	for bad in [[], "flak", [3], [{}], [{"id": "flak"}], [{"id": 3, "color": 0, "level": 1}], [{"id": "flak", "color": 0.5, "level": 1}], [{"id": "flak", "color": 0, "level": 1, "other": 2}], [{"id": "flak", "color": 0, "level": -1}]]:
		var r: Dictionary = rules.duplicate(true)
		r.each[1].line = bad
		check("a line of %s is none" % [bad], not tape_with(r))
	var who: Array = Recording.everybody(["flak", "talon"], rules)
	check("everybody in it is known, each once", rules.each[1].line.all(func(o): return o.id in who) and who.all(func(id): return who.count(id) == 1), who)
	check("a match without one has only its own", Recording.everybody(["flak", "talon"], {"stocks": 3}) == ["flak", "talon"])


func test_other_matches_are_as_before() -> void:
	var d = GameData.new()
	d.load_all()
	w = World.new(d)
	w.add_fighter(GameData.load_character("flak"))
	w.add_fighter(GameData.load_character("talon"))
	w.versus = Versus.new(w, {"stocks": 2, "minutes": 0, "tie": "percent", "start_percent": 0, "launch_rate": 1.0})
	check("their stocks are their own", w.versus.stocks == [2, 2] and w.versus.line_of(1) == [])
	to_play()
	var size: int = w.versus.snapshot().size()
	drop(1, 0)
	until_next(1)
	check("whoever loses one comes back himself", w.fighters[1].character.id == "talon" and w.versus.stocks == [2, 1] and w.versus.turn == [0, 0] and w.versus.snapshot().size() == size)
