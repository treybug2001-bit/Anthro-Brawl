extends RefCounted
## Carries a body from one animation into the next without a jump. A new clip plays at full strength from its first
## frame. The difference between it and the pose the body was really in is added on top and melts away. It begins
## with the speed the body had, so a limb swings on for a moment before it follows. Nothing snaps, nothing stops
## dead, and no clip is ever played half way.
##
## Feet on the floor go straight from where they stood to where they are to stand, whatever the hips do meanwhile. Whoever
## walks or runs gets his feet from view/gait.gd.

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
## An attack comes out of the hips: they are this many frames ahead of the clip on the way to the blow, and the hands behind it.
## By the time it hits they are all together again. Never more than LEAD_SHARE of the way.
const LEAD := {"hips": 3.4, "spine": 2.8, "chest": 2.0, "shoulder": 0.7, "forearm": -1.2, "hand": -1.8, "shin": -0.8, "foot": -1.2}
const LEAD_SHARE := 0.19
## However fast he spins, no part of him gets further ahead of the clip than this, in radians and in metres. Hips, spine and
## chest add up.
const LEAD_TURN := {"hips": 0.32, "spine": 0.20, "chest": 0.16, "shoulder": 0.12, "forearm": 0.40, "hand": 0.40, "shin": 0.30, "foot": 0.30}
const LEAD_WAY := 0.10
## The neck keeps the head where the clip has it, with this much of the work.
const NECK := 0.55
## These bend less in a soft landing, and the first of them more in a hard one. Arms that went further down would reach into the floor.
const GIVES := ["hips", "spine", "chest", "neck", "head", "thigh", "shin", "foot", "shoulder", "upper_arm", "forearm", "hand"]
const ARMS_FROM := 8
## A foot this far above the floor stands on it no more, in metres.
const OFF_THE_FLOOR := [0.02, 0.10]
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
## The bone each of them hangs on, as a place in the lists.
var _above := PackedInt32Array()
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
## How far the hips give way so that a foot reaches the floor.
var _drop := 0.0
var _age := 0
var _frames := 0.0

## How strongly the clip is played, and at which frame it hits, or 0. See set_style().
var _force := 1.0
var _hits_at := 0.0
var _leads := PackedFloat32Array()
var _lead_most := PackedFloat32Array()
var _neck: Array[int] = []
var _gives := PackedInt32Array()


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
	for k in _names.size():
		var parent: int = of.get_bone_parent(_bones[k])
		while parent >= 0 and not _place.has(parent):
			parent = of.get_bone_parent(parent)
		_above.append(_place[parent] if parent >= 0 else -1)
		var kind: String = _names[k].get_basename()
		_leads.append(LEAD.get(kind, 0.0))
		_lead_most.append(LEAD_TURN.get(kind, 0.0))
		_gives.append(GIVES.find(kind))
	_hips = _names.find("hips")
	_neck.assign([_names.find("chest"), _names.find("neck"), _names.find("head")])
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
	_drop = 0.0
	_age = 0
	_frames = 0.0


## How the clip that begins next is to be played. force: 1 as it was made, 0 as if he just stood there at its end, more than 1
## is deeper than it was made. Only for clips that end standing up. hits_at: the body goes ahead of the hands up to this frame.
func set_style(force: float, hits_at: float) -> void:
	_force = force
	_hits_at = hits_at


## How strongly a landing has to be played to be so many times as deep as his crouch.
func force_for(clip_name: String, deep: float) -> float:
	var clip: Dictionary = _clips[clip_name]
	var length: float = clip.clip.length
	var end := _hips_at(clip, length).y
	var low := end
	for i in 12:
		low = minf(low, _hips_at(clip, length * i / 12.0).y)
	return deep * (end - _hips_at(_clips.crouch, 0.0).y) / maxf(end - low, 0.01)


## The time at which a bone is in the clip when the clip is at this one.
func _own_time(k: int, time: float) -> float:
	var s := time * 60.0 / _hits_at
	var ahead := clampf(_leads[k], -_hits_at * LEAD_SHARE, _hits_at * LEAD_SHARE)
	return time + ahead / 60.0 * s * s * s * s * (1.0 - s) * (1.0 - s) / 0.02195 if s < 1.0 else time


## One bone's turn in a clip, played the way it is to be played.
func _played(clip: Dictionary, k: int, time: float) -> Quaternion:
	var q := _turn(clip, k, time)
	if time * 60.0 < _hits_at and _leads[k] != 0.0:
		var ahead := _between(q, _turn(clip, k, _own_time(k, time))).limit_length(_lead_most[k])
		var far := ahead.length()
		return Quaternion(ahead / far, far) * q if far > 0.0001 else q
	if _force != 1.0 and _gives[k] >= 0:
		var end := _turn(clip, k, clip.clip.length)
		var off := _between(end, q) * (minf(_force, 1.0) if _gives[k] >= ARMS_FROM else _force)
		var angle := off.length()
		return Quaternion(off / angle, angle) * end if angle > 0.0001 else end
	return q


## All of them. The eyes stay on the target while the body goes ahead.
func _all_played(clip: Dictionary, time: float) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	for k in _bones.size():
		out.append(_played(clip, k, time))
	if time * 60.0 >= _hits_at:
		return out
	var made := out.duplicate()
	var k := _neck[2]
	while k >= 0:
		made[k] = _turn(clip, k, time)
		k = _above[k]
	var head := whole(made, _neck[2])
	var chest := whole(out, _neck[0])
	var back := head * whole(out, _neck[2]).inverse()
	var neck := Quaternion.IDENTITY.slerp(back, NECK) * chest * out[_neck[1]]
	out[_neck[1]] = (chest.inverse() * neck).normalized()
	out[_neck[2]] = (neck.inverse() * head).normalized()
	return out


func _hips_played(clip: Dictionary, time: float) -> Vector3:
	var at := _hips_at(clip, time)
	if time * 60.0 < _hits_at:
		return at + (_hips_at(clip, _own_time(_hips, time)) - at).limit_length(LEAD_WAY)
	return _hips_at(clip, clip.clip.length).lerp(at, _force) if _force != 1.0 else at


## Where the feet are to be: a foot on the floor stays where the clip has it, whatever the rest of him does. Returns [place of
## the left one, of the right one, how the soles have to be turned back for that, ...].
func _stand(clip: Dictionary, played: Array[Quaternion], at: Vector3, sizes: PackedFloat32Array, time: float) -> Array:
	var out := []
	var soles := []
	var plain := _force == 1.0 and _hits_at <= 0.0
	var made: Array[Quaternion] = []
	if not plain:
		made.resize(_bones.size())
		made[_hips] = _turn(clip, _hips, time)
	for i in 2:
		var leg: Array = _legs[i]
		var place := _foot(played, at, sizes, leg)
		if plain:
			out.append(place)
			continue
		for k in leg:
			made[k] = _turn(clip, k, time)
		var real := _foot(made, _hips_at(clip, time), sizes, leg)
		var flies := smoothstep(OFF_THE_FLOOR[0], OFF_THE_FLOOR[1], real.y - rest_of_foot(i).origin.y)
		out.append(real.lerp(place, flies))
		var back := _sole(made, leg) * _sole(played, leg).inverse()
		soles.append(back.slerp(Quaternion.IDENTITY, flies))
	return out + soles


func _sole(turns: Array[Quaternion], leg: Array) -> Quaternion:
	return turns[_hips] * turns[leg[0]] * turns[leg[1]] * turns[leg[2]]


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


func leg_length() -> float:
	return skeleton.get_bone_rest(_bones[_legs[0][1]]).origin.length() + skeleton.get_bone_rest(_bones[_legs[0][2]]).origin.length()


func rest_of_foot(i: int) -> Transform3D:
	return skeleton.get_bone_global_rest(_bones[_legs[i][2]])


## Where the foot is that was last shown.
func foot_now(i: int) -> Vector3:
	return _feet[i]


func length_of(clip_name: String) -> float:
	return _clips[clip_name].clip.length


## A foot in a clip, and the joint its leg hangs on.
func foot_in(clip_name: String, i: int, time: float) -> Transform3D:
	var clip: Dictionary = _clips[clip_name]
	var turns: Array[Quaternion] = []
	for k in _bones.size():
		turns.append(_turn(clip, k, time))
	var leg: Array = _legs[i]
	return Transform3D(Basis(turns[_hips] * turns[leg[0]] * turns[leg[1]] * turns[leg[2]]), _foot(turns, _hips_at(clip, time), _sizes_in(clip, time), leg))


func hip_in(clip_name: String, i: int, time: float) -> Vector3:
	var clip: Dictionary = _clips[clip_name]
	return Transform3D(Basis(_turn(clip, _hips, time)), _hips_at(clip, time)) * skeleton.get_bone_rest(_bones[_legs[i][0]]).origin


## Another clip begins here, or the same one again. The difference to what was last shown is gone after so many frames.
## The clip is about to go from before to now.
func begin(clip_name: String, before: float, now: float, frames: float, on_floor: bool) -> void:
	_age = 0
	_frames = frames if _shown > 0 and frames >= 1.0 else 0.0
	if _frames == 0.0:
		return
	var clip: Dictionary = _clips[clip_name]
	var steady := _shown > 1
	var goal := _all_played(clip, before)
	var next := _all_played(clip, now)
	for k in _bones.size():
		_off[k] = _between(goal[k], _now[k])
		_off_speed[k] = gently(_between(_was[k], _now[k]) - _between(goal[k], next[k]), frames, SWING_ON) if steady else Vector3.ZERO
	var sizes := _sizes_in(clip, before)
	for k in _sizes:
		_size_off[k] = _size[k] - sizes[k]
	_old_shapes = _size.duplicate()
	var at := _hips_played(clip, before)
	var at_next := _hips_played(clip, now)
	_at_off = _at - at
	_at_speed = gently((_at - _was_at) - (at_next - at), frames, DRIFT_ON) if steady else Vector3.ZERO
	_from_above = on_floor and not _on_floor
	_on_floor = on_floor
	if on_floor:
		var here := _stand(clip, goal, at, sizes, before)
		var then := _stand(clip, next, at_next, _sizes_in(clip, now), now)
		for i in 2:
			_feet_off[i] = _feet[i] - here[i]
			_feet_speed[i] = gently((_feet[i] - _was_feet[i]) - (then[i] - here[i]), frames, DRIFT_ON) if steady else Vector3.ZERO


func _sizes_in(clip: Dictionary, time: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_bones.size())
	out.fill(1.0)
	for k in _sized:
		out[k] = _size_of(clip, k, time)
	return out


## Puts every bone where it belongs. on is false while time stands still. gait has the feet of whoever walks: [[ankle, sole,
## does it stand], ...], or only how far they are from where the clip has them: [Vector3, Vector3].
func show(clip_name: String, time: float, on := true, gait := []) -> void:
	var clip: Dictionary = _clips[clip_name]
	if on:
		_age += 1
		_was.assign(_now)
		_was_at = _at
		_was_feet.assign(_feet)
	var busy := _age < _frames
	var much := left(_age / _frames) if busy else 0.0
	var by := push(_age / _frames) * _frames if busy else 0.0
	var bare := _all_played(clip, time)
	for k in _bones.size():
		var q := bare[k]
		if busy:
			var off := _off[k] * much + _off_speed[k] * by
			var angle := off.length()
			if angle > 0.0001:
				q = Quaternion(off / angle, angle) * q
		_now[k] = q
	_size = _sizes_in(clip, time)
	_at = _hips_played(clip, time)
	var to: Array[Vector3] = []
	var soles := []
	var steps: bool = gait.size() == 2 and gait[0] is Array
	if steps:
		to.assign(gait.map(func(foot): return foot[0]))
	elif gait.size() == 2 or _on_floor and (busy or _force != 1.0 or _hits_at > time * 60.0):
		var stand := _stand(clip, bare, _at, _size, time)
		soles = stand.slice(2)
		for i in 2:
			to.append(stand[i] + (gait[i] if gait.size() == 2 else Vector3.ZERO))
	if busy:
		if _on_floor and not steps:
			for i in 2:
				to[i] += _feet_off[i] * much + _feet_speed[i] * by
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
	if on:
		# Soon enough to stay on the floor, slowly enough not to be seen.
		var short := _short_of(gait) if steps else 0.0
		_drop = lerpf(_drop, short, 0.6 if short > _drop else 0.2)
	_at.y -= _drop
	for i in 2:
		if not to.is_empty():
			# Never through the floor.
			to[i].y = maxf(to[i].y, 0.0 if gait.is_empty() else rest_of_foot(i).origin.y * 0.97)
			var lies = gait[i][1] if steps else null
			if not soles.is_empty():
				lies = Basis(soles[i].slerp(Quaternion.IDENTITY, much) * _sole(_now, _legs[i]))
			_reach(_legs[i], to[i], _size, lies)
		_feet[i] = _foot(_now, _at, _size, _legs[i])
	_shown = mini(_shown + 1, 2) if on else maxi(_shown, 1)
	write(_now)
	for k in _sized:
		skeleton.set_bone_pose_scale(_bones[k], Vector3.ONE * _size[k])
	skeleton.set_bone_pose_position(_bones[_hips], _at)


## Turns the bones without a memory of it. view/manners.gd bends him further that way.
func write(turns_: Array[Quaternion]) -> void:
	for k in _bones.size():
		skeleton.set_bone_pose_rotation(_bones[k], turns_[k])


func turns() -> Array[Quaternion]:
	return _now.duplicate()


func find(bone: String) -> int:
	return _names.find(bone)


func above(k: int) -> int:
	return _above[k]


func at_rest(k: int) -> Quaternion:
	return _rest[k]


func joint(k: int) -> Vector3:
	return skeleton.get_bone_rest(_bones[k]).origin


## How a bone is turned, seen from the model.
func whole(turns_: Array[Quaternion], k: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	while k >= 0:
		q = turns_[k] * q
		k = _above[k]
	return q


func whole_at_rest(k: int) -> Quaternion:
	return whole(_rest, k)


## How much too high the hips are for the feet that stand.
func _short_of(gait: Array) -> float:
	var most := 0.0
	for i in 2:
		if gait[i][2]:
			var hip: Vector3 = Transform3D(Basis(_now[_hips]), _at) * skeleton.get_bone_rest(_bones[_legs[i][0]]).origin
			var way: Vector3 = hip - gait[i][0]
			var long := leg_length() * _size[_legs[i][0]] * 0.995
			most = maxf(most, way.y - sqrt(maxf(long * long - way.x * way.x - way.z * way.z, 0.0)))
	return most


## Bends one leg so that its foot comes to this place. The knee stays on the side it is on, and the sole as it was or as told.
func _reach(leg: Array, to: Vector3, sizes: PackedFloat32Array, lies = null) -> void:
	var hips := Transform3D(Basis(_now[_hips]), _at)
	var hip: Vector3 = hips * skeleton.get_bone_rest(_bones[leg[0]]).origin
	var knee_from: Vector3 = skeleton.get_bone_rest(_bones[leg[1]]).origin
	var foot_from: Vector3 = skeleton.get_bone_rest(_bones[leg[2]]).origin
	var thigh := _now[_hips] * _now[leg[0]]
	var shin := thigh * _now[leg[1]]
	var sole := shin * _now[leg[2]]
	if lies != null:
		sole = lies.get_rotation_quaternion()
	var knee := hip + thigh * knee_from * sizes[leg[0]]
	var foot := knee + shin * foot_from * sizes[leg[0]]
	if lies == null and foot.distance_to(to) < 0.0005:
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
	for k in _bones.size():
		var p := _above[k]
		whole.append((whole[p] if p >= 0 else Quaternion.IDENTITY) * turns[k])
		still.append((still[p] if p >= 0 else Quaternion.IDENTITY) * _rest[k])
		away.append(whole[k] * still[k].inverse())
	var out: Array[Quaternion] = []
	var turned: Array[Quaternion] = []
	for k in _bones.size():
		var q := away[_other_side(k)]
		# Seen in a mirror, a turn about any axis in its plane goes the other way round.
		turned.append(Quaternion(-q.x, -q.y, q.z, q.w) * still[k])
		out.append(((turned[_above[k]].inverse() if _above[k] >= 0 else Quaternion.IDENTITY) * turned[k]).normalized())
	return out
