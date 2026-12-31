extends RefCounted
## The solo modes as the player sees them: the run he is on, the one he has left, and his best scores.
## What a run is made of is in sim/arcade.gd. The screens are in view/menus.gd, and view/main.gd plays the fights.

const GameData := preload("res://sim/game_data.gd")
const Arcade := preload("res://sim/arcade.gd")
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


func _init(owner_) -> void:
	main = owner_
	how = GameData.load_json("res://data/arcade.json")


func is_on() -> bool:
	return run != null


## Its number, 1 for the first, and how many there are.
func step_text() -> String:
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
	var out: Array = run.sides().map(func(s): return s.merged({"source": KEYS if s.level == 0 else CPU, "name": "P1" if s.level == 0 else "PARTNER" if s.team == 0 else "CPU %d" % s.level}))
	for i in range(1, out.size()):
		if out[i].id == out[0].id:
			out[i].color = Colors.next(out[i].id, out[0].color, 1, [out[0].color])
	return out


## The fight is over.
func finish(versus) -> void:
	outcome = run.finish(versus)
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
	if run:
		kept = run.state.duplicate(true)
	if path != "":
		GameData.save_json(path, {"run": kept, "best": best, "difficulty": difficulty})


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
	if from.get("best") is Dictionary:
		for id in main.data.settings.roster:
			for d in how.difficulties:
				var b: Variant = from.best.get(id, {}).get(d.id) if from.best.get(id) is Dictionary else null
				if b is Dictionary and ["score", "won", "continues", "frames"].all(func(key): return b.get(key) is float and is_finite(b[key]) and b[key] >= 0.0) and b.get("all") is bool:
					if not best.has(id):
						best[id] = {}
					best[id][d.id] = {"score": int(b.score), "won": int(b.won), "continues": int(b.continues), "frames": int(b.frames), "all": b.all}
