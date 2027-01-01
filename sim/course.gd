extends RefCounted
## One try at a course of Break the Targets: ten targets, one fighter, and the clock runs until the last one breaks.
## Whoever falls comes back at the start, and the clock runs on. view/main.gd plays it like any match, by rules() and with
## sides(). What can be broken is in sim/targets.gd, the medals are in data/targets.json.

const FPS := 60
const MEDALS := ["bronze", "silver", "gold"]

var how: Dictionary
## {course, fighter, color, quick}. quick: he has just been here, and wants to start at once.
var state := {}


static func start(how_: Dictionary, course: String, fighter: String, color: int, quick := false):
	var out = new()
	out.how = how_
	out.state = {"course": course, "fighter": fighter, "color": color, "quick": quick}
	return out


func fight() -> Dictionary:
	return {"stage": state.course, "kind": "targets", "foes": []}


func sides() -> Array:
	return [{"id": state.fighter, "color": state.color, "level": 0, "team": 0}]


func rules() -> Dictionary:
	return {"stocks": 0, "minutes": 0, "start_percent": 0.0, "launch_rate": 1.0, "tie": "percent", "targets": true, "count": 1 if state.quick else 3}


## The try is over: {done, frames, left, falls}
func finish(versus) -> Dictionary:
	return {"done": versus.ended_by == "targets", "frames": versus.played, "left": versus.world.targets.left(), "falls": versus.tally[0].falls}


# --- Medals ---

## The slowest time that still wins this one, in frames.
static func time_for(how_: Dictionary, course: String, fighter: String, medal: String) -> int:
	return ceili(how_.found[course][fighter] * how_.medals[medal] / (FPS / 2)) * (FPS / 2)


## What a time is worth: "gold", "silver", "bronze" or "".
static func medal_of(how_: Dictionary, course: String, fighter: String, frames: int) -> String:
	for n in range(MEDALS.size() - 1, -1, -1):
		if frames <= time_for(how_, course, fighter, MEDALS[n]):
			return MEDALS[n]
	return ""


## "0:15.43"
static func time_text(frames: int) -> String:
	return "%d:%02d.%02d" % [frames / (FPS * 60), frames / FPS % 60, frames % FPS * 100 / FPS]
