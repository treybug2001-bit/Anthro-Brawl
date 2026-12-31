extends RefCounted
## Gives a fighter's face its expression: jaw, lids, brows, lips, ears and eyes. It reads the fighter and never
## writes to him. The moods are in data/faces.json, the bones come from face_bones() in art/blender/parts.py.

const GameData := preload("res://sim/game_data.gd")
## The model is made with the mouth this far open and the eyes shut. JAW_OPEN in parts.py.
const JAW_OPEN := 22.0
## A word opens his mouth this much of the way to a roar.
const TALK := 0.8
const NUMBERS := ["brow", "slant", "open", "low", "jaw", "smile", "wide", "snarl", "pupil", "iris", "ears", "slip", "shake"]
const HURT := ["wince", "pain"]
const BLINK := [0.55, 0.05, 0.0, 0.30, 0.75]

static var _book := {}

var mood := "calm"
var now := {}
## Where he looks: toward his left, and up. Both from -1 to 1.
var look := Vector2.ZERO

var _moods := {}
var _own := {}
var _size := 1.0
var _rules := {}
var _states := {}
var _skeleton: Skeleton3D
var _eye: ShaderMaterial
var _bones := {}
var _rest := {}
## From the resting model into the bone that each of them hangs on.
var _on := {}
var _head: Transform3D
var _age := 0
var _blink_at := 90
## How much longer he enjoys a blow that landed.
var _glad_left := 0
var _hurt_left := 0
var _hurt_mood := "wince"
var _look := Vector2.ZERO
var _wander := 0.0


static func book() -> Dictionary:
	if _book.is_empty():
		_book = GameData.load_json("res://data/faces.json")
	return _book


## What view/skin.gd needs to know about his eyes.
static func eyes_of(id: String) -> Dictionary:
	return book().fighters.get(id, {})


## How big he is against how he was built. Lengths that go with a body go with this.
static func size_of(id: String) -> float:
	return float(eyes_of(id).get("size", 1.0))


func _init(skeleton: Skeleton3D, id: String, eye: ShaderMaterial, offset := 0) -> void:
	_skeleton = skeleton
	_eye = eye
	_own = book().fighters.get(id, {})
	_size = size_of(id)
	_rules = book().rules
	_states = book().states
	for name in book().moods:
		var m: Dictionary = book().moods.calm.duplicate()
		m.merge(_own.get("moods", {}).get("calm", {}), true)
		m.merge(book().moods[name], true)
		m.merge(_own.get("moods", {}).get(name, {}), true)
		_moods[name] = m
	_blink_at = 60 + offset * 37
	var head := skeleton.find_bone("head")
	_head = skeleton.get_bone_global_rest(head)
	_know(head)
	put_on("calm")


## Remembers the bones on the head, and those in the sockets of tall eyes.
func _know(parent: int) -> void:
	for bone in _skeleton.get_bone_children(parent):
		var bone_name := _skeleton.get_bone_name(bone)
		_bones[bone_name] = bone
		_rest[bone_name] = _skeleton.get_bone_global_rest(bone)
		_on[bone_name] = _skeleton.get_bone_global_rest(parent).affine_inverse()
		if bone_name.begins_with("socket."):
			_know(bone)


## Is there such a mood?
func knows(what: String) -> bool:
	return _moods.has(what)


## How far his voice opens his mouth right now, 0 to 1, or -1 if he says nothing.
var talk := -1.0


## Takes on a mood at once, without easing into it.
func put_on(what: String) -> void:
	mood = what
	for n in NUMBERS:
		now[n] = float(_moods[what][n])
	_apply()


## Makes the same face as another of the same fighter.
func copy(other) -> void:
	mood = other.mood
	now = other.now.duplicate()
	_age = other._age
	_blink_at = other._blink_at
	_look = other._look
	talk = other.talk
	_apply(bool(_moods[mood].blink))


## One frame toward a mood. A pace of 1 gets there at once.
func ease_to(what: String, loud := 1.0, pace := -1.0) -> void:
	mood = what
	_age += 1
	var goal: Dictionary = _moods[what]
	for n in NUMBERS:
		var to: float = goal[n]
		if n in ["jaw", "snarl"]:
			to *= loud
		now[n] = lerpf(now[n], to, goal.pace if pace < 0.0 else pace)
	_look = _look.lerp(look, 0.25)
	_apply(bool(goal.blink))


## One frame of holding still: only the eyes tremble. Moving any bone would set the ears and the scarf swinging,
## and those are to stand still while a hit freezes him. If a clip has just moved the bones, the face goes back on.
func hold(posed := false) -> void:
	_age += 1
	_blink_at += 1
	if posed:
		_apply()
	else:
		_turn_eyes()


## He has just sent somebody flying, maybe for good.
func enjoy(for_good := false) -> void:
	_glad_left = int(_rules.glad_ko_frames if for_good else _rules.glad_frames)


## The face for this moment of a clip that is only for show, or an empty list: [mood, how loud].
func showing(clip: String, frame: float) -> Array:
	return _at(_own.get("clips", {}).get(clip, []), frame)


## The last entry that has begun: [[from this frame, mood, how loud], ...]
func _at(faces: Array, frame: float) -> Array:
	for i in range(faces.size() - 1, -1, -1):
		if frame >= float(faces[i][0]):
			return [faces[i][1], faces[i][2] if faces[i].size() > 2 else 1.0]
	return []


## What a fighter feels right now, and how loudly.
func feel(f) -> Array:
	var state: String = f.state
	_glad_left = maxi(_glad_left - 1, 0)
	if f.hitlag > 0 and not f.pending_launch.is_empty():
		var hard: bool = f.pending_launch.get("knockback", 0.0) >= f.c.tumble_knockback
		_hurt_mood = "wince"
		_hurt_left = int(_rules.sag_frames)
		_glad_left = 0
		return ["wince", 1.25 if hard else 0.8]
	if state in ["hurt_ground", "hurt_air"] and f.hitstun <= 0 and _hurt_left <= 0:
		state = "fall"
	if f.move_id != "" and state in ["attack", "air_attack", "throw", "air_throw", "carry_throw", "pummel", "getup_attack", "ledge_attack", "ledge_strike"]:
		return _while_attacking(f)
	if _hurt_left > 0:
		_hurt_left -= 1
		if state in ["wait", "fall", "landing"]:
			return [_hurt_mood, 0.7]
	if state == "wait":
		var shown := showing(f.pose.clip, f.pose.time)
		if not shown.is_empty():
			return shown
	var what: String = _states.get(state, "focus")
	if what == "focus" and _glad_left > 0:
		return ["grin", 1.0]
	if what == "focus" and f.percent >= _rules.weary_percent:
		# Out of breath: the jaw goes up and down with it.
		return ["weary", 0.75 + 0.5 * sin(_age * 0.13)]
	return [what, 1.0]


func _while_attacking(f) -> Array:
	# His own face for this move, if he has one, or the one everybody makes.
	var mine := _at(_own.get("moves", {}).get(f.move_id, book().moves.get(f.move_id, [])), f.state_frame)
	if not mine.is_empty() and f.charge == 0:
		return ["grin", 1.0] if mine[0] == "focus" and _glad_left > 0 else mine
	if f.charge > 0 and f.state_frame <= int(f.move.get("charge_frame", 999)):
		return ["strain", 1.0]
	var first := 9999
	var last := 0
	var most := 0.0
	for h in f.move.get("hitboxes", []):
		first = mini(first, int(h.active[0]))
		last = maxi(last, int(h.active[1]))
		most = maxf(most, float(h.get("damage", 0.0)))
	if f.move.has("throw"):
		# It is hard work until they are gone, and then it is fun.
		var gone: int = f.move.throw.frame
		return ["strain", 1.0] if f.state_frame < gone - 3 else ["strike", 1.0] if f.state_frame < gone + 9 else ["grin", 1.0]
	if last == 0:
		# Shots, counters and the like: he is concentrating.
		return ["windup", 0.5]
	if f.state_frame < first - 1:
		return ["windup", 1.0]
	if f.state_frame <= last + 5:
		if most >= _rules.roar_damage:
			return ["roar", 1.0]
		return ["strike", 0.55 if most < _rules.small_damage else 1.0]
	return ["grin" if _glad_left > 0 else _states.wait, 1.0]


## Looks at a place, given as seen from the resting head: forward, up, and toward the right.
func look_toward(way: Vector3) -> void:
	var d := way.normalized()
	look = Vector2(clampf(-d.z * 0.55, -0.24, 0.24), clampf(d.y * 0.6, -0.16, 0.30))
	if d.x < -0.2:
		# Behind him. He would have to turn his head.
		look *= 0.3


func _apply(may_blink := false) -> void:
	var open: float = now.open
	var low: float = now.low
	if may_blink:
		var t := _age - _blink_at
		if t >= 0 and t < BLINK.size():
			open *= BLINK[t]
			low *= lerpf(0.4, 1.0, BLINK[t])
		elif t >= BLINK.size():
			_blink_at = _age + 70 + (_age * 7919) % 130
	else:
		_blink_at = maxi(_blink_at, _age + 25)
	var tremble: float = now.shake * sin(_age * 2.6)
	var jaw: float = now.jaw
	if talk >= 0.0:
		# The words move his mouth, and the mood is what is left of it in between.
		jaw = maxf(jaw * 0.3, talk * float(_moods.roar.jaw) * TALK)
	_move("jaw", Vector3.ZERO, Basis(Vector3.BACK, deg_to_rad(JAW_OPEN - maxf(jaw + tremble * 1.6, 0.0))))
	var ears: float = now.ears * _own.get("ear_step", 1.0)
	for side in ["L", "R"]:
		# His left is toward -Z.
		var k := 1.0 if side == "L" else -1.0
		var slant := deg_to_rad(now.slant) * k
		_stretch("socket." + side)
		_lid("lid_up." + side, open, slant)
		_lid("lid_low." + side, -low, slant * 0.35)
		var step: float = _own.get("brow_step", 0.02) * _size
		_move("brow." + side, Vector3(0.0, (now.brow + tremble * 0.12) * step, minf(now.brow, 0.0) * -0.25 * step * k), Basis(Vector3.RIGHT, slant * 1.15))
		_move("lip." + side, Vector3(-0.020 * now.wide, 0.020 * now.smile + 0.004 * tremble, -0.008 * now.wide * k) * _size, Basis.IDENTITY)
		_move("snarl." + side, Vector3(-0.006 * now.snarl, 0.019 * now.snarl, 0.0) * _size, Basis.IDENTITY)
		_move("ear." + side, Vector3.ZERO, Basis(Vector3.BACK, deg_to_rad(ears)) * Basis(Vector3.RIGHT, deg_to_rad(-ears * 0.45) * k))
	_slip()
	_turn_eyes()


func _turn_eyes() -> void:
	var tremble: float = now.shake * sin(_age * 2.6)
	var eyes := _look
	if mood == "dizzy":
		eyes = Vector2(cos(_age * 0.16), sin(_age * 0.16)) * 0.26
	eyes += Vector2(tremble, sin(_age * 3.7) * now.shake) * 0.02
	var size: float = _own.get("iris_size", 0.62)
	_eye.set_shader_parameter("look", eyes)
	_eye.set_shader_parameter("iris_size", size * now.iris)
	_eye.set_shader_parameter("pupil_size", size * float(_own.get("pupil_share", 0.55)) * now.iris * now.pupil)


## Glasses, a cap or a crest: whatever a hit knocks loose. The file says how far each goes.
func _slip() -> void:
	for bone_name in _own.get("slips", {}):
		var s: Dictionary = _own.slips[bone_name]
		var much: float = now[s.get("by", "slip")]
		var by := Vector3(s.move[0], s.move[1], s.move[2]) * much * _size
		_move(bone_name, by, Basis(Vector3.BACK, deg_to_rad(float(s.get("pitch", 0.0)) * much)) * Basis(Vector3.RIGHT, deg_to_rad(float(s.get("roll", 0.0)) * much)))


## Tall eyes are round ones in a socket that is drawn out upward, lids and all.
func _stretch(bone_name: String) -> void:
	if not _bones.has(bone_name):
		return
	var rest: Transform3D = _on[bone_name] * _rest[bone_name]
	var axes: Basis = _rest[bone_name].basis
	var size := Vector3.ONE
	size[0 if absf(axes.x.y) > absf(axes.z.y) else 2] = _own.get("eye_tall", 1.0)
	_skeleton.set_bone_pose(_bones[bone_name], Transform3D(rest.basis * Basis.from_scale(size), rest.origin))


## An eyelid slides over the ball by turning about its middle.
func _lid(bone_name: String, up: float, slant: float) -> void:
	if not _bones.has(bone_name):
		return
	var gaze: Vector3 = _rest[bone_name].basis.y.normalized()
	var axis := gaze.cross(Vector3.UP).normalized()
	_move(bone_name, Vector3.ZERO, Basis(gaze, slant) * Basis(axis, deg_to_rad(up)))


## Moves a bone of the face as seen in the resting model: forward is +X, up +Y, his right +Z.
func _move(bone_name: String, by: Vector3, turn: Basis) -> void:
	if not _bones.has(bone_name):
		return
	var rest: Transform3D = _rest[bone_name]
	var to := Transform3D(turn * rest.basis, rest.origin + by)
	_skeleton.set_bone_pose(_bones[bone_name], _on[bone_name] * to)


## Turns a direction in the world into one seen from the resting head. head is where the head bone is now.
func from_world(head: Transform3D, way: Vector3) -> Vector3:
	return (head.basis * _head.basis.inverse()).inverse() * way
