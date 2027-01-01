extends RefCounted
## One run through the Arcade: who waits where, what each fight is like, and what it is worth.
##
## It plays nothing itself. view/solo.gd asks for the next fight, plays it, and tells how it went. All that has to be
## remembered is in "state", which is plain enough to be saved as it is, so that a run can be left and gone on with later.
##
## data/arcade.json:
##   difficulties   stocks, their_stocks: lives each. launch, their_launch: how far you and they fly, times this.
##                  levels: how well the computer plays, for each fight. health: how much the boss can take. score: all points times this
##   fights         foes: who waits there. "a" to "d" are the others in a different order every run, "rival" is his rival
##                  from "rivals", "me" is himself, and "boss" is the one from "boss", whom nobody can pick. friend: who fights on his side. stages: where, or else at home at
##                  the first foe's ("homes"). theirs, yours: stocks, percent and launch, if they differ from the difficulty
##   points         what counts, and how much
##   continue_share what is left of the points after a continue

const MOST_CONTINUES := 999
const LETTERS := ["a", "b", "c", "d"]

var how: Dictionary
## {fighter, color, difficulty, fight, score, continues, frames, lost, line}
## fight is the number of the one that comes next, from 0. lost: he has lost it, and goes on only with a continue.
## line has for every fight {foes, friend, stage}.
var state: Dictionary


func _init(numbers: Dictionary, kept := {}) -> void:
	how = numbers
	state = kept


## A new run. roster is everybody there is.
static func start(numbers: Dictionary, roster: Array, fighter: String, color: int, difficulty: String, rng: RandomNumberGenerator):
	var run = new(numbers)
	run.state = {"fighter": fighter, "color": color, "difficulty": difficulty, "fight": 0, "score": 0, "continues": 0, "frames": 0, "lost": false,
		"line": _line_up(numbers, roster, fighter, rng)}
	return run


## Who waits in which fight. Of all orders the one that shows the most stages, and none twice in a row.
static func _line_up(numbers: Dictionary, roster: Array, fighter: String, rng: RandomNumberGenerator) -> Array:
	var rival: String = numbers.rivals[fighter]
	var others := roster.filter(func(id): return id != fighter and id != rival)
	var best := []
	var most := -1
	for t in 24:
		for i in range(others.size() - 1, 0, -1):
			var k := rng.randi_range(0, i)
			var o = others[i]
			others[i] = others[k]
			others[k] = o
		var who := {"rival": rival, "me": fighter, "boss": numbers.boss}
		for i in LETTERS.size():
			who[LETTERS[i]] = others[i % others.size()]
		var line := []
		var before := ""
		for f in numbers.fights:
			var foes: Array = f.foes.map(func(key): return who[key])
			var wanted: Array = f.get("stages", []) + foes.map(func(id): return numbers.homes[id])
			var fresh := wanted.filter(func(s): return s != before)
			before = (fresh if fresh else wanted)[0]
			line.append({"foes": foes, "friend": who.get(f.get("friend", ""), ""), "stage": before})
		var seen := {}
		for i in line.size():
			seen[line[i].stage] = true
		var worth := seen.size() - 10 * range(1, line.size()).filter(func(i): return line[i].stage == line[i - 1].stage).size()
		if best.is_empty() or worth > most:
			best = line
			most = worth
	return best


## A run that was saved, or null if this is not one, or one that the numbers of today have no place for.
static func recall(numbers: Dictionary, roster: Array, stages: Array, kept: Variant):
	if not kept is Dictionary:
		return null
	var s: Dictionary = kept.duplicate(true)
	for key in ["color", "fight", "score", "continues", "frames"]:
		if not (s.get(key) is float or s.get(key) is int) or not is_finite(s[key]) or s[key] < 0:
			return null
		s[key] = int(s[key])
	if s.get("line") is Array and s.line.size() == numbers.fights.size() - 1 and numbers.fights[-1].kind == "boss":
		# Begun before there was a boss. He waits behind the last one now.
		s.line.append({"foes": [numbers.boss], "stage": numbers.fights[-1].stages[0], "friend": ""})
	if not s.get("fighter") in roster or not s.get("lost") is bool or not s.get("line") is Array or s.line.size() != numbers.fights.size() or s.fight >= s.line.size():
		return null
	if not s.get("difficulty") is String or not numbers.difficulties.any(func(d): return d.id == s.difficulty):
		return null
	for i in s.line.size():
		var l: Variant = s.line[i]
		if not l is Dictionary or not l.get("foes") is Array or l.foes.size() != numbers.fights[i].foes.size() or not range(l.foes.size()).all(func(k): return l.foes[k] == numbers.boss if numbers.fights[i].foes[k] == "boss" else l.foes[k] in roster):
			return null
		if not l.get("stage") in stages or not l.get("friend") is String or not (l.friend in roster if numbers.fights[i].has("friend") else l.friend == ""):
			return null
	return new(numbers, s)


func many() -> int:
	return how.fights.size()


func difficulty() -> Dictionary:
	return how.difficulties[how.difficulties.find_custom(func(d): return d.id == state.difficulty)]


## What there is to know about a fight: {kind, title, about, foes, friend, stage, level, yours, theirs}.
func fight(n: int = state.fight) -> Dictionary:
	var f: Dictionary = how.fights[n]
	var d := difficulty()
	var out := {"kind": f.kind, "title": f.title, "about": f.about, "level": int(d.levels[n]),
		"yours": {"stocks": int(d.stocks), "percent": 0.0, "launch": float(d.launch)}, "theirs": {"stocks": int(d.their_stocks), "percent": 0.0, "launch": float(d.their_launch)}}
	out.merge(state.line[n])
	for side in ["yours", "theirs"]:
		for key in f.get(side, {}):
			out[side][key] = int(f[side][key]) if key == "stocks" else float(f[side][key])
	if f.kind == "boss":
		out.theirs["health"] = float(d.health)
	return out


## Who fights: [{id, color, level, team}], himself first. level is 0 for the one who is no computer.
func sides(n: int = state.fight) -> Array:
	var f := fight(n)
	var out := [{"id": state.fighter, "color": state.color, "level": 0, "team": 0}]
	if f.friend != "":
		out.append({"id": f.friend, "color": 0, "level": f.level, "team": 0})
	for id in f.foes:
		out.append({"id": id, "color": 0, "level": f.level, "team": 1})
	return out


## The rules of a fight, for sim/versus.gd.
func rules(n: int = state.fight) -> Dictionary:
	var f := fight(n)
	var all := sides(n)
	return {"stocks": f.yours.stocks, "minutes": int(how.minutes), "tie": "percent", "start_percent": 0, "launch_rate": 1.0, "set_length": 1, "teams": all.size() > 2, "team_damage": false,
		"each": all.map(func(s): return f.yours.duplicate() if s.team == 0 else f.theirs.duplicate()), "against_clock": 0}


## What a fight that he has won is worth: [[what, how much of it, points]].
func points_for(versus, n: int = state.fight) -> Array:
	var p: Dictionary = how.points
	var t: Dictionary = versus.tally[0]
	var out := [["Fight won", "", int(p.win + p.each_fight * n)]]
	if t.kos > 0:
		out.append(["Knockouts", str(t.kos), int(t.kos * p.knockout)])
	if roundi(t.dealt) > 0:
		out.append(["Damage dealt", "%d%%" % roundi(t.dealt), int(roundi(t.dealt) * p.damage)])
	if t.best_combo >= p.combo_from:
		out.append(["Longest combo", "%d hits" % t.best_combo, int(t.best_combo * p.combo_hit)])
	if versus.stocks[0] > 0:
		out.append(["Stocks left", str(versus.stocks[0]), int(versus.stocks[0] * p.stock)])
	if versus.clock > 0:
		out.append(["Time left", versus.time_text(), int(versus.clock / 60) * int(p.second)])
	return out


## The fight is over. Returns {won, lines, times, sum}: sum is what he gets for it, with the difficulty in it.
func finish(versus) -> Dictionary:
	var out := {"won": versus.has_won(0), "lines": [], "times": float(difficulty().score), "sum": 0}
	state.frames += int(versus.played)
	if not out.won:
		state.lost = true
		return out
	out.lines = points_for(versus)
	out.sum = roundi(out.lines.reduce(func(so_far, line): return so_far + line[2], 0) * out.times)
	state.score += out.sum
	state.fight += 1
	return out


func is_done() -> bool:
	return state.fight >= many()


## What a continue would leave him.
func after_continue() -> int:
	return int(state.score * how.continue_share)


## He gets up again, for a price.
func go_on() -> void:
	if state.lost:
		state.score = after_continue()
		state.continues = mini(state.continues + 1, MOST_CONTINUES)
		state.lost = false


## What there is on top for whoever never needed a continue.
func bonus() -> int:
	return roundi(how.points.no_continue * difficulty().score) if state.continues == 0 else 0
