extends RefCounted
## A real match: the count before it, stocks, the clock, coming back after a knockout, and who wins.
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
## What ended it: "stocks", "time" or "sudden death".
var ended_by := ""
## One record per fighter, for the results: {kos, selfs, dealt, best_combo}
var tally: Array = []

## Percent of each fighter on the frame before, to see who took how much.
var _percent: Array = []
## Who was knocked out on this frame, until it is judged.
var _out: Array = []


func _init(w, how: Dictionary) -> void:
	world = w
	rules = how.duplicate()
	c = w.data.common
	world.launch_rate = rules.launch_rate
	clock = int(rules.minutes * 60 * FPS) if rules.minutes > 0 else -1
	for f in world.fighters:
		stocks.append(int(rules.stocks))
		tally.append({"kos": 0, "selfs": 0, "dealt": 0.0, "best_combo": 0})
		_percent.append(0.0)
	_line_up(rules.start_percent)


func endless() -> bool:
	return rules.stocks <= 0


## Everyone on their mark, on the ground, facing the middle.
func _line_up(percent: float) -> void:
	world.projectiles.list.clear()
	var starts: Array = world.data.stage.starts
	for i in world.fighters.size():
		var f = world.fighters[i]
		var s: Array = starts[i % starts.size()]
		f.respawn()
		f.x = s[0]
		f.y = s[1]
		f.prev_x = f.x
		f.prev_y = f.y
		f.facing = int(s[2])
		f._stand_on(f._find_landing(f.x, f.y - 1.0, f.x, f.y + 1.0))
		f._set_state("wait", 0)
		f.percent = percent
		_percent[i] = percent
		f.update_shapes()
	phase = "count"
	age = 0


# --- Every frame ---

## Before anything moves. Nobody can act during the count, or once it is over.
func begin_frame(pads: Array) -> Array:
	age += 1
	_out.clear()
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
	_out.append(i)
	var f = world.fighters[i]
	var spots: Array = world.data.stage.revives
	f.hit_age_at_ko = f.hit_age
	f.respawn()
	f.leave_play(Vector2(spots[i % spots.size()][0], spots[i % spots.size()][1]))


## After everything has moved and hit.
func end_frame() -> void:
	_count_damage()
	if phase == "over":
		return
	if phase == "play":
		played += 1
	for i in _out:
		_lose_stock(i)
	if not _out.is_empty() and not endless() and stocks.min() <= 0:
		_finish(_leader(false), "sudden death" if sudden else "stocks")
		return
	for f in world.fighters:
		if f.state == "gone" and f.state_frame >= int(c.match_gone_frames):
			f.change_state("revive", 0)
			f.percent = rules.start_percent
			_tell("revive", {"fighter": f.index})
	if phase == "play" and clock > 0:
		clock -= 1
		if clock == 0:
			_tell("time", {})
			_finish(_leader(rules.tie == "percent"), "time")


func _lose_stock(i: int) -> void:
	if not endless():
		stocks[i] -= 1
	var other: int = 1 - i if world.fighters.size() == 2 else -1
	if other >= 0 and world.fighters[i].hit_age_at_ko <= int(c.match_credit_frames):
		tally[other].kos += 1
	else:
		tally[i].selfs += 1
	_tell("stock", {"fighter": i, "left": stocks[i]})


## Damage is read off the percents, so throws, needles and counters all count.
func _count_damage() -> void:
	for i in world.fighters.size():
		var now: float = world.fighters[i].percent
		if now > _percent[i] and world.fighters.size() == 2 and phase == "play" and not world.fighters[i].state in ["gone", "revive"]:
			tally[1 - i].dealt += now - _percent[i]
		_percent[i] = now
	var r: Dictionary = world.report
	if phase == "play" and r.has("hits") and r.frame == world.frame and r.attacker != r.victim:
		tally[r.attacker].best_combo = maxi(tally[r.attacker].best_combo, r.hits)


# --- Who wins ---

## Knockouts minus own falls. Only counts in an endless match.
func points(i: int) -> int:
	return tally[i].kos - tally[1 - i].kos - tally[i].selfs + tally[1 - i].selfs if tally.size() == 2 else tally[i].kos - tally[i].selfs


## The one who is ahead, or -1 for a dead heat.
func _leader(by_percent: bool) -> int:
	var a: float = points(0) if endless() else stocks[0]
	var b: float = points(1) if endless() else stocks[1]
	if a == b and by_percent:
		# Less damage is better.
		a = -world.fighters[0].percent
		b = -world.fighters[1].percent
	return -1 if is_equal_approx(a, b) else (0 if a > b else 1)


func _finish(who: int, how: String) -> void:
	if who < 0:
		_sudden_death()
		return
	winner = who
	ended_by = how
	phase = "over"
	age = 0
	_tell("game", {"winner": who})


## Dead level: one stock each, and so much damage that the next good hit ends it. No clock.
func _sudden_death() -> void:
	sudden = true
	clock = -1
	rules.stocks = 1
	for i in stocks.size():
		stocks[i] = 1
	_line_up(c.match_sudden_percent)
	_tell("sudden", {})


## Is this the stock that decides it?
func on_last_stock(i: int) -> bool:
	return not endless() and stocks[i] == 1


## The clock the way it is shown, "7:59". Rounds up, so it only reads 0:00 when it is over.
func time_text() -> String:
	var seconds := ceili(float(clock) / FPS)
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _tell(type: String, more: Dictionary) -> void:
	var e := {"type": type, "x": 0.0, "y": 0.0}
	e.merge(more)
	world.events.append(e)


func snapshot() -> Array:
	return [phase, age, clock, played, sudden, stocks, winner, ended_by, tally, _percent, rules]
