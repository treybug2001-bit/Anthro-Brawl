extends "res://tests/base.gd"
## What makes a boss one: nothing moves him until he has lost his balance or the last of his health, nobody gets hold of him,
## he loses his temper at half of it, and the computer that plays him puts on a fight.

const Arcade := preload("res://sim/arcade.gd")
const Versus := preload("res://sim/versus.gd")
const Recording := preload("res://sim/recording.gd")
const Keeper := preload("res://sim/keeper.gd")
const BossBrain := preload("res://sim/boss_brain.gd")
const Cpu := preload("res://sim/cpu.gd")

var how: Dictionary = GameData.load_json("res://data/arcade.json")
var bosses: Dictionary = GameData.load_json("res://data/bosses.json")
var settings: Dictionary = GameData.load_json("res://data/settings.json")
## The boss of this fight, and what makes him one.
var b
var rules_: Dictionary


## One against the boss, on his stage, and the fight has begun.
func meet(id := "flak", health := 300.0) -> void:
	var d = GameData.new()
	d.load_all()
	d.use_stage("arena")
	w = World.new(d)
	f = w.add_fighter(GameData.load_character(id))
	b = w.add_fighter(GameData.load_character("magnus"))
	rules_ = b.character.boss
	w.versus = Versus.new(w, {"stocks": 2, "minutes": 5, "tie": "percent", "start_percent": 0, "launch_rate": 1.0, "set_length": 1, "teams": false, "team_damage": false, "against_clock": 0,
		"each": [{"stocks": 2, "percent": 0.0, "launch": 1.0}, {"stocks": 1, "percent": 0.0, "launch": 1.0, "health": health}]}, [])
	while w.versus.phase == "count":
		two()
	two(Pad.new(), Pad.new(), 20)


func two(mine = null, his = null, frames := 1) -> Array:
	var all := []
	for i in frames:
		w.step([mine if mine else Pad.new(), his if his else Pad.new()])
		all.append_array(w.events)
	return all


func stand(px: float, his := 0.0) -> void:
	for it in [[f, px], [b, his]]:
		it[0].x = it[1]
		it[0].vx = 0.0
		it[0].facing = 1 if it[1] < [his, px][int(it[0] == b)] else -1
		it[0]._stand_on(0)
		it[0]._set_state("wait", 0)


## One blow of his, from close by. Returns all that happened.
func blow(press = null, frames := 50) -> Array:
	stand(b.x - 12.0, b.x)
	two()
	var all := two(press if press else Pad.make(0, 0, Pad.ATTACK))
	return all + two(Pad.new(), Pad.new(), frames)


func kinds(events: Array) -> Array:
	return events.map(func(e): return e.type)


func test_nobody_else_has_health() -> void:
	meet()
	check("he has health and the other one has none", b.health == 300.0 and f.health == 0.0, [b.health, f.health])
	check("and only he is tough", b.is_tough() and not f.is_tough())
	w.versus = Versus.new(w, {"stocks": 2, "minutes": 5, "tie": "percent", "start_percent": 0, "launch_rate": 1.0, "set_length": 1, "teams": false, "team_damage": false, "against_clock": 0,
		"each": [{"stocks": 2, "percent": 0.0, "launch": 1.0, "health": 100.0}, {"stocks": 1, "percent": 0.0, "launch": 1.0, "health": 100.0}]}, [])
	check("whoever is no boss gets none, whatever a file says", f.health == 0.0, f.health)
	check("nobody can pick him", not "magnus" in settings.roster and settings.bosses == ["magnus"], settings.roster)


func test_blows_hurt_but_do_not_move_him() -> void:
	meet()
	var at: float = b.x
	var all := blow()
	check("it hurts", b.percent > 0.0, b.percent)
	check("but he stands", b.state == "wait" and absf(b.x - at) < 3.0 and "armor" in kinds(all) and not "hit" in kinds(all), [b.state, b.x, kinds(all)])
	check("both feel it", all.any(func(e): return e.type == "armor" and e.victim == 1 and e.attacker == 0 and e.way.x > 0.0), all)
	check("it tells on his balance", near(b.stagger, b.percent, 0.01), [b.stagger, b.percent])
	b.percent = 280.0
	b.stagger = 0.0
	blow(Pad.make(0.55, 0, Pad.ATTACK))
	check("however much he has taken", b.state == "wait" and absf(b.x - at) < 3.0, [b.state, b.x])


func test_he_goes_on_with_his_own_blow() -> void:
	meet()
	stand(-14.0)
	two()
	two(null, Pad.make(-0.55, 0, Pad.ATTACK))
	two(null, null, 3)
	check("he swings", b.move_id == "ftilt", b.move_id)
	two(Pad.make(0, 0, Pad.ATTACK))
	two(null, null, 8)
	check("and is hit in the middle of it", b.percent > 0.0, b.percent)
	check("and swings on", b.move_id == "ftilt", b.state)
	two(null, null, 30)
	check("until it lands", f.percent > 0.0, f.percent)


func test_too_many_take_his_balance() -> void:
	meet()
	b.stagger = rules_.stagger - 1.0
	var all := blow(null, 6)
	check("one too many", "staggered" in kinds(all) and b.open_left > 0 and not b.is_tough(), [kinds(all), b.open_left])
	check("nothing of it is left over", b.stagger == 0.0, b.stagger)
	two(null, null, 70)
	check("he stands there and sees stars", b.state == "dizzy", b.state)
	all = blow(Pad.make(0.55, 0, Pad.ATTACK), 20)
	check("now a blow sends him off", "hit" in kinds(all) and absf(b.x) > 4.0, [kinds(all), b.x, b.state])
	two(null, null, int(rules_.open_frames) + 60)
	check("but not for ever", b.is_tough() and b.state == "wait" and b.open_left == 0, [b.state, b.open_left])


func test_he_comes_to_himself() -> void:
	meet()
	blow()
	var had: float = b.stagger
	two(null, null, int(rules_.calm_after) - 60)
	check("not at once", b.stagger == had, [b.stagger, had])
	two(null, null, 400)
	check("but when nobody hits him for a while", b.stagger == 0.0 and b.percent > 0.0, b.stagger)


func test_nobody_gets_hold_of_him() -> void:
	meet()
	stand(-11.0)
	two()
	two(Pad.make(0, 0, Pad.GRAB))
	var all := two(null, null, 20)
	check("he shakes them off", "escape" in kinds(all) and b.held_by < 0 and f.state != "hold", [kinds(all), f.state])
	b.stagger = rules_.stagger - 0.5
	blow()
	two(null, null, 60)
	check("unless he has lost his balance", b.state == "dizzy", b.state)
	stand(-11.0)
	b._set_state("dizzy", 0)
	two()
	two(Pad.make(0, 0, Pad.GRAB))
	two(null, null, 14)
	check("then they can", b.held_by == 0 and f.state in ["catch", "hold"], [f.state, b.state])
	two(null, null, 10)
	two(Pad.make(-1, 0))
	all = two(null, null, 60)
	check("and throw him", b.held_by < 0 and b.percent > 10.0, [b.percent, f.state])


func test_a_pummel_is_not_the_end() -> void:
	meet()
	b.open_left = 200
	b.percent = b.health - 1.0
	stand(-11.0)
	two()
	two(Pad.make(0, 0, Pad.GRAB))
	two(null, null, 24)
	check("he is held", b.held_by == 0, b.state)
	two(Pad.make(0, 0, Pad.ATTACK))
	two(null, null, 20)
	check("the last of his health takes a real blow", b.percent < b.health and b.health - b.percent < 1.0, b.percent)


func test_the_last_blow() -> void:
	for id in settings.roster:
		meet(id)
		b.percent = b.health - 1.0
		var all := blow(null, 200)
		check("%s: a jab is enough when nothing is left" % id, w.versus.phase == "over" and w.versus.has_won(0) and "ko" in kinds(all), [w.versus.phase, b.x, b.y, b.percent])


func test_no_line_ends_it() -> void:
	meet()
	b._leave_ground()
	b._set_state("fall", 0)
	b.x = w.blast.right + 50.0
	two(null, null, 4)
	check("he is not got rid of over the side", w.versus.stocks[1] == 1 and b.x < w.blast.right, [b.x, w.versus.stocks])
	b.y = w.blast.top + 60.0
	two(null, null, 4)
	check("nor over the top", w.versus.stocks[1] == 1, b.y)


func test_his_temper() -> void:
	meet()
	var before: float = b.damage_of({"damage": 10.0})
	b.percent = b.health * rules_.rage_at
	var all := two(null, null, 3)
	check("half of it gone, and he loses his temper", b.enraged and kinds(all).count("rage") == 1, kinds(all))
	check("his blows do more", near(b.damage_of({"damage": 10.0}), before * rules_.rage_damage), [before, b.damage_of({"damage": 10.0})])
	all = two(null, null, 60)
	check("once is enough", not "rage" in kinds(all))


func test_his_moves() -> void:
	meet()
	var moves: Dictionary = b.character.moves
	check("there is a plan for everything he does, and he can do all of it", bosses.magnus.plans.all(func(p): return moves.has(p.move)), bosses.magnus.plans.map(func(p): return p.move))
	# Close enough for each, he hits with each of them.
	for q in [["jab", 18, 0], ["ftilt", 46, 0], ["dtilt", 40, 0], ["utilt", 22, 22], ["fsmash", 26, 0], ["fsmash", 41, 0], ["usmash", 4, 36], ["dsmash", 32, 0], ["nspecial", 30, 0], ["uspecial", 34, 34], ["sspecial", 78, 0], ["dspecial", 60, 0]]:
		meet()
		stand(-float(q[1]))
		two()
		if q[2] > 0:
			f._leave_ground()
			f._set_state("fall", 0)
		var brain = BossBrain.new(1, 9, bosses.magnus, 1)
		var press = brain._press(q[0], -1.0)
		two(null, press)
		for i in 110:
			if q[2] > 0:
				f.x = -float(q[1])
				f.y = float(q[2])
				f.vy = 0.0
			var pad = Pad.new()
			if b.move.has("leap"):
				brain._target = 0
				pad = brain._in_a_blow(b, {"at": Vector2(f.x, f.y), "speed": Vector2.ZERO, "grounded": true})
			two(null, pad)
			if f.percent > 0.0:
				break
		check("his %s reaches somebody %d away and %d up" % [q[0], q[1], q[2]], f.percent > 0.0, [b.state, b.move_id, b.x])
	# And they can all be seen coming.
	var early := []
	for id in moves:
		for h in moves[id].get("hitboxes", []):
			if not id.ends_with("_land") and h.active[0] < 9:
				early.append([id, h.active[0]])
	check("none of them comes out of nowhere", early.is_empty(), early)


func test_the_floor_shakes() -> void:
	for id in ["fsmash", "dspecial", "nspecial"]:
		meet()
		stand(-70.0)
		two(null, BossBrain.new(1, 5, bosses.magnus, 1)._press(id, -1.0))
		var all := kinds(two(null, null, 130))
		check("once when he does %s" % id, all.count("roar" if id == "nspecial" else "quake") == 1, all)


func fight(id: String, level: int, mine: int, seed_ := 1, longest := 18000) -> Dictionary:
	meet(id)
	Cpu.learn(w.data, f.character)
	var pair := [Cpu.new(0, mine, seed_) if mine > 0 else null, BossBrain.new(1, level, bosses.magnus, seed_)]
	var used := {}
	var said := {}
	var still := 0
	var longest_still := 0
	for i in longest:
		two(pair[0].think(w) if pair[0] else Pad.new(), pair[1].think(w))
		if b.move_id != "" and b.state_frame == 1:
			used[b.move_id] = used.get(b.move_id, 0) + 1
		still = still + 1 if b.state == "wait" and f.state not in ["gone", "revive"] else 0
		longest_still = maxi(longest_still, still)
		for e in w.events:
			said[e.type] = said.get(e.type, 0) + 1
		if w.versus.phase == "over":
			break
	return {"used": used, "said": said, "still": longest_still, "errors": b.errors + f.errors}


func test_the_computer_as_him() -> void:
	var weak := fight("flak", 2, 0, 3)
	check("whoever does nothing is beaten, by the weakest too", w.versus.phase == "over" and not w.versus.has_won(0), [w.versus.phase, w.versus.played])
	check("with many different blows", weak.used.size() >= 6, weak.used)
	check("he never stands about", weak.still < 200, weak.still)
	var slow: int = w.versus.played
	var strong := fight("flak", 9, 0, 3)
	check("the best one is quicker about it", w.versus.played < slow, [w.versus.played, slow])
	check("no rule is broken on the way", weak.errors.is_empty() and strong.errors.is_empty(), [weak.errors, strong.errors])


func test_he_shows_that_he_is_angry() -> void:
	meet()
	var brain = BossBrain.new(1, 5, bosses.magnus, 4)
	stand(-60.0)
	b.percent = 160.0
	var done := []
	for i in 400:
		two(null, brain.think(w))
		if b.move_id != "" and not b.move_id in done:
			done.append(b.move_id)
	check("the first thing he does is roar", done[0] == "nspecial", done)


func test_the_same_twice() -> void:
	var out := []
	for i in 2:
		fight("yuzu", 7, 6, 11, 1500)
		out.append(w.state_hash())
	check("the same fight comes out the same", out[0] == out[1], out)
	meet("yuzu")
	var keeper = Keeper.new(w)
	b.percent = 149.0
	b.stagger = rules_.stagger - 2.0
	two(null, null, 5)
	var kept: Array = keeper.save()
	for i in 2:
		blow(null, 90)
		out.append([w.state_hash(), b.stagger, b.open_left, b.enraged, b.percent])
		keeper.restore(kept)
	check("and so does a moment that is played again", out[2] == out[3] and out[2][2] > 0, [out[2], out[3]])
	check("with his health as it was", b.health == 300.0 and b.percent == 149.0 and b.open_left == 0 and not b.enraged, [b.health, b.percent, b.open_left])


func test_the_arcade_ends_with_him() -> void:
	var rng := RandomNumberGenerator.new()
	for id in settings.roster:
		var run = Arcade.start(how, settings.roster, id, 0, "normal", rng)
		run.state.fight = run.many() - 1
		var last: Dictionary = run.fight()
		check("%s meets him last" % id, last.kind == "boss" and last.foes == ["magnus"] and last.stage == "arena" and run.rules().each[1].health > 0.0 and run.rules().each[1].stocks == 1, last)
		check("...and nowhere else", range(run.many() - 1).all(func(n): return not "magnus" in run.fight(n).foes))
	check("harder difficulties give him more", range(1, 4).all(func(i): return how.difficulties[i].health > how.difficulties[i - 1].health))
	var run = Arcade.start(how, settings.roster, "flak", 0, "normal", rng)
	var old: Dictionary = JSON.parse_string(JSON.stringify(run.state))
	old.line.pop_back()
	old.fight = 5
	var again = Arcade.recall(how, settings.roster, settings.stages, old)
	check("a run from before there was a boss leads to him too", again != null and again.many() == 7 and again.fight(6).foes == ["magnus"] and again.state.fight == 5, again)
	var wrong: Dictionary = JSON.parse_string(JSON.stringify(run.state))
	wrong.line[6].foes = ["flak"]
	check("but nobody else can wait there", Arcade.recall(how, settings.roster, settings.stages, wrong) == null)
	check("a replay may hold his health", Recording._is_own({"stocks": 1, "percent": 0.0, "launch": 1.0, "health": 300.0}))
