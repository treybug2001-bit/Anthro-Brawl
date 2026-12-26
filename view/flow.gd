extends RefCounted
## Carries a body from one animation into the next without a jump. A new clip plays at full strength from its first
## frame. The difference between it and the pose the body was really in is added on top and melts away. It begins
## with the speed the body had, so a limb swings on for a moment before it follows. Nothing snaps, nothing stops
## dead, and no clip is ever played half way.
##
## Feet on the floor go straight from where they stood to where they are to stand, whatever the hips do meanwhile.

const LEGS := [["thigh.L", "shin.L", "foot.L"], ["thigh.R", "shin.R", "foot.R"]]

## Left and right across the model.
const ACROSS := Vector3(1, 1, -1)
## How far a limb may swing on, in radians, and the hips or a foot, in metres.
const SWING_ON := 0.40
const DRIFT_ON := 0.07
## An open hand becomes a fist this far into a change.
const NEW_SHAPE := 0.4
## Coming down, the soles are on the floor this much sooner than the rest of him has settled.
const TOUCHDOWN := 0.45
## The most that a push of 1 adds on its way, see push().
const PUSH_PEAK := 0.198

var skeleton: Skeleton3D

var _library: AnimationLibrary
var _clips := {}
## The bones that clips move, in the order parents come before their children.
var _bones := PackedInt32Array()
var _names: Array = []
var _rest: Array[Quaternion] = []
## Where each bone of the skeleton is in the lists here, or -1.
var _place := {}
var _hips := -1
## [thigh, shin, foot] as places in the lists.
var _legs: Array = []
## Bones that grow and shrink with a stretched limb, all that ever change size, and the hand that must not.
var _sizes: Array = []
var _sized: Array = []
## Open hands, fists and whatever they hold trade places by growing and shrinking to nothing.
const TRADES := ["palm", "fist", "grip", "gun", "bat", "chair", "hammer"]
var _shapes: Array = []
var _steady := -1

## What was last shown, and what before that.
var _now: Array[Quaternion] = []
var _was: Array[Quaternion] = []
var _size := PackedFloat32Array()
var _at := Vector3.ZERO
var _was_at := Vector3.ZERO
var _feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _was_feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _shown := 0

## The difference when the clip began, and the speed it had: turns as axis times angle, for each bone.
var _off: Array[Vector3] = []
var _off_speed: Array[Vector3] = []
var _size_off := PackedFloat32Array()
var _old_shapes := PackedFloat32Array()
var _at_off := Vector3.ZERO
var _at_speed := Vector3.ZERO
var _feet_off: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _feet_speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _on_floor := false
var _from_above := false
var _age := 0
var _frames := 0.0


## How much of a difference is still there. s goes from 0 to 1, and both ends are flat.
static func left(s: float) -> float:
	return 1.0 - s * s * s * (10.0 - s * (15.0 - 6.0 * s)) if s < 1.0 else 0.0


## How far a speed of 1 has carried it off by then. It begins with that speed and ends at rest where it began.
static func push(s: float) -> float:
	return s * (1.0 - s * s * (6.0 - s * (8.0 - 3.0 * s))) if s < 1.0 else 0.0


## A speed that carries nothing further than this within so many frames.
static func gently(speed: Vector3, frames: float, most: float) -> Vector3:
	return speed.limit_length(most / (PUSH_PEAK * frames))


## The way from one turn to another as axis times angle, the short way round.
static func _between(from: Quaternion, to: Quaternion) -> Vector3:
	var q := to * from.inverse()
	if q.w < 0.0:
		q = -q
	var axis := Vector3(q.x, q.y, q.z)
	var much := axis.length()
	return axis * (2.0 * atan2(much, q.w) / much) if much > 0.00001 else Vector3.ZERO


func _init(of: Skeleton3D, library: AnimationLibrary) -> void:
	skeleton = of
	_library = library
	var moved := {}
	for clip in library.get_animation_list():
		var c := {"clip": library.get_animation(clip), "turns": {}, "sizes": {}, "moves": {}}
		for t in c.clip.get_track_count():
			var bone: int = of.find_bone(c.clip.track_get_path(t).get_concatenated_subnames())
			if bone < 0:
				continue
			moved[bone] = true
			var kind: int = c.clip.track_get_type(t)
			c["turns" if kind == Animation.TYPE_ROTATION_3D else ("sizes" if kind == Animation.TYPE_SCALE_3D else "moves")][bone] = t
		_clips[clip] = c
	for bone in of.get_bone_count():
		if not moved.has(bone):
			continue
		_place[bone] = _bones.size()
		_bones.append(bone)
		_names.append(of.get_bone_name(bone))
		_rest.append(of.get_bone_rest(bone).basis.get_rotation_quaternion())
	_hips = _names.find("hips")
	for leg in LEGS:
		_legs.append(leg.map(func(n): return _names.find(n)))
	for k in _names.size():
		if _names[k].begins_with("upper_arm") or _names[k].begins_with("thigh"):
			_sizes.append(k)
		for clip in _clips:
			if _clips[clip].sizes.has(_bones[k]):
				_sized.append(k)
				break
		if _names[k].get_basename() in TRADES:
			_shapes.append(k)
	# A sword hand is always the same size. Hands that only hold something now and then change with the clip.
	if _sized.has(_names.find("hand.L")):
		_sizes.append_array([_names.find("hand.L"), _names.find("hand.R")])
	elif _sized.has(_names.find("hand.R")):
		_steady = _names.find("hand.R")
	_now.assign(_rest)
	_was.assign(_rest)
	_size.resize(_bones.size())
	_size.fill(1.0)
	_off.resize(_bones.size())
	_off_speed.resize(_bones.size())
	_size_off.resize(_bones.size())


## How long until nothing is left of the last change.
func frames_left() -> float:
	return maxf(_frames - _age, 0.0)


## He is somewhere else all of a sudden. The next clip starts clean.
func forget() -> void:
	_shown = 0
	_age = 0
	_frames = 0.0


## One bone's turn in a clip.
func _turn(clip: Dictionary, k: int, time: float) -> Quaternion:
	var t: int = clip.turns.get(_bones[k], -1)
	return clip.clip.rotation_track_interpolate(t, time) if t >= 0 else _rest[k]


func _size_of(clip: Dictionary, k: int, time: float) -> float:
	var t: int = clip.sizes.get(_bones[k], -1)
	return clip.clip.scale_track_interpolate(t, time).y if t >= 0 else 1.0


func _hips_at(clip: Dictionary, time: float) -> Vector3:
	var t: int = clip.moves.get(_bones[_hips], -1)
	return clip.clip.position_track_interpolate(t, time) if t >= 0 else skeleton.get_bone_rest(_bones[_hips]).origin


## Where a foot is, seen from the feet mark, for these turns of the bones.
func _foot(turns: Array, at: Vector3, sizes, leg: Array) -> Vector3:
	var hips := Transform3D(Basis(turns[_hips]), at)
	var thigh := hips * Transform3D(Basis(turns[leg[0]]).scaled_local(Vector3.ONE * sizes[leg[0]]), skeleton.get_bone_rest(_bones[leg[0]]).origin)
	var shin := thigh * Transform3D(Basis(turns[leg[1]]), skeleton.get_bone_rest(_bones[leg[1]]).origin)
	return shin * skeleton.get_bone_rest(_bones[leg[2]]).origin


## Another clip begins here, or the same one again. The difference to what was last shown is gone after so many frames.
## The clip is about to go from before to now.
func begin(clip_name: String, before: float, now: float, frames: float, on_floor: bool) -> void:
	_age = 0
	_frames = frames if _shown > 0 and frames >= 1.0 else 0.0
	if _frames == 0.0:
		return
	var clip: Dictionary = _clips[clip_name]
	var steady := _shown > 1
	var goal: Array[Quaternion] = []
	var next: Array[Quaternion] = []
	for k in _bones.size():
		goal.append(_turn(clip, k, before))
		next.append(_turn(clip, k, now))
		_off[k] = _between(goal[k], _now[k])
		_off_speed[k] = gently(_between(_was[k], _now[k]) - _between(goal[k], next[k]), frames, SWING_ON) if steady else Vector3.ZERO
	var sizes := _sizes_in(clip, before)
	for k in _sizes:
		_size_off[k] = _size[k] - sizes[k]
	_old_shapes = _size.duplicate()
	var at := _hips_at(clip, before)
	var at_next := _hips_at(clip, now)
	_at_off = _at - at
	_at_speed = gently((_at - _was_at) - (at_next - at), frames, DRIFT_ON) if steady else Vector3.ZERO
	_from_above = on_floor and not _on_floor
	_on_floor = on_floor
	if on_floor:
		var next_sizes := _sizes_in(clip, now)
		for i in 2:
			var to := _foot(goal, at, sizes, _legs[i])
			_feet_off[i] = _feet[i] - to
			_feet_speed[i] = gently((_feet[i] - _was_feet[i]) - (_foot(next, at_next, next_sizes, _legs[i]) - to), frames, DRIFT_ON) if steady else Vector3.ZERO


func _sizes_in(clip: Dictionary, time: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_bones.size())
	out.fill(1.0)
	for k in _sized:
		out[k] = _size_of(clip, k, time)
	return out


## Puts every bone where it belongs. on is false while time stands still.
func show(clip_name: String, time: float, on := true) -> void:
	var clip: Dictionary = _clips[clip_name]
	if on:
		_age += 1
		_was.assign(_now)
		_was_at = _at
		_was_feet.assign(_feet)
	var busy := _age < _frames
	var much := left(_age / _frames) if busy else 0.0
	var by := push(_age / _frames) * _frames if busy else 0.0
	var bare: Array[Quaternion] = []
	bare.resize(_bones.size())
	for k in _bones.size():
		var q := _turn(clip, k, time)
		bare[k] = q
		if busy:
			var off := _off[k] * much + _off_speed[k] * by
			var angle := off.length()
			if angle > 0.0001:
				q = Quaternion(off / angle, angle) * q
		_now[k] = q
	_size = _sizes_in(clip, time)
	_at = _hips_at(clip, time)
	var to: Array[Vector3] = []
	if busy:
		if _on_floor:
			for i in 2:
				to.append(_foot(bare, _at, _size, _legs[i]) + _feet_off[i] * much + _feet_speed[i] * by)
				if _from_above:
					to[i].y += _feet_off[i].y * (left(_age / _frames / TOUCHDOWN) - much) - _feet_speed[i].y * by
		_at += _at_off * much + _at_speed * by
		for k in _sizes:
			_size[k] += _size_off[k] * much
		if _age / _frames < NEW_SHAPE:
			for k in _shapes:
				_size[k] = _old_shapes[k]
	if _steady >= 0:
		_size[_steady] = 1.0 / _size[_names.find("upper_arm.R")]
	for i in 2:
		if not to.is_empty():
			# Never through the floor.
			to[i].y = maxf(to[i].y, 0.0)
			_reach(_legs[i], to[i], _size)
		_feet[i] = _foot(_now, _at, _size, _legs[i])
	_shown = mini(_shown + 1, 2) if on else maxi(_shown, 1)
	for k in _bones.size():
		skeleton.set_bone_pose_rotation(_bones[k], _now[k])
	for k in _sized:
		skeleton.set_bone_pose_scale(_bones[k], Vector3.ONE * _size[k])
	skeleton.set_bone_pose_position(_bones[_hips], _at)


## Bends one leg so that its foot comes to this place. The knee stays on the side it is on, and the sole as it was.
func _reach(leg: Array, to: Vector3, sizes: PackedFloat32Array) -> void:
	var hips := Transform3D(Basis(_now[_hips]), _at)
	var hip: Vector3 = hips * skeleton.get_bone_rest(_bones[leg[0]]).origin
	var knee_from: Vector3 = skeleton.get_bone_rest(_bones[leg[1]]).origin
	var foot_from: Vector3 = skeleton.get_bone_rest(_bones[leg[2]]).origin
	var thigh := _now[_hips] * _now[leg[0]]
	var shin := thigh * _now[leg[1]]
	var sole := shin * _now[leg[2]]
	var knee := hip + thigh * knee_from * sizes[leg[0]]
	var foot := knee + shin * foot_from * sizes[leg[0]]
	if foot.distance_to(to) < 0.0005:
		return
	var upper := knee_from.length() * sizes[leg[0]]
	var lower := foot_from.length() * sizes[leg[0]]
	var span := to - hip
	var far := clampf(span.length(), absf(upper - lower) + 0.001, (upper + lower) * 0.9995)
	var ahead := span.normalized()
	# How far along the straight line the knee is, and how far off it.
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	var aside := sqrt(maxf(upper * upper - along * along, 0.0))
	var bend := (knee - hip) - ahead * (knee - hip).dot(ahead)
	if bend.length() < 0.004:
		# Straight as a stick: a knee bends forward.
		bend = _now[_hips] * Vector3.RIGHT
		bend -= ahead * bend.dot(ahead)
	var new_knee := hip + ahead * along + bend.normalized() * aside
	thigh = Quaternion((knee - hip).normalized(), (new_knee - hip).normalized()) * thigh
	var new_foot := hip + ahead * far
	var shin_now := thigh * _now[leg[1]]
	shin = Quaternion((shin_now * foot_from).normalized(), (new_foot - new_knee).normalized()) * shin_now
	_now[leg[0]] = (_now[_hips].inverse() * thigh).normalized()
	_now[leg[1]] = (thigh.inverse() * shin).normalized()
	_now[leg[2]] = (shin.inverse() * sole).normalized()


## His mirror image takes over, so left and right trade places in all that was shown. He looks the same as before.
func trade_sides() -> void:
	if _shown == 0:
		return
	_now = _mirrored(_now)
	_was = _mirrored(_was)
	var sizes := _size.duplicate()
	for k in _bones.size():
		_size[k] = sizes[_other_side(k)]
	_at *= ACROSS
	_was_at *= ACROSS
	_feet = [_feet[1] * ACROSS, _feet[0] * ACROSS]
	_was_feet = [_was_feet[1] * ACROSS, _was_feet[0] * ACROSS]


func _other_side(k: int) -> int:
	var name: String = _names[k]
	if name.ends_with(".L"):
		return _names.find(name.trim_suffix(".L") + ".R") if _names.has(name.trim_suffix(".L") + ".R") else k
	if name.ends_with(".R"):
		return _names.find(name.trim_suffix(".R") + ".L") if _names.has(name.trim_suffix(".R") + ".L") else k
	return k


func _mirrored(turns: Array[Quaternion]) -> Array[Quaternion]:
	# How far each bone is turned away from rest, as seen from the model.
	var away: Array[Quaternion] = []
	var whole: Array[Quaternion] = []
	var still: Array[Quaternion] = []
	var above := PackedInt32Array()
	for k in _bones.size():
		var parent: int = skeleton.get_bone_parent(_bones[k])
		while parent >= 0 and not _place.has(parent):
			parent = skeleton.get_bone_parent(parent)
		above.append(_place[parent] if parent >= 0 else -1)
		var p := above[k]
		whole.append((whole[p] if p >= 0 else Quaternion.IDENTITY) * turns[k])
		still.append((still[p] if p >= 0 else Quaternion.IDENTITY) * _rest[k])
		away.append(whole[k] * still[k].inverse())
	var out: Array[Quaternion] = []
	var turned: Array[Quaternion] = []
	for k in _bones.size():
		var q := away[_other_side(k)]
		# Seen in a mirror, a turn about any axis in its plane goes the other way round.
		turned.append(Quaternion(-q.x, -q.y, q.z, q.w) * still[k])
		out.append(((turned[above[k]].inverse() if above[k] >= 0 else Quaternion.IDENTITY) * turned[k]).normalized())
	return out
