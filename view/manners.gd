extends RefCounted
## What a body does by itself, on top of any clip: it leans into a jump, lets the legs trail behind and spreads out when it
## begins to fall. It goes down as deep as the landing was hard, its hips and chest are ahead of the fist, and the head
## follows the opponent.
##
## Decoration only, like everything in view: hits and hurtboxes are on the clip. Whatever leans or looks is gone again before
## an attack hits, and never there while somebody is struck.

## Clips he leans in. In a flip there is no telling what is behind him.
const FLIGHT := ["jump", "fall", "fast_fall"]
## In degrees: how far all of him leans in a fast jump, how far the thighs stay behind that and the shins behind them.
const LEAN := 13.0
const LEAN_BACK := 14.0
const TRAIL := 17.0
const BEND := 16.0
## Coming down, this much of the lean is left, and the feet reach this much ahead instead of trailing.
const UPRIGHT := 0.35
const REACH := 0.55
## How much straighter the legs get when he shoots up and when he comes down, and how far the arms rise then, in degrees.
const STRETCH := 0.40
const OPEN := 0.30
const ARMS := 24.0
const ARMS_DOWN := 10.0
## How quickly he gets into all that and out of it, each frame.
const GET_IN := 0.20
const GET_OUT := 0.45

## He keeps an eye on the opponent in these states.
const ATTENTIVE := ["wait", "walk", "turn", "run", "squat", "crouch", "squat_rise", "landing", "shield_on", "shield", "shield_off", "jump", "air_jump", "fall", "platform_drop", "ledge_hang", "skid"]
## Not while he shows off, or while he turns over in the air.
const BUSY := ["antic", "win", "air_jump", "teeter"]
## In degrees: how far the head goes up, down, and round to somebody behind him. NECK is how much of it the neck does.
const LOOK_UP := 34.0
const LOOK_DOWN := 15.0
const LOOK_BACK := 32.0
const NECK := 0.45
## Behind raised hands there is only room for this much of it.
const GUARDED := 0.5
const HEED := 0.85
const TURN_HEAD := 0.16

## A landing is played this strong, in depths of his crouch: when he hardly fell at all, and when he fell as fast as he can.
const LANDINGS := {"land": [0.15, 1.12], "land_special": [0.62, 1.05], "land_attack": [0.62, 1.05]}
## As shares of his fastest fall.
const SOFT := 0.50
const HARD := 1.0
const SQUASH := [0.97, 0.79]

## Whose body has to be told to go first. The others were made that way.
const BODY_FIRST := ["flak", "talon", "yuzu", "trotter"]
const BLOWS := ["jab", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair"]

var _flow
var _lean := 0.0
var _trail := 0.0
var _up := 0.0
var _down := 0.0
var _pitch := 0.0
var _yaw := 0.0
## How fast he fell, as a share of the fastest.
var _fell := SOFT


func _init(flow) -> void:
	_flow = flow


func forget() -> void:
	_lean = 0.0
	_trail = 0.0
	_up = 0.0
	_down = 0.0
	_pitch = 0.0
	_yaw = 0.0
	_fell = SOFT


## 0 when he was hardly off the floor, 1 when he came down as fast as he can.
func weight() -> float:
	return smoothstep(SOFT, HARD, _fell)


## How flat he is for a moment when he lands.
func squash() -> float:
	return lerpf(SQUASH[0], SQUASH[1], weight())


## A new clip begins. Is there anything about how it is to be played?
func set_style(fighter, clip: String) -> void:
	var force := 1.0
	var hits_at := 0.0
	if LANDINGS.has(clip):
		force = lerpf(LANDINGS[clip][0], LANDINGS[clip][1], weight())
		if clip == "land":
			force = _flow.force_for(clip, force)
	elif fighter.info().get("move", false) and fighter.move_id in BLOWS and fighter.character.id in BODY_FIRST:
		var first := INF
		for h in fighter.move.get("hitboxes", []):
			first = minf(first, h.active[0])
		hits_at = first if first < INF else 0.0
	_flow.set_style(force, hits_at)


## One frame further. there is where the opponent's head is, seen from his own in the space of the model, or null.
func tick(fighter, clip: String, there, to_camera: float) -> void:
	var a: Dictionary = fighter.a
	var ahead := 0.0
	var up := 0.0
	var down := 0.0
	var flies: bool = clip in FLIGHT and not fighter.grounded and fighter.move_id == "" and not fighter.info().get("stun", false)
	if flies:
		ahead = tanh(1.3 * fighter.vx * fighter.facing / a.air_speed)
		up = clampf(fighter.vy / a.full_hop_speed, 0.0, 1.0)
		down = clampf(-fighter.vy / a.fall_speed, 0.0, 1.0)
	if not fighter.grounded:
		_fell = maxf(-fighter.vy, 0.0) / a.fast_fall_speed
	var fast := GET_IN if flies else GET_OUT
	_lean = lerpf(_lean, ahead * lerpf(1.0, UPRIGHT, down), fast)
	_trail = lerpf(_trail, ahead * lerpf(1.0, -REACH, down), fast)
	_up = lerpf(_up, up, fast)
	_down = lerpf(_down, down, fast)

	var pitch := 0.0
	var yaw := 0.0
	var heeds: bool = there != null and fighter.state in ATTENTIVE and not clip in BUSY and fighter.move_id == ""
	if heeds:
		# Right in front of his nose there is no telling where to look.
		var sure := clampf((there.length() - 0.3) / 0.6, 0.0, 1.0)
		var high: float = rad_to_deg(atan2(there.y, Vector2(there.x, there.z).length()))
		pitch = clampf(high * HEED, -LOOK_DOWN, LOOK_UP) * sure
		yaw = LOOK_BACK * smoothstep(0.1, 0.7, -there.x / maxf(there.length(), 0.01)) * sure * -signf(to_camera)
		if clip.begins_with("shield"):
			pitch *= GUARDED
			yaw *= GUARDED
	fast = TURN_HEAD if heeds else GET_OUT * 0.7
	_pitch = lerpf(_pitch, pitch, fast)
	_yaw = lerpf(_yaw, yaw, fast)


## Puts all that on top of the pose that was just shown.
func show() -> void:
	if absf(_lean) + absf(_trail) + _up + _down + (absf(_pitch) + absf(_yaw)) * 0.05 < 0.01:
		return
	var body: Body = Body.new(_flow)
	var lean := deg_to_rad(-_lean * (LEAN if _lean > 0.0 else LEAN_BACK))
	body.turn("hips", Quaternion(Vector3.BACK, lean))
	# As he lies in the air, so do his own front and side.
	var side: Vector3 = body.lies("hips") * Vector3.BACK
	var front: Vector3 = body.lies("hips") * Vector3.RIGHT
	var straight := maxf(_up * STRETCH, _down * OPEN)
	for s in [".L", ".R"]:
		body.toward_rest("thigh" + s, straight)
		body.toward_rest("shin" + s, straight)
		body.turn("thigh" + s, Quaternion(side, deg_to_rad(-_trail * TRAIL)))
		if _trail > 0.0:
			# A knee bends one way only.
			body.turn("shin" + s, Quaternion(side, deg_to_rad(-_trail * BEND)))
		var arm: Vector3 = body.along("upper_arm" + s, "forearm" + s)
		var much := ARMS * _down * clampf((0.75 - arm.y) / 0.6, 0.0, 1.0) - ARMS_DOWN * _up * clampf((arm.y + 0.4) / 0.6, 0.0, 1.0)
		body.turn("upper_arm" + s, Quaternion(front, deg_to_rad(much if s == ".L" else -much)))
	# The head stays level by itself.
	var face := Quaternion(Vector3.UP, deg_to_rad(_yaw))
	face = Quaternion((face * Vector3.RIGHT).cross(Vector3.UP).normalized(), deg_to_rad(_pitch) - lean * 0.7) * face
	body.turn("neck", Quaternion.IDENTITY.slerp(face, NECK))
	body.turn("head", Quaternion.IDENTITY.slerp(face, 1.0 - NECK))
	body.done()


## The pose that was shown last, to be bent further. What flow.gd remembers stays as it is.
class Body:
	var _flow
	var _turns: Array[Quaternion]

	func _init(flow) -> void:
		_flow = flow
		_turns = flow.turns()

	## The bone and all that hangs on it turns, seen from the model.
	func turn(name: String, by: Quaternion) -> void:
		var k: int = _flow.find(name)
		var above: Quaternion = _flow.whole(_turns, _flow.above(k))
		_turns[k] = (above.inverse() * by * above * _turns[k]).normalized()

	func toward_rest(name: String, much: float) -> void:
		var k: int = _flow.find(name)
		_turns[k] = _turns[k].slerp(_flow.at_rest(k), much)

	## How far it is turned away from where it is at rest, seen from the model.
	func lies(name: String) -> Quaternion:
		var k: int = _flow.find(name)
		return _flow.whole(_turns, k) * _flow.whole_at_rest(k).inverse()

	## The way from one joint to the next.
	func along(name: String, next: String) -> Vector3:
		return (_flow.whole(_turns, _flow.find(name)) * _flow.joint(_flow.find(next))).normalized()

	func done() -> void:
		_flow.write(_turns)
