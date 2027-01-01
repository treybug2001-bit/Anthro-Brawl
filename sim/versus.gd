extends RefCounted
## A real match for two to four, everyone for himself or in teams: the count before it, stocks, the clock, coming back
## after a knockout, dropping out, and who wins.
## It counts frames like the rest of the simulation, so the same inputs always play the same match.
##
## Rules, from data/rules.json or changed by the players:
##   stocks         lives each. 0 is endless: knockouts are counted instead, and the clock ends it
##   minutes        length of the match. 0 is no clock
##   tie            who wins when time runs out on equal stocks: "percent" or "sudden death"
##   start_percent  damage everyone begins every stock with
##   launch_rate    all knockback times this
##   teams          teams fight each other. A team is out with the last stock of its last fighter, and wins or loses together
##   team_damage    attacks reach teammates too. Only means something with teams
## and some that only uneven matches have, like those of the solo modes:
##   each           for every fighter his own {stocks, percent, launch, health}: lives, damage to start with, and how far he
##                  flies, times this. health is all a boss can take (see sim/fighter.gd), and only bosses have it
##                  line, for a place that several fill one after the other: [{id, color, level, percent, launch, health}].
##                  There are as many stocks as there are names in it. When one is knocked out, the next one comes
##   against_clock  the team that has lost when time runs out, whoever is ahead. Only for two sides
##   targets        true if it is over once all targets of the stage are broken, see sim/targets.gd. For one who is alone
##   count          how many numbers are counted before it begins, if not three
##   against_tie    the team that has lost if the last ones on both sides fall together. Without it there is a sudden death

const Pad := preload("res://sim/pad.gd")
const GameData := preload("res://sim/game_data.gd")
const FPS := 60

var world
var rules: Dictionary
var c: Dictionary

## "count" until GO, "play", then "over".
var phase := "count"
## Frames spent in this phase.
var age := 0
## Frames left on the clock, or -1 without one.
var clock := -1
## Frames of actual play so far, in all.
var played := 0
var sudden := false
var stocks: Array = []
## Which team everyone is on. Without teams everyone is one of his own.
var team: Array = []
## Who has won, or -1. Of a team, whoever has done best. Only means something once the phase is "over".
var winner := -1
## What ended it: "stocks", "time", "sudden death", "called" or "left".
var ended_by := ""
## One record per fighter, for the results: {kos, selfs, falls, dealt, best_combo}. falls counts every stock lost.
## What he does to his own team is no merit, and only counts as "own": the damage he has done them.
var tally: Array = []
## Where everyone has come in: 1 for the winner, or 0 while it is still open. A team comes in together.
var places: Array = []

## For each place the number of the one in his line who fights right now, from 0.
var turn: Array = []
## Who knocked this one out the last time, or -1.
var felled_by: Array = []
## Everybody who is in a line: {id: character}
var cast := {}

## The players have had enough: whoever is ahead wins on the next frame.
var called := false
## Who has gone home in the middle of it, for each fighter.
var quit: Array = []

## Who was knocked out on this frame and whose doing it was, until it is judged: [[fighter, by]]
var _out: Array = []


## sides: for each fighter the team he is on, or nothing if everyone fights for himself.
func _init(w, how: Dictionary, sides: Array = []) -> void:
	world = w
	rules = how.duplicate()
	c = w.data.common
	team = sides.duplicate() if in_teams() else range(world.fighters.size())
	world.launch_rate = rules.launch_rate
	clock = int(rules.minutes * 60 * FPS) if rules.minutes > 0 else -1
	for f in world.fighters:
		turn.append(0)
		felled_by.append(-1)
		stocks.append(line_of(f.index).size() if line_of(f.index) else int(own(f.index, "stocks", rules.stocks)))
		cast[f.character.id] = f.character
		tally.append({"kos": 0, "selfs": 0, "falls": 0, "dealt": 0.0, "best_combo": 0})
		if in_teams():
			tally[-1].own = 0.0
		places.append(0)
		quit.append(false)
	for i in world.fighters.size():
		for who in line_of(i):
			if not cast.has(who.id):
				cast[who.id] = GameData.load_character(who.id)
	_line_up(-1.0, still_in())


## A number that this fighter has for himself in an uneven match, or else the one for all.
func own(i: int, key: String, usual: float) -> float:
	var each: Array = rules.get("each", [])
	if i >= each.size():
		return usual
	if each[i].has("line") and each[i].line[turn[i]].has(key):
		return each[i].line[turn[i]][key]
	return each[i].get(key, usual)


## Those who fill this place one after the other, or [] if it is always the same one.
func line_of(i: int) -> Array:
	var each: Array = rules.get("each", [])
	return each[i].get("line", []) if i < each.size() else []


## How many of the others are out, counting everybody in their lines.
func outlasted(i: int) -> int:
	return range(team.size()).filter(func(k): return team[k] != team[i]).reduce(func(sum, k): return sum + (line_of(k).size() if line_of(k) else int(own(k, "stocks", rules.stocks))) - maxi(stocks[k], 0), 0)


## The next one in the line takes this place.
func _bring_next(i: int) -> void:
	turn[i] += 1
	recast(i)
	world.projectiles.list = world.projectiles.list.filter(func(p): return p.owner != i)
	var f = world.fighters[i]
	f.respawn()
	f.leave_play(_way_back(i))
	f.health = own(i, "health", 0.0) if f.character.has("boss") else 0.0


## Whoever has this place now gets his own body, moves and numbers.
func recast(i: int) -> void:
	var line := line_of(i)
	if line:
		var f = world.fighters[i]
		f.character = cast[line[turn[i]].id]
		f.a = f.character.flat


func endless() -> bool:
	return rules.stocks <= 0


func in_teams() -> bool:
	return rules.get("teams", false)


## Do these two fight on the same side? Nobody is his own teammate.
func are_mates(i: int, k: int) -> bool:
	return i != k and team[i] == team[k]


## Do this one's attacks reach that one? Those of a teammate only if the rules say so.
func can_hurt(i: int, k: int) -> bool:
	return team[i] != team[k] or i != k and rules.get("team_damage", false)


## Has he won, by himself or with his team?
func has_won(i: int) -> bool:
	return winner >= 0 and team[i] == team[winner]


## Everyone who still fights.
func still_in() -> Array:
	return _undecided().filter(func(i): return not is_beaten(i))


## Everyone whose place is still open, also those who are out and hope for their team.
func _undecided() -> Array:
	return range(places.size()).filter(func(i): return places[i] == 0)


## The teams these are on, each once.
func _teams_of(who: Array) -> Array:
	var out := []
	for i in who:
		if not team[i] in out:
			out.append(team[i])
	return out


func _members(t: int) -> Array:
	return range(team.size()).filter(func(i): return team[i] == t)


## Out for good, while the others play on.
func is_beaten(i: int) -> bool:
	return quit[i] or not endless() and stocks[i] <= 0


## The marks ("starts") or the places to come back to ("revives") for this many fighters, from left to right.
func _spots(kind: String, count: int) -> Array:
	var stage: Dictionary = world.data.stage
	return stage.get("crowd", {}).get(str(count), stage)[kind]


## The marks for these, in the same order. Teammates stand together, and two teams on the two sides of the stage.
func _marks_for(who: Array) -> Array:
	var starts := _spots("starts", who.size())
	if not in_teams():
		return range(who.size()).map(func(n): return starts[n % starts.size()])
	var sides := _teams_of(who)
	sides.sort()
	if sides.size() == 2 and who.size() > 2:
		# One against two: the gap is between the teams.
		starts = _spots("starts", 4)
	var order := []
	for t in sides:
		order.append_array(who.filter(func(i): return team[i] == t))
	var out := []
	for i in who:
		var n: int = order.find(i)
		if team[i] == sides[-1]:
			# The last team fills the marks from the right.
			n += starts.size() - order.size()
		var foes: Array = who.filter(func(k): return team[k] != team[i])
		var s: Array = starts[n].duplicate()
		s[2] = 1 if foes.is_empty() or order.find(foes[0]) > order.find(i) else -1
		out.append(s)
	return out


## These on their marks, on the ground, facing the middle, or in teams the others. The others stay out.
## percent is the damage they start with, or -1 for what the rules say.
func _line_up(percent: float, who: Array) -> void:
	world.projectiles.list.clear()
	var starts := _marks_for(who)
	for i in world.fighters.size():
		var f = world.fighters[i]
		if not i in who:
			f.respawn()
			f.leave_play(_way_back(i))
			continue
		var s: Array = starts[who.find(i)]
		f.respawn()
		f.x = s[0]
		f.y = s[1]
		f.prev_x = f.x
		f.prev_y = f.y
		f.facing = int(s[2])
		f._stand_on(f._find_landing(f.x, f.y - 1.0, f.x, f.y + 1.0))
		f._set_state("wait", 0)
		f.percent = percent if percent >= 0.0 else own(i, "percent", rules.start_percent)
		f.health = own(i, "health", 0.0) if f.character.has("boss") else 0.0
		f.update_shapes()
	for f in world.fighters:
		f.pose.restless = true
	phase = "count"
	age = 0


# --- Every frame ---

## Before anything moves. Nobody can act during the count, or once it is over.
func begin_frame(pads: Array) -> Array:
	age += 1
	_out.clear()
	for i in mini(pads.size(), quit.size()):
		if pads[i] and pads[i].buttons & Pad.GONE:
			_go_home(i)
	if phase == "count":
		var each: int = c.match_count_frames
		var numbers := int(rules.get("count", 3))
		if age % each == 1 and age < each * numbers:
			_tell("count", {"number": numbers - age / each})
		if age > each * numbers:
			phase = "play"
			age = 1
			_tell("go", {"sudden": sudden})
	if phase != "play":
		return world.fighters.map(func(_f): return Pad.new())
	return pads


## The world has seen this fighter cross a blast line.
func knocked_out(i: int) -> void:
	var f = world.fighters[i]
	_out.append([i, f.owed_to()])
	f.respawn()
	f.leave_play(_way_back(i))


## Nobody plays this one any more. He is out at once, whatever he had left.
func _go_home(i: int) -> void:
	if quit[i] or phase == "over":
		return
	quit[i] = true
	if places[i] > 0:
		return
	if not endless():
		stocks[i] = 0
	var f = world.fighters[i]
	_tell("quit", {"fighter": i, "x": f.x, "y": f.y + 8.0, "radius": 13.0})
	f.respawn()
	f.leave_play(_way_back(i))


func _way_back(i: int) -> Vector2:
	var spots := _spots("revives", world.fighters.size())
	if line_of(i) and world.fighters.size() == 2:
		# Somebody new does not come in right above the one who waits for him.
		var away := func(s): return absf(s[0] - world.fighters[1 - i].x)
		var far: Array = spots.reduce(func(a, b): return b if away.call(b) > away.call(a) else a)
		return Vector2(far[0], far[1])
	return Vector2(spots[i % spots.size()][0], spots[i % spots.size()][1])


## After everything has moved and hit.
func end_frame() -> void:
	_note_combos()
	if phase == "over":
		return
	if phase == "play":
		played += 1
	for o in _out:
		_lose_stock(o[0], o[1])
	if _undecided().any(is_beaten) and _drop_out():
		return
	for f in world.fighters:
		if f.state == "gone" and f.state_frame >= int(c.match_gone_frames) and not is_beaten(f.index):
			if line_of(f.index):
				_bring_next(f.index)
			f.change_state("revive", 0)
			f.percent = own(f.index, "percent", rules.start_percent)
			_tell("revive", {"fighter": f.index})
	if phase == "play" and rules.get("targets", false) and world.targets.left() == 0:
		places.fill(1)
		_finish("targets")
		return
	if phase == "play" and called:
		_rank(true)
		# Nobody plays on for this. The first of those who are level has it.
		var level := _teams_of(_in_place(1))
		for t in level.slice(1):
			for i in _members(t):
				places[i] = 2
		_finish("called")
		return
	if phase == "play" and clock > 0:
		clock -= 1
		if clock == 0:
			_tell("time", {})
			if rules.has("against_clock"):
				for t in _teams_of(_undecided()):
					_place(t, 2 if t == int(rules.against_clock) else 1)
			else:
				_rank(rules.tie == "percent")
			_finish("time")


func _lose_stock(i: int, by: int) -> void:
	if not endless():
		stocks[i] -= 1
	tally[i].falls += 1
	felled_by[i] = by
	if by < 0:
		tally[i].selfs += 1
	elif not are_mates(by, i):
		tally[by].kos += 1
	_tell("stock", {"fighter": i, "left": stocks[i], "by": by})
	if in_teams() and is_beaten(i):
		_tell_beaten(i)


## Out for good, while his team fights on.
func _tell_beaten(i: int) -> void:
	if _members(team[i]).any(func(k): return not is_beaten(k)):
		_tell("beaten", {"fighter": i, "place": 0})


## Somebody has taken damage. Throws, needles and counters all count.
func note_damage(by: int, to: int, amount: float) -> void:
	if phase == "play":
		tally[by]["own" if are_mates(by, to) else "dealt"] += amount


func _note_combos() -> void:
	if phase != "play":
		return
	for r in world.reports.values():
		if r.has("hits") and r.frame == world.frame and not are_mates(r.attacker, r.victim):
			tally[r.attacker].best_combo = maxi(tally[r.attacker].best_combo, r.hits)


# --- Who wins ---

## Knockouts minus falls. Only counts in an endless match. Between two, the other one's own fall is a point too.
func points(i: int) -> int:
	return tally[i].kos - tally[i].falls + (tally[1 - i].selfs if tally.size() == 2 else 0)


## A team that has lost its last stock comes in behind all that are left. Without teams everyone is one of his own.
## Returns true when that was the end of it.
func _drop_out() -> bool:
	var all := _teams_of(_undecided())
	var beaten := all.filter(func(t): return _members(t).all(is_beaten))
	if beaten.is_empty():
		return false
	var went_home := func(t): return _members(t).all(func(i): return quit[i])
	var left := all.size() - beaten.size()
	for t in beaten:
		_place(t, left + 1)
	if left == 0 and beaten.any(went_home):
		# The last ones fall together. Whoever stayed until then comes in before those who went home.
		var stayed := beaten.filter(func(t): return not went_home.call(t))
		if stayed.is_empty():
			stayed = [beaten[0]]
		for t in beaten:
			_place(t, 1 if t in stayed else 1 + stayed.size())
	if left == 0 and rules.has("against_tie"):
		for t in beaten:
			_place(t, 2 if t == int(rules.against_tie) else 1)
	if left > 1:
		for i in range(team.size()).filter(func(k): return team[k] in beaten):
			_tell("beaten", {"fighter": i, "place": places[i]})
		return false
	for i in _undecided():
		places[i] = 1
	_finish("left" if beaten.all(went_home) else "sudden death" if sudden else "stocks")
	return true


func _place(t: int, at: int) -> void:
	for i in _members(t):
		places[i] = at


func _in_place(at: int) -> Array:
	return range(places.size()).filter(func(i): return places[i] == at)


## Time is up. Every team that is still in gets its place, and everyone on it.
func _rank(by_percent: bool) -> void:
	var all := _teams_of(_undecided())
	for t in all:
		_place(t, 1 + all.filter(func(o): return _is_ahead(_members(o), _members(t), by_percent)).size())


## Are these ahead of those? A team counts everything together.
func _is_ahead(these: Array, those: Array, by_percent: bool) -> bool:
	var a := _worth(these)
	var b := _worth(those)
	if a == b and by_percent:
		# Less damage is better.
		a = -_damage_on(these)
		b = -_damage_on(those)
	return a > b and not is_equal_approx(a, b)


func _worth(who: Array) -> float:
	var out := 0.0
	for i in who:
		out += points(i) if endless() else stocks[i]
	return out


## Whoever is out carries none.
func _damage_on(who: Array) -> float:
	var out := 0.0
	for i in who:
		out += 0.0 if is_beaten(i) else world.fighters[i].percent
	return out


## The places are given. Whoever shares the first one plays on for it.
func _finish(how: String) -> void:
	var first := _in_place(1)
	if _teams_of(first).size() > 1:
		_sudden_death(first.filter(func(i): return not quit[i]))
		return
	winner = first.reduce(func(a, b): return b if is_beaten(a) and not is_beaten(b) or is_beaten(a) == is_beaten(b) and _is_ahead([b], [a], true) else a)
	ended_by = how
	phase = "over"
	age = 0
	_tell("game", {"winner": winner})


## Dead level: one stock each, and so much damage that the next good hit ends it. No clock.
func _sudden_death(who: Array) -> void:
	sudden = true
	clock = -1
	rules.stocks = 1
	for i in stocks.size():
		stocks[i] = 1 if i in who else 0
		if i in who:
			places[i] = 0
	_line_up(c.match_sudden_percent, who)
	_tell("sudden", {})


## Is this the stock that decides it?
func on_last_stock(i: int) -> bool:
	return not endless() and stocks[i] == 1 and _teams_of(still_in()).size() == 2 and _members(team[i]).all(func(k): return k == i or is_beaten(k))


## Is he out for good if he falls now? His mates may still fight on.
func has_none_left_after(i: int) -> bool:
	return not endless() and stocks[i] <= 1


## The clock the way it is shown, "7:59". Rounds up, so it only reads 0:00 when it is over.
func time_text() -> String:
	var seconds := ceili(float(clock) / FPS)
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _tell(type: String, more: Dictionary) -> void:
	var e := {"type": type, "x": 0.0, "y": 0.0}
	e.merge(more)
	world.events.append(e)


func snapshot() -> Array:
	return [phase, age, clock, played, sudden, stocks, winner, ended_by, tally, places, called, quit, rules] + (team if in_teams() else []) + (turn if turn.max() > 0 else [])
