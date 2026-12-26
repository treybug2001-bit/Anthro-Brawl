extends RefCounted
## A real match for two to four, everyone for himself: the count before it, stocks, the clock, coming back after a
## knockout, dropping out, and who wins.
## It counts frames like the rest of the simulation, so the same inputs always play the same match.
##
## Rules, from data/rules.json or changed by the players:
##   stocks         lives each. 0 is endless: knockouts are counted instead, and the clock ends it
##   minutes        length of the match. 0 is no clock
##   tie            who wins when time runs out on equal stocks: "percent" or "sudden death"
##   start_percent  damage everyone begins every stock with
##   launch_rate    all knockback times this

const Pad := preload("res://sim/pad.gd")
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
## Who has won, or -1. Only means something once the phase is "over".
var winner := -1
## What ended it: "stocks", "time", "sudden death", "called" or "left".
var ended_by := ""
## One record per fighter, for the results: {kos, selfs, falls, dealt, best_combo}. falls counts every stock lost.
var tally: Array = []
## Where everyone has come in: 1 for the winner, or 0 while it is still open.
var places: Array = []

## The players have had enough: whoever is ahead wins on the next frame.
var called := false
## Who has gone home in the middle of it, for each fighter.
var quit: Array = []

## Who was knocked out on this frame and whose doing it was, until it is judged: [[fighter, by]]
var _out: Array = []


func _init(w, how: Dictionary) -> void:
	world = w
	rules = how.duplicate()
	c = w.data.common
	world.launch_rate = rules.launch_rate
	clock = int(rules.minutes * 60 * FPS) if rules.minutes > 0 else -1
	for f in world.fighters:
		stocks.append(int(rules.stocks))
		tally.append({"kos": 0, "selfs": 0, "falls": 0, "dealt": 0.0, "best_combo": 0})
		places.append(0)
		quit.append(false)
	_line_up(rules.start_percent, still_in())


func endless() -> bool:
	return rules.stocks <= 0


## Everyone whose place is still open.
func still_in() -> Array:
	return range(places.size()).filter(func(i): return places[i] == 0)


## Out for good, while the others play on.
func is_beaten(i: int) -> bool:
	return quit[i] or not endless() and stocks[i] <= 0


## The marks ("starts") or the places to come back to ("revives") for this many fighters, from left to right.
func _spots(kind: String, count: int) -> Array:
	var stage: Dictionary = world.data.stage
	return stage.get("crowd", {}).get(str(count), stage)[kind]


## These on their marks, on the ground, facing the middle. The others stay out.
func _line_up(percent: float, who: Array) -> void:
	world.projectiles.list.clear()
	var starts := _spots("starts", who.size())
	for i in world.fighters.size():
		var f = world.fighters[i]
		if not i in who:
			f.respawn()
			f.leave_play(_way_back(i))
			continue
		var s: Array = starts[who.find(i) % starts.size()]
		f.respawn()
		f.x = s[0]
		f.y = s[1]
		f.prev_x = f.x
		f.prev_y = f.y
		f.facing = int(s[2])
		f._stand_on(f._find_landing(f.x, f.y - 1.0, f.x, f.y + 1.0))
		f._set_state("wait", 0)
		f.percent = percent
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
		if age % each == 1 and age < each * 3:
			_tell("count", {"number": 3 - age / each})
		if age > each * 3:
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
	if still_in().any(is_beaten) and _drop_out():
		return
	for f in world.fighters:
		if f.state == "gone" and f.state_frame >= int(c.match_gone_frames) and not is_beaten(f.index):
			f.change_state("revive", 0)
			f.percent = rules.start_percent
			_tell("revive", {"fighter": f.index})
	if phase == "play" and called:
		_rank(true)
		# Nobody plays on for this. The first of those who are level has it.
		while places.count(1) > 1:
			places[places.rfind(1)] = 2
		_finish("called")
		return
	if phase == "play" and clock > 0:
		clock -= 1
		if clock == 0:
			_tell("time", {})
			_rank(rules.tie == "percent")
			_finish("time")


func _lose_stock(i: int, by: int) -> void:
	if not endless():
		stocks[i] -= 1
	tally[i].falls += 1
	if by >= 0:
		tally[by].kos += 1
	else:
		tally[i].selfs += 1
	_tell("stock", {"fighter": i, "left": stocks[i], "by": by})


## Somebody has taken damage. Throws, needles and counters all count.
func note_damage(by: int, amount: float) -> void:
	if phase == "play":
		tally[by].dealt += amount


func _note_combos() -> void:
	if phase != "play":
		return
	for r in world.reports.values():
		if r.has("hits") and r.frame == world.frame:
			tally[r.attacker].best_combo = maxi(tally[r.attacker].best_combo, r.hits)


# --- Who wins ---

## Knockouts minus falls. Only counts in an endless match. Between two, the other one's own fall is a point too.
func points(i: int) -> int:
	return tally[i].kos - tally[i].falls + (tally[1 - i].selfs if tally.size() == 2 else 0)


## Whoever has lost his last stock comes in behind everyone who is left. Returns true when that was the end of it.
func _drop_out() -> bool:
	var beaten := still_in().filter(is_beaten)
	var left := places.count(0) - beaten.size()
	for i in beaten:
		places[i] = left + 1
	if left == 0 and beaten.any(func(i): return quit[i]):
		# The last ones fall together. Whoever stayed until then comes in before those who went home.
		var stayed := beaten.filter(func(i): return not quit[i])
		if stayed.is_empty():
			stayed = [beaten[0]]
		for i in beaten:
			places[i] = 1 if i in stayed else 1 + stayed.size()
	if left > 1:
		for i in beaten:
			_tell("beaten", {"fighter": i, "place": places[i]})
		return false
	for i in still_in():
		places[i] = 1
	_finish("left" if beaten.all(func(i): return quit[i]) else "sudden death" if sudden else "stocks")
	return true


## Time is up. Everyone who is still in gets his place.
func _rank(by_percent: bool) -> void:
	var all := still_in()
	for i in all:
		places[i] = 1 + all.filter(func(k): return _is_ahead(k, i, by_percent)).size()


func _is_ahead(i: int, k: int, by_percent: bool) -> bool:
	var a: float = points(i) if endless() else stocks[i]
	var b: float = points(k) if endless() else stocks[k]
	if a == b and by_percent:
		# Less damage is better.
		a = -world.fighters[i].percent
		b = -world.fighters[k].percent
	return a > b and not is_equal_approx(a, b)



## The places are given. Whoever shares the first one plays on for it.
func _finish(how: String) -> void:
	var first := range(places.size()).filter(func(i): return places[i] == 1)
	if first.size() > 1:
		_sudden_death(first)
		return
	winner = first[0]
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
	return not endless() and stocks[i] == 1 and places.count(0) == 2


## The clock the way it is shown, "7:59". Rounds up, so it only reads 0:00 when it is over.
func time_text() -> String:
	var seconds := ceili(float(clock) / FPS)
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _tell(type: String, more: Dictionary) -> void:
	var e := {"type": type, "x": 0.0, "y": 0.0}
	e.merge(more)
	world.events.append(e)


func snapshot() -> Array:
	return [phase, age, clock, played, sudden, stocks, winner, ended_by, tally, places, called, quit, rules]
