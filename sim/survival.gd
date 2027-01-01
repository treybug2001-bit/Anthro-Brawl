extends RefCounted
## One run of Survival: one stock against an endless line of opponents, in rounds. What he takes stays with him, and only
## a little of it goes away after each round.
##
## Like sim/arcade.gd it plays nothing itself. view/solo.gd asks for the next round, plays it, and tells how it went. All
## that has to be remembered is in "state", which is plain enough to be saved as it is.
##
## data/survival.json:
##   launch       how far he himself flies, times this
##   heal         how much damage goes away after a round. A round can have a heal of its own
##   boss         who comes in a round with "health", which is all he can take, and boss_stage where
##   rounds       places: how many fight him at the same time. each: how many come to each place, one after the other.
##                levels: how well the first and the last of them play. launch: how far they fly, times this.
##                percent: the damage they already have when they come. heal: see above
##   again_from   after the last round it goes on with this one, counted from 1, and so on for ever
##   harder       what is added to a round each time it comes again. least_launch is where that ends

const MOST_LEVEL := 9
const MOST := 1 << 30

var how: Dictionary
## Everybody there is, where they can fight, and how many sets of clothes each of them has: {roster, stages, sets}.
var all: Dictionary
## {fighter, color, round, beaten, percent, frames, dealt, combo, over, by, next}
## round is the number of the one that comes next, from 0. beaten: how many he has outlasted. percent: the damage he takes
## along. over: he has fallen, and by is who did it, or "". next is who waits in the next round: {stage, places},
## with [{id, color, level}] for every place.
var state: Dictionary
var _rng := RandomNumberGenerator.new()


func _init(numbers: Dictionary, everybody: Dictionary, kept := {}) -> void:
	how = numbers
	all = everybody
	state = kept
	_rng.randomize()


static func start(numbers: Dictionary, everybody: Dictionary, fighter: String, color: int, rng_seed := -1):
	var run = new(numbers, everybody)
	if rng_seed >= 0:
		run._rng.seed = rng_seed
	run.state = {"fighter": fighter, "color": color, "round": 0, "beaten": 0, "percent": 0.0, "frames": 0, "dealt": 0.0, "combo": 0, "over": false, "by": ""}
	run.state.next = run.next_from("")
	return run


## A run that was saved, or null if this is not one.
static func recall(numbers: Dictionary, everybody: Dictionary, kept: Variant):
	if not kept is Dictionary:
		return null
	var s: Dictionary = kept.duplicate(true)
	for key in ["color", "round", "beaten", "percent", "frames", "dealt", "combo"]:
		if not (s.get(key) is float or s.get(key) is int) or not is_finite(s[key]) or s[key] < 0 or s[key] > MOST:
			return null
		s[key] = float(s[key]) if key in ["percent", "dealt"] else int(s[key])
	if not s.get("fighter") in everybody.roster or not s.get("over") is bool or s.over or not s.get("by") is String or not s.get("next") is Dictionary:
		return null
	var run = new(numbers, everybody, s)
	if not run._is_fair(s.next):
		# The rounds are not what they were. Others wait for him now.
		s.next = run.next_from("")
	return run


## Could this be the next round, as the numbers are today?
func _is_fair(next: Dictionary) -> bool:
	var r := round_of()
	if not next.get("stage") in all.stages or not next.get("places") is Array or next.places.size() != r.places:
		return false
	for line in next.places:
		if not line is Array or line.size() != r.each:
			return false
		for who in line:
			if not who is Dictionary or not (who.get("id") == how.boss if r.has("health") else who.get("id") in all.roster):
				return false
			for key in ["color", "level"]:
				if not (who.get(key) is float or who.get(key) is int) or who[key] < 0 or who[key] > 99:
					return false
				who[key] = int(who[key])
	return true


# --- The rounds ---

## What this round is like: {title, about, places, each, levels, launch, heal}, and health if the boss comes.
func round_of(n: int = state.round) -> Dictionary:
	var rounds: Array = how.rounds
	var times := 0
	var at := n
	if n >= rounds.size():
		var from := int(how.again_from) - 1
		var many := rounds.size() - from
		at = from + (n - rounds.size()) % many
		times = 1 + (n - rounds.size()) / many
	var r: Dictionary = rounds[at].duplicate(true)
	var more: Dictionary = how.harder
	r.places = int(r.places)
	r.each = int(r.each)
	r.heal = float(r.get("heal", how.heal))
	r.levels = r.levels.map(func(l): return mini(int(l + more.levels * times), MOST_LEVEL))
	if r.has("health"):
		r.health = float(r.health + more.health * times)
	elif times > 0:
		r.launch = maxf(r.launch + more.launch * times, more.least_launch)
		r.each += int(more.each) * times
	return r


## Who comes next, and where. Nobody twice in a row, the same one never in the same clothes, and not where they have just been.
func next_from(before: String) -> Dictionary:
	var r := round_of()
	var boss := r.has("health")
	var stages: Array = all.stages.filter(func(s): return s != before)
	var out := {"stage": how.boss_stage if boss else stages[_rng.randi_range(0, stages.size() - 1)], "places": []}
	var bag := []
	var last := ""
	var worn := {state.fighter: [state.color]}
	for p in r.places:
		out.places.append([])
	for n in r.each:
		for p in r.places:
			var who := {"id": how.boss, "color": 0, "level": r.levels[0]}
			if not boss:
				if bag.is_empty():
					bag = _shuffled(all.roster)
					if bag[-1] == last:
						bag.reverse()
				last = bag.pop_back()
				who = {"id": last, "color": _fresh_clothes(last, worn), "level": roundi(lerpf(r.levels[0], r.levels[1], n / maxf(r.each - 1, 1.0)))}
			out.places[p].append(who)
	return out


func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var k := _rng.randi_range(0, i)
		var o = out[i]
		out[i] = out[k]
		out[k] = o
	return out


func _fresh_clothes(id: String, worn: Dictionary) -> int:
	if not worn.has(id):
		worn[id] = []
	var left := range(all.sets.get(id, 1)).filter(func(c): return not c in worn[id])
	if left.is_empty():
		# He has nothing else to wear. Only that of the player himself is still taken.
		worn[id] = [state.color] if id == state.fighter else []
		left = range(all.sets.get(id, 1)).filter(func(c): return not c in worn[id])
	var color: int = left[_rng.randi_range(0, left.size() - 1)] if left else 0
	worn[id].append(color)
	return color


## What there is to know about the round that comes: what round_of() says, stage, foes, and how many they are.
func fight() -> Dictionary:
	var out := round_of()
	out.kind = "boss" if out.has("health") else "round"
	out.stage = state.next.stage
	out.foes = state.next.places.map(func(line): return line[0].id)
	out.many = out.places * out.each
	return out


## Who stands there when it begins: [{id, color, level, team}], himself first. level is 0 for the one who is no computer.
func sides() -> Array:
	return [{"id": state.fighter, "color": state.color, "level": 0, "team": 0}] + state.next.places.map(func(line): return line[0].merged({"team": 1}))


## The rules of the round, for sim/versus.gd.
func rules() -> Dictionary:
	var r := round_of()
	var theirs := {"percent": float(r.get("percent", 0.0)), "launch": float(r.launch)}
	if r.has("health"):
		theirs.health = r.health
	return {"stocks": 1, "minutes": 0, "tie": "percent", "start_percent": 0, "launch_rate": 1.0, "set_length": 1, "teams": r.places > 1, "team_damage": false, "against_tie": 0,
		"each": [{"stocks": 1, "percent": float(state.percent), "launch": float(how.launch)}] + state.next.places.map(func(line): return theirs.merged({"line": line.duplicate(true)}))}


## The round is over, or he has had enough in the middle of it. Returns {won, beaten, before, after, left}: how many he
## has outlasted in it, his damage before and after the healing, and whether he has run away from it.
func finish(versus) -> Dictionary:
	var out := {"won": versus.phase == "over" and versus.has_won(0), "beaten": versus.outlasted(0), "before": versus.world.fighters[0].percent, "after": 0.0, "left": versus.phase != "over"}
	var t: Dictionary = versus.tally[0]
	state.beaten += out.beaten
	state.frames += int(versus.played)
	state.dealt += t.dealt
	state.combo = maxi(state.combo, t.best_combo)
	if not out.won:
		state.over = true
		state.by = versus.world.fighters[versus.felled_by[0]].character.id if versus.felled_by[0] >= 0 else ""
		return out
	out.after = maxf(out.before - round_of().heal, 0.0)
	state.percent = out.after
	var before: String = state.next.stage
	state.round += 1
	state.next = next_from(before)
	return out


## Is this run better than that one? More opponents, or as many in less time.
static func is_better(a: Dictionary, b: Dictionary) -> bool:
	if a.beaten == 0:
		return false
	return b.is_empty() or a.beaten > b.beaten or a.beaten == b.beaten and a.frames < b.frames
