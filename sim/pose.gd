extends RefCounted
## Which animation clip a fighter is in and how far through it is, in frames.
## The simulation owns this because hurtboxes and hitboxes hang on the animated
## body. The body points come from data/poses, written by Blender along with the
## model, so what you see is what can be hit. The view only plays along.

var fighter
var clip := ""
var time := 0.0
## Frames advanced by the last update.
var rate := 0.0
var blend := 0
## Goes up each time a clip starts, so the view can tell a restart apart.
var starts := 0
## The world frame it last moved on. It stands still during hitlag.
var updated := -1
## Does he pass the time with a gesture while nothing happens? In a match everybody does. Whoever is there to be practiced on stands still.
var restless := false
## Frames he has been standing around.
var rested := 0
## Has he done what he does when he has won?
var cheered := false

var _state_seen := -1


func _init(f) -> void:
	fighter = f


func length(name: String) -> float:
	return fighter.character.poses.clips[name].frames


func update() -> void:
	updated = fighter.world.frame
	var state: String = fighter.state
	var rule: Dictionary = fighter.world.data.animations[state]
	var changed: bool = fighter.state_count != _state_seen
	_state_seen = fighter.state_count
	var want: String = rule.clip
	var play: String = rule.play
	var fade: int = rule.blend

	if want == "move":
		want = fighter.move.get("clip", fighter.move_id)
		if not fighter.grounded:
			want = fighter.move.get("air_clip", want)
	elif want == "thrown":
		# The victim's half of the throw, frame for frame with the thrower's.
		want = fighter.world.fighters[fighter.held_by].move.throw.victim_clip
	var aim: float = fighter.special.aim()
	if not is_nan(aim):
		# The body follows the chain, or its own flight. This clip holds one pose for every way it can point.
		want = fighter.special.aim_clip()
		fade = 3 if fighter.special.rushing > 0 else 5
	if rule.has("up"):
		want = _struck(rule)
	if changed:
		rested = 0
	if fighter.fast_falling and state in ["fall", "platform_drop"]:
		want = "fast_fall"
		fade = 4
	elif state == "wait" and fighter.is_teetering():
		want = "teeter"
	elif clip in rule.get("finish", []) and time < length(clip):
		# A landing or a flip finishes while the character is already free to act.
		_advance(1.0, false)
		return
	elif rule.has("gesture") and restless:
		want = _gesture(rule)
		if want != rule.clip:
			play = "once"
	if rule.has("then") and not changed and (clip == rule.then or time >= length(clip)):
		want = rule.then
		play = "loop"

	var looped := play == "loop" or play == "pace"
	if clip != want or (changed and not looped):
		clip = want
		time = 0.0
		blend = fade
		starts += 1
	if not is_nan(aim):
		_advance((aim + 180.0) / 360.0 * length(clip) - time, false)
	elif play == "frame":
		_advance(minf(fighter.state_frame, length(clip)) - time, false)
	elif changed and fighter.state_frame == 0:
		rate = 0.0
	else:
		_advance(_speed(play, rule), looped)


## Which way a hit bends him depends on where it sends him.
func _struck(rule: Dictionary) -> String:
	var way := fposmod(fighter.struck_angle, 360.0)
	if way > 180.0 + rule.down_from and way < 360.0 - rule.down_from:
		return rule.down
	return rule.up if way > rule.up_from and way < 180.0 - rule.up_from else rule.clip


## What he does with himself while he stands there: usually nothing. A gesture of his own when nothing has happened for a while
## and while the match counts down, one after the other. And once, when he has won, he lets everybody know.
func _gesture(rule: Dictionary) -> String:
	var versus = fighter.world.versus
	var over: bool = versus != null and versus.phase == "over"
	if clip in [rule.gesture, rule.win] and time < length(clip) and over == (clip == rule.win):
		return clip
	if not over:
		var counting: bool = versus != null and versus.phase == "count"
		cheered = false
		rested = 0 if counting else rested + 1
		var now: bool = versus.age == rule.count_from + rule.count_step * fighter.index if counting else rested >= rule.after
		if now:
			rested = 0
			return rule.gesture
	elif versus.winner == fighter.index and versus.age >= rule.win_from and not cheered:
		cheered = true
		return rule.win
	return rule.clip


func _speed(play: String, rule: Dictionary) -> float:
	match play:
		"fit":
			return length(clip) / maxf(fighter.duration(), 1.0)
		"stun":
			return length(clip) / maxf(fighter.hitstun_total, 1.0)
		"pace":
			return clampf(absf(fighter.vx) / maxf(fighter.value(rule.speed), 0.01), 0.35, 1.6)
	return 1.0


func _advance(by: float, looped: bool) -> void:
	rate = by
	time += by
	if looped:
		time = fposmod(time, length(clip))
	else:
		time = minf(time, length(clip))


## A body point relative to the feet, in game units, for a character facing right.
func point(name: String) -> Vector2:
	var poses: Dictionary = fighter.character.poses
	var c: Dictionary = poses.clips[clip]
	var at: float = time / c.step
	var i: int = mini(int(at), c.keys.size() - 1)
	var j: int = mini(i + 1, c.keys.size() - 1)
	var k: int = poses.index[name]
	var p: Array = c.keys[i]
	var q: Array = c.keys[j]
	return Vector2(lerpf(p[k], q[k], at - i), lerpf(p[k + 1], q[k + 1], at - i))


## Points on a held weapon, which may dip below the floor.
const CARRIED := ["blade", "tip", "muzzle", "bat", "bat_mid", "chair", "chair_mid", "hammer", "haft"]


## How high the lowest body point is above the feet mark. Below zero when it hangs under it.
func lowest() -> float:
	var low := INF
	for p in fighter.character.poses.points:
		if not p in CARRIED:
			low = minf(low, point(p).y)
	return low


func snapshot() -> Array:
	return [clip, time, _state_seen, rested, cheered]
