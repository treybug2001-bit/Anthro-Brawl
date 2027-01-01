extends RefCounted
## The solo modes as the player sees them: the run he is on, the one he has left, and his best scores.
## What a run is made of is in sim/arcade.gd, sim/survival.gd and sim/course.gd. The screens are in view/run_screens.gd,
## view/survival_screens.gd and view/target_screens.gd, and view/main.gd plays the fights.

const GameData := preload("res://sim/game_data.gd")
const Arcade := preload("res://sim/arcade.gd")
const Survival := preload("res://sim/survival.gd")
const Course := preload("res://sim/course.gd")
const Colors := preload("res://view/colors.gd")

## The one who sits here and plays. See Menus.KEYS and Menus.CPU.
const KEYS := -1
const CPU := -2

var main
var how: Dictionary
## Where runs and scores are kept. "" keeps nothing: so it is when a script runs the game, as tests do.
var path := "user://solo.json"
## The run he is on, or null. As long as there is one, every match belongs to it.
var run = null
## The state of the run that waits for him, or {}.
var kept := {}
## {fighter: {difficulty: {score, won, continues, frames, all}}}. won: how many fights. all: that was every one of them.
var best := {}
var difficulty := "normal"
## How the last fight went, see Arcade.finish(), and the end of a run: {score, bonus, all, record, before}.
var outcome := {}
var ending := {}
## The same for Survival: what it is made of, the run that waits, and for every fighter {beaten, rounds, frames}.
## Its outcome is that of Survival.finish(), and its ending {fighter, color, beaten, rounds, frames, dealt, combo, by, fell, record, before}.
var survival: Dictionary
var survival_kept := {}
var survival_best := {}
## And for Break the Targets: {fighter: {course: frames}}, and the course he was on last. The ending is {fighter, color,
## course, frames, falls, medal, record, before}. before is his best time until then, or 0.
var targets: Dictionary
var targets_best := {}
var course := ""


func _init(owner_) -> void:
	main = owner_
	how = GameData.load_json("res://data/arcade.json")
	survival = GameData.load_json("res://data/survival.json")
	targets = GameData.load_json("res://data/targets.json")
	course = courses()[0]


func is_on() -> bool:
	return run != null


## Is the run he is on one of Survival?
func is_survival() -> bool:
	return run is Survival


## Is he breaking targets?
func is_targets() -> bool:
	return run is Course


## Its number, 1 for the first, and how many there are.
func step_text() -> String:
	if is_survival():
		return "Round %d" % (run.state.round + 1)
	return "Fight %d of %d" % [run.state.fight + 1, run.many()]


func difficulty_of(id: String = difficulty) -> Dictionary:
	return how.difficulties[maxi(how.difficulties.find_custom(func(d): return d.id == id), 0)]


func turn_difficulty(by: int) -> void:
	var all: Array = how.difficulties.map(func(d): return d.id)
	difficulty = all[clampi(all.find(difficulty) + by, 0, all.size() - 1)]


# --- A run ---

func begin(fighter: String, color: int) -> void:
	# The one that was left is over with this, and gets what it was worth.
	drop_kept()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	run = Arcade.start(how, main.data.settings.roster, fighter, color, difficulty, rng)
	save()


func has_kept() -> bool:
	return not kept.is_empty()


func go_on() -> void:
	run = Arcade.recall(how, main.data.settings.roster, main.data.settings.stages, kept)
	if run:
		difficulty = run.state.difficulty


## Leaves it. It stays where it is until he comes back.
func leave() -> void:
	run = null
	outcome = {}


## The run that waits is given up. What it was worth still counts.
func drop_kept() -> void:
	if has_kept():
		var old = Arcade.recall(how, main.data.settings.roster, main.data.settings.stages, kept)
		if old:
			_note_best(old.state, false)
	kept = {}


## Those who fight, for view/main.gd: [{id, color, source, level, team, name}].
func picks() -> Array:
	if is_survival() or is_targets():
		return run.sides().map(func(s): return s.merged({"source": KEYS if s.level == 0 else CPU, "name": "P1" if s.level == 0 else "CPU %d" % s.level}))
	var out: Array = run.sides().map(func(s): return s.merged({"source": KEYS if s.level == 0 else CPU, "name": "P1" if s.level == 0 else "PARTNER" if s.team == 0 else "CPU %d" % s.level}))
	for i in range(1, out.size()):
		if out[i].id == out[0].id:
			out[i].color = Colors.next(out[i].id, out[0].color, 1, [out[0].color])
	return out


## The fight is over.
func finish(versus) -> void:
	outcome = run.finish(versus)
	if is_survival() and run.state.over:
		_end_survival()
	elif is_targets():
		_end_course()
	save()


## He walks out in the middle of a fight. That is one lost.
func walk_out() -> void:
	run.state.lost = true
	save()


func continue_() -> void:
	run.go_on()
	save()


## The run is over, because he has done them all or has had enough.
func end() -> void:
	var s: Dictionary = run.state
	var done: bool = run.is_done()
	ending = {"fighter": s.fighter, "color": s.color, "difficulty": s.difficulty, "won": s.fight, "many": run.many(), "continues": s.continues, "frames": s.frames, "all": done, "bonus": run.bonus() if done else 0}
	s.score += ending.bonus
	ending.score = s.score
	ending.before = best_of(s.fighter, s.difficulty).get("score", 0)
	ending.record = _note_best(s, done)
	kept = {}
	run = null
	save()


# --- Survival ---

## Everybody there is, for sim/survival.gd.
func _everybody() -> Dictionary:
	var sets := {}
	for id in main.data.settings.roster:
		sets[id] = Colors.count(id)
	return {"roster": main.data.settings.roster, "stages": main.data.settings.stages, "sets": sets}


func begin_survival(fighter: String, color: int) -> void:
	# As in the Arcade, the run that was left still counts.
	_drop_survival()
	run = Survival.start(survival, _everybody(), fighter, color)
	save()


func go_on_surviving() -> void:
	run = Survival.recall(survival, _everybody(), survival_kept)


func _drop_survival() -> void:
	if survival_kept:
		_note_survival(survival_kept)
	survival_kept = {}


func _end_survival() -> void:
	var s: Dictionary = run.state
	ending = {"fighter": s.fighter, "color": s.color, "beaten": s.beaten, "rounds": s.round, "frames": s.frames, "dealt": s.dealt, "combo": s.combo, "by": s.by, "fell": not outcome.left, "before": survival_best.get(s.fighter, {})}
	ending.record = _note_survival(s)
	survival_kept = {}
	run = null


## Is it a new best one?
func _note_survival(s: Dictionary) -> bool:
	if not Survival.is_better(s, survival_best.get(s.fighter, {})):
		return false
	survival_best[s.fighter] = {"beaten": int(s.beaten), "rounds": int(s.round), "frames": int(s.frames)}
	return true


## Who has held out best of all, or "".
func best_survivor() -> String:
	return survival_best.keys().reduce(func(a, b): return b if a == "" or Survival.is_better(survival_best[b], survival_best[a]) else a, "")


# --- Break the Targets ---

func courses() -> Array:
	return main.data.settings.courses


## quick: once more, and at once.
func begin_course(id: String, fighter: String, color: int, quick := false) -> void:
	course = id
	run = Course.start(targets, id, fighter, color, quick)


func best_time(fighter: String, id: String) -> int:
	return targets_best.get(fighter, {}).get(id, 0)


## Who has been fastest here, or "".
func fastest(id: String) -> String:
	return main.data.settings.roster.reduce(func(a, b): return b if best_time(b, id) > 0 and (a == "" or best_time(b, id) < best_time(a, id)) else a, "")


func _end_course() -> void:
	var s: Dictionary = run.state
	ending = {"fighter": s.fighter, "color": s.color, "course": s.course, "frames": outcome.frames, "falls": outcome.falls, "before": best_time(s.fighter, s.course), "medal": Course.medal_of(targets, s.course, s.fighter, outcome.frames)}
	ending.record = ending.before == 0 or ending.frames < ending.before
	if ending.record:
		if not targets_best.has(s.fighter):
			targets_best[s.fighter] = {}
		targets_best[s.fighter][s.course] = int(outcome.frames)
	run = null


# --- Best scores ---

func best_of(fighter: String, difficulty_: String) -> Dictionary:
	return best.get(fighter, {}).get(difficulty_, {})


## Is it a new best? A run without a single fight won is none.
func _note_best(s: Dictionary, done: bool) -> bool:
	if s.score <= best_of(s.fighter, s.difficulty).get("score", 0):
		return false
	if not best.has(s.fighter):
		best[s.fighter] = {}
	best[s.fighter][s.difficulty] = {"score": int(s.score), "won": int(s.fight), "continues": int(s.continues), "frames": int(s.frames), "all": done}
	return true


# --- Keeping it ---

func save() -> void:
	if is_survival():
		survival_kept = run.state.duplicate(true)
	elif run and not is_targets():
		kept = run.state.duplicate(true)
	if path != "":
		GameData.save_json(path, {"run": kept, "best": best, "difficulty": difficulty, "survival": {"run": survival_kept, "best": survival_best}, "targets": {"best": targets_best, "course": course}})


func recall() -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	var from = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not from is Dictionary:
		return
	if from.get("difficulty") is String and how.difficulties.any(func(d): return d.id == from.difficulty):
		difficulty = from.difficulty
	var old = Arcade.recall(how, main.data.settings.roster, main.data.settings.stages, from.get("run"))
	if old:
		kept = old.state
		kept.color = Colors.clean(kept.fighter, kept.color)
	if from.get("survival") is Dictionary:
		_recall_survival(from.survival)
	if from.get("targets") is Dictionary:
		if from.targets.get("course") in courses():
			course = from.targets.course
		for id in main.data.settings.roster:
			var times: Variant = from.targets.best.get(id) if from.targets.get("best") is Dictionary else null
			for c in courses() if times is Dictionary else []:
				if times.get(c) is float and is_finite(times[c]) and times[c] >= 1.0:
					if not targets_best.has(id):
						targets_best[id] = {}
					targets_best[id][c] = int(times[c])
	if from.get("best") is Dictionary:
		for id in main.data.settings.roster:
			for d in how.difficulties:
				var b: Variant = from.best.get(id, {}).get(d.id) if from.best.get(id) is Dictionary else null
				if b is Dictionary and ["score", "won", "continues", "frames"].all(func(key): return b.get(key) is float and is_finite(b[key]) and b[key] >= 0.0) and b.get("all") is bool:
					if not best.has(id):
						best[id] = {}
					best[id][d.id] = {"score": int(b.score), "won": int(b.won), "continues": int(b.continues), "frames": int(b.frames), "all": b.all}


func _recall_survival(from: Dictionary) -> void:
	var old = Survival.recall(survival, _everybody(), from.get("run"))
	if old:
		survival_kept = old.state
		survival_kept.color = Colors.clean(survival_kept.fighter, survival_kept.color)
	if from.get("best") is Dictionary:
		for id in main.data.settings.roster:
			var b: Variant = from.best.get(id)
			if b is Dictionary and ["beaten", "rounds", "frames"].all(func(key): return b.get(key) is float and is_finite(b[key]) and b[key] >= 0.0):
				survival_best[id] = {"beaten": int(b.beaten), "rounds": int(b.rounds), "frames": int(b.frames)}
