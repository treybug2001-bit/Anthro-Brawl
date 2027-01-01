extends Node3D
## Shows one fighter as a 3D model made in Blender. It reads the fighter and
## never writes to it. Which clip plays, and how fast, comes from the fighter's
## pose. Cloth swings here, one step per simulation frame, so pausing, frame
## advance and hitlag freeze it too.
##
## view/flow.gd carries the body from one clip into the next. The simulation knows nothing of that: its hits
## and hurtboxes are on the clip itself, so an attack has to be all there before it can hit.
##
## On a screen faster than the simulation the bones are drawn between two frames, just like the place he is at.
## A second skeleton does that, as the cloth must swing once a frame and no more.

const ShieldShader := preload("res://view/shield.gdshader")
const StageView := preload("res://view/stage_view.gd")
const SwingTrail := preload("res://view/swing_trail.gd")
const BladeLight := preload("res://view/blade_light.gd")
const Whip := preload("res://view/whip.gd")
const Steam := preload("res://view/steam.gd")
const Wear := preload("res://view/skin.gd")
const Face := preload("res://view/face.gd")
const Flow := preload("res://view/flow.gd")
const Gait := preload("res://view/gait.gd")
const Manners := preload("res://view/manners.gd")
const FRAME := 1.0 / 60.0
## The model turns this far toward the camera, so faces stay visible.
const TOWARD_CAMERA := 27.0
const LOOPS := ["idle", "walk", "run", "crouch", "fall", "fast_fall", "helpless", "shield", "teeter", "ledge_hang", "tumble", "down", "dizzy", "hold", "held", "carry_stand", "carry_walk", "carry_fall", "carried"]
## The shield goes from the first colour to the second as it wears down.
const SHIELD_FULL := Color(0.35, 0.68, 1.0)
const SHIELD_WORN := Color(1.0, 0.24, 0.16)
## A mirrored fighter who has gone this far without a knockout starts over from the middle, in metres.
const ROAM := 300.0
## An attack has shaken off whatever came before it this far into the frames before it hits, and what is left then is
## too little to see.
const READY_AT := 0.88
## In frames: the longest it may take, and what an attack takes that never hits by itself.
const LONGEST := 9.0
const NO_HIT := 7.0
const MIDWAY := 4.0
## How long somebody struck takes to fold up once the freeze is over, and to drop from one kind of pain into the next.
const FOLD := 3.0
const STAGGER := 5.0
## A turn takes this long.
const TURN := 8.0
## He is put somewhere else at once in these, and slides there on the screen instead.
const PUT := ["ledge_catch", "ledge_hang", "ledge_climb", "ledge_roll", "ledge_jump", "ledge_attack", "ledge_strike", "held", "held_hit", "hold", "carried", "thrown", "grab_release"]
const SLIDE := 6.0
## This high above the feet of an opponent he looks, in game units.
const EYES := 11.0
## How far a hit character shakes during hitlag, in game units.
const SHAKE := 0.7
## Loose parts that swing: [first bone, last bone, stiffness, drag, gravity, radius]
const CLOTH := [
	["scarf1", "scarf3", 0.9, 0.30, 0.6, 0.03],
	["ear1.L", "ear2.L", 1.1, 0.25, 0.7, 0.03],
	["ear1.R", "ear2.R", 1.1, 0.25, 0.7, 0.03],
	["coat1", "coat2", 1.6, 0.40, 0.8, 0.09],
	["tail1", "tail3", 2.4, 0.35, 0.3, 0.04],
	["tail1", "tail2", 3.0, 0.40, 0.3, 0.04],
	["curl1", "curl2", 9.0, 0.45, 0.10, 0.03],
	["tuft1", "tuft2", 2.0, 0.22, 0.10, 0.02],
	["band1.L", "band3.L", 1.0, 0.30, 0.5, 0.03],
	["band1.R", "band3.R", 1.0, 0.30, 0.5, 0.03],
]

## Those that hang behind the legs, by their first bone.
const OVER_LEGS := ["coat1", "tail1"]

var main
var fighter
## Which of his sets he wears, see view/colors.gd. Set before he comes in.
var color := 0

var _model: Node3D
var _flow: Flow
var _gait: Gait
var _manners: Manners
## What the simulation's frames look like, and what is drawn between them.
var _skeleton: Skeleton3D
var _drawn: Skeleton3D
## Every bone of the last two frames, cloth and all: [turns, places, sizes]
var _frames := []
var _fresh := false
## The second skeleton is ahead of the first one's frame and shows something in between.
var _between := false
var _share_seen := -1.0
var _cloth: SpringBoneSimulator3D
var _claw_light: OmniLight3D
var _meshes: Array = []
var _overlay := StandardMaterial3D.new()
var _shield := MeshInstance3D.new()
var _shield_flash := 0.0
var _pose_was_held := false
var face: Face
## The clip has moved the bones in this frame, those of the face too.
var _posed := false
## The blow is on his face already, and the freeze goes on.
var _face_was_held := false
var _trail := SwingTrail.new()
## Only on whoever carries a sword.
var blade_light: BladeLight
var _whip: Whip
var _yaw := 0.0
var _last_yaw := 0.0
var _yaw_speed := 0.0
## A turn on its way: [how far there is to go, how fast it began, in how many frames, how old it is]
var _turning := []
var _facing_seen := 0
## The same for a place he was put.
var _sliding := []
var _aside := Vector2.ZERO
var _last_aside := Vector2.ZERO
## How far behind or in front of everybody else he is while somebody swings him round.
var _deep := 0.0
var _state_before := ""
## 1, or -1 while he is drawn as his own mirror image. The model itself is never flipped, as the cloth cannot
## swing in a flipped world. It moves about as if he faced right, at _side * x + _shift, and only what is
## drawn of it is flipped and put where he really is.
var _side := 1.0
var _shift := 0.0
var _squash := 1.0
var _last_squash := 1.0
var _squash_goal := 1.0
var _shake := 0.0
var _time := 0
var _state_seen := -1
var _state_name := ""
var _clip_seen := -1
## Frames have been played again, online. The clip may stand somewhere else now.
var replayed := false
var _playing := ""
var _time_shown := 0.0
var _last_x := 0.0
var _last_y := 0.0


func _ready() -> void:
	_model = load("res://models/%s.glb" % fighter.character.id).instantiate()
	add_child(_model)
	var player: AnimationPlayer = _model.find_children("*", "AnimationPlayer")[0]
	player.active = false
	_skeleton = _model.find_children("*", "Skeleton3D")[0]
	var library := player.get_animation_library("")
	for clip in LOOPS:
		# Only fighters who can grab have a hold.
		if library.has_animation(clip):
			library.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_flow = Flow.new(_skeleton, library)
	_gait = Gait.new(_flow)
	_manners = Manners.new(_flow)
	_add_cloth()
	_dress_materials()
	_add_drawn()
	_light_claws()

	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var mat := ShaderMaterial.new()
	mat.shader = ShieldShader
	ball.material = mat
	_shield.mesh = ball
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield.visible = false
	add_child(_shield)
	_trail.main = main
	_trail.fighter = fighter
	_trail.bones = _skeleton
	_trail.top_level = true
	add_child(_trail)
	if fighter.character.has("blade"):
		blade_light = BladeLight.new()
		blade_light.main = main
		blade_light.fighter = fighter
		blade_light.holder = self
		blade_light.top_level = true
		add_child(blade_light)
	if fighter.character.has("whip"):
		_whip = Whip.new()
		_whip.main = main
		_whip.view = self
		_whip.fighter = fighter
		_whip.top_level = true
		# After he has been placed for the picture, as it hangs in his hand.
		_whip.process_priority = 1
		add_child(_whip)
	_yaw = _goal_yaw()
	_last_yaw = _yaw
	_facing_seen = fighter.facing
	_choose_side()


## The meshes hang on a copy of the skeleton, which is posed for every picture.
func _add_drawn() -> void:
	_drawn = Skeleton3D.new()
	_drawn.name = "Drawn"
	for i in _skeleton.get_bone_count():
		_drawn.add_bone(_skeleton.get_bone_name(i))
	for i in _skeleton.get_bone_count():
		_drawn.set_bone_parent(i, _skeleton.get_bone_parent(i))
		_drawn.set_bone_rest(i, _skeleton.get_bone_rest(i))
	_drawn.reset_bone_poses()
	_skeleton.get_parent().add_child(_drawn)
	_drawn.transform = _skeleton.transform
	for m in _meshes:
		m.skeleton = m.get_path_to(_drawn)
	_skeleton.skeleton_updated.connect(_keep_frame)


## The cloth has swung, so this frame's bones are final.
func _keep_frame() -> void:
	if not _fresh:
		return
	_fresh = false
	var turns: Array[Quaternion] = []
	var places := PackedVector3Array()
	var sizes := PackedVector3Array()
	for i in _skeleton.get_bone_count():
		turns.append(_skeleton.get_bone_pose_rotation(i))
		places.append(_skeleton.get_bone_pose_position(i))
		sizes.append(_skeleton.get_bone_pose_scale(i))
	_frames.append([turns, places, sizes])
	if _frames.size() > 2:
		_frames.pop_front()
	_share_seen = -1.0


## Poses the bones that are drawn: 0 is the frame before, 1 the last one.
func _draw_bones(share: float) -> void:
	if _frames.is_empty() or share == _share_seen:
		return
	var to: Array = _frames[-1]
	var from: Array = _frames[0]
	var whole := share >= 1.0 or is_same(from, to)
	for i in _drawn.get_bone_count():
		if whole:
			_drawn.set_bone_pose_rotation(i, to[0][i])
			_drawn.set_bone_pose_position(i, to[1][i])
			_drawn.set_bone_pose_scale(i, to[2][i])
			continue
		_drawn.set_bone_pose_rotation(i, from[0][i].slerp(to[0][i], share))
		_drawn.set_bone_pose_position(i, from[1][i].lerp(to[1][i], share))
		# A fist takes the place of an open hand at once.
		_drawn.set_bone_pose_scale(i, from[2][i].lerp(to[2][i], share) if absf(from[2][i].y - to[2][i].y) < 0.9 else to[2][i])
	_share_seen = share


func _add_cloth() -> void:
	_skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var chains: Array = []
	var used := {}
	for c in CLOTH:
		if _skeleton.find_bone(c[0]) >= 0 and _skeleton.find_bone(c[1]) >= 0 and not used.has(c[0]):
			used[c[0]] = true
			chains.append(c)
	if chains.is_empty():
		return
	_cloth = SpringBoneSimulator3D.new()
	_skeleton.add_child(_cloth)
	_cloth.setting_count = chains.size()
	var size: float = Face.size_of(fighter.character.id)
	for i in chains.size():
		var c: Array = chains[i]
		_cloth.set_root_bone_name(i, c[0])
		_cloth.set_end_bone_name(i, c[1])
		_cloth.set_extend_end_bone(i, true)
		_cloth.set_end_bone_length(i, 0.12 * size)
		_cloth.set_stiffness(i, c[2])
		_cloth.set_drag(i, c[3])
		_cloth.set_gravity(i, c[4])
		_cloth.set_radius(i, c[5] * size)
		_cloth.set_enable_all_child_collisions(i, c[0] in OVER_LEGS)
	if chains.any(func(c): return c[0] in OVER_LEGS):
		_keep_off_legs(size)


## A coat or a tail slides off the legs instead of hanging through them.
func _keep_off_legs(size: float) -> void:
	for side in [".L", ".R"]:
		for part in [["thigh", "shin", 0.095], ["shin", "foot", 0.085]]:
			var bone := _skeleton.find_bone(part[0] + side)
			var next := _skeleton.find_bone(part[1] + side)
			var along := _skeleton.get_bone_rest(next).origin
			var leg := SpringBoneCollisionCapsule3D.new()
			_cloth.add_child(leg)
			leg.bone = bone
			leg.position_offset = along * 0.5
			leg.rotation_offset = Quaternion(Vector3.UP, along.normalized())
			leg.radius = part[2] * size
			leg.height = along.length() + part[2] * size


## Claws of light shine on the fist that wears them.
func _light_claws() -> void:
	if not fighter.character.poses.index.has("claw.R"):
		return
	_claw_light = OmniLight3D.new()
	_claw_light.light_color = Color(0.90, 0.22, 0.95)
	_claw_light.light_energy = 0.8
	_claw_light.omni_range = 0.75
	_drawn.add_child(_claw_light)


func _dress_materials() -> void:
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(0.75, 0.9, 1.0, 0.0)
	_meshes = _model.find_children("*", "MeshInstance3D")
	for m in _meshes:
		m.layers |= StageView.FIGHTERS
	var id: String = fighter.character.id
	face = Face.new(_skeleton, id, Wear.dress(_model, id, color), fighter.index)


## One simulation frame has passed.
func tick() -> void:
	_time += 1
	_between = false
	_share_seen = -1.0
	if _frames.size() == 2:
		# If nothing moves now, nothing is drawn on its way either.
		_frames[0] = _frames[1]
	_fresh = true
	_last_yaw = _yaw
	_last_squash = _squash
	_last_aside = _aside
	# Played again, the same count can mean another state.
	var changed: bool = fighter.state_count != _state_seen or fighter.state != _state_name
	_state_seen = fighter.state_count
	_state_name = fighter.state
	var frozen: bool = fighter.hitlag > 0
	# Only the one being hit shakes. The attacker just stops.
	_shake = SHAKE * (1.0 if _time % 2 else -1.0) if frozen and (not fighter.pending_launch.is_empty() or fighter.state in ["shield_stun", "held_hit"]) else 0.0
	if changed:
		_react(fighter.state)
	var held_pose: bool = not fighter.thrown_from.is_empty()
	# A respawn is a teleport, not a swing.
	var jumped: bool = Vector2(fighter.x - _last_x, fighter.y - _last_y).length() > 25.0
	var begins: bool = not held_pose and _is_another()
	var fade := _fade_frames() if begins else 0.0
	if not held_pose:
		# Somebody struck, or let go in a throw, is turned at once.
		var at_once: bool = _pose_was_held or changed and (fighter.state in ["wall_tech", "wall_tech_jump"] or fighter.world.data.states[fighter.state].get("stun", false))
		_turn_round(at_once, frozen, fade if begins and fighter.move_id != "" else 0.0)
		if not frozen:
			_squash = lerpf(_squash, _squash_goal, 0.5)
			_squash_goal = lerpf(_squash_goal, 1.0, 0.24)
	_pose_was_held = held_pose
	var traded := _choose_side(jumped)
	if held_pose:
		# A throw has let go: the victim keeps its last pose until it flies off.
		if _playing == "":
			_playing = fighter.pose.clip
		_flow.show(_playing, fighter.thrown_from.time * FRAME, false)
		_posed = true
	else:
		_play(begins, fade, traded)
	if not frozen:
		_manners.tick(fighter, _playing, _way_to(_opponent()), _to_camera())
	if _posed:
		_manners.show()
	_slide_there(changed and not jumped and not held_pose, frozen)
	_place()
	_trail.tick()

	if _cloth and jumped:
		_cloth.reset()
	_last_x = fighter.x
	_last_y = fighter.y
	_state_before = fighter.state
	_make_a_face()
	if not frozen:
		_skeleton.advance(FRAME)
	if blade_light:
		blade_light.tick()
	if _whip:
		_whip.tick()
	_light_up()


## Whoever is closest of those he fights, or null.
func _opponent():
	var out = null
	for other in fighter.world.fighters:
		if other != fighter and not other.info().get("out_of_play", false) and (out == null or absf(other.x - fighter.x) + absf(other.y - fighter.y) < absf(out.x - fighter.x) + absf(out.y - fighter.y)):
			out = other
	return out


## He is somewhere else all of a sudden, in the middle of something else.
func jump() -> void:
	replayed = false
	_flow.forget()
	_gait.forget()
	_manners.forget()
	_frames.clear()
	_turning = []
	_sliding = []
	_aside = Vector2.ZERO
	_playing = ""
	_state_seen = -1
	_squash = 1.0
	_squash_goal = 1.0
	_shield_flash = 0.0
	_pose_was_held = false
	_face_was_held = false
	_yaw = _goal_yaw()
	_yaw_speed = 0.0
	_facing_seen = fighter.facing
	_trail.forget()
	if _cloth:
		_cloth.reset()


## The clip has just put every bone in its place, so the face comes after it. He keeps an eye on the closest one.
func _make_a_face() -> void:
	for e in fighter.world.events:
		if e.type == "hit" and e.attacker == fighter.index and e.victim != fighter.index and e.tumble:
			face.enjoy(e.lethal)
	var feeling: Array = face.feel(fighter)
	var sounds = main.get("sounds")
	face.talk = sounds.voices.mouth(fighter.index) if sounds else -1.0
	var other = _opponent()
	if other:
		var head := bone("head")
		var there: Vector3 = main.to_world(other.x, other.y + EYES)
		face.look_toward(face.from_world(head, there - head.origin))
	else:
		face.look = Vector2.ZERO
	var struck: bool = fighter.hitlag > 0 and not fighter.pending_launch.is_empty()
	if struck and not _face_was_held:
		# The blow shows at once, and stays on his face as long as the freeze lasts.
		face.ease_to(feeling[0], feeling[1], 1.0)
	elif fighter.hitlag <= 0:
		face.ease_to(feeling[0], feeling[1])
	else:
		face.hold(_posed)
	_face_was_held = struck



## Can he be seen at all right now?
func is_shown() -> bool:
	return _model.visible


## Has another clip begun, or the same one again? Frames that were played again mostly end up where he was anyway.
func _is_another() -> bool:
	var pose = fighter.pose
	if replayed and pose.clip == _playing and absf(pose.time - _time_shown - pose.rate) < 1.5:
		_clip_seen = pose.starts
	return pose.starts != _clip_seen or pose.clip != _playing


## How many frames the body takes to get into the clip that begins now.
func _fade_frames() -> float:
	var fade: float = fighter.pose.blend
	if fade < 1.0 and fighter.info().get("stun", false) and fighter.hit_age > 1:
		# A blow is felt at once. Without a new one he sinks from one pose into the next.
		return FOLD if fighter.state_frame <= 1 else STAGGER
	if fighter.move_id == "" or not fighter.info().get("move", false) or fade < 1.0:
		# Whoever turns round on the way has further to go.
		return maxf(fade, TURN) if fade >= 1.0 and fighter.facing != _facing_seen else fade
	var first := INF
	for h in fighter.move.get("hitboxes", []):
		if h.active[1] >= fighter.state_frame:
			first = minf(first, h.active[0])
	if fighter.move.has("throw"):
		first = minf(first, fighter.move.throw.frame)
	if first == INF:
		return minf(fade, NO_HIT)
	if first < fighter.state_frame:
		# It changes its look while it goes on hitting.
		return minf(fade, MIDWAY)
	return clampf((first - fighter.state_frame + 1.0) / READY_AT, 2.0, LONGEST)


## Follows the pose frame by frame.
func _play(begins: bool, fade: float, traded: bool) -> void:
	var pose = fighter.pose
	var moved: bool = pose.updated == fighter.world.frame
	_posed = begins or moved or traded
	replayed = false
	var by := _way_gone()
	if begins or traded:
		_clip_seen = pose.starts
		_playing = pose.clip
		if begins:
			_manners.set_style(fighter, _playing)
		_gait.begin(_playing, by)
		# A clip that holds one pose for every direction does not play up to where it stands.
		var step: float = pose.rate if moved and absf(pose.rate) < 3.0 else 0.0
		var from: float = maxf(pose.time - step, 0.0) * FRAME
		var to: float = pose.time * FRAME
		if Gait.sets_the_pace(_playing):
			from = _gait.time()
			to = from
		_flow.begin(_playing, from, to, fade if begins else maxf(_flow.frames_left(), TURN), fighter.grounded)
	if _posed:
		var on := moved or begins
		if on:
			_gait.go(by)
		if Gait.walks(_playing):
			_flow.show(_playing, _gait.time() if Gait.sets_the_pace(_playing) else pose.time * FRAME, on, _gait.feet())
		elif _playing in Gait.HOLDS and on:
			_flow.show(_playing, pose.time * FRAME, on, _gait.shifts(pose.time, pose.rate, by))
		else:
			_flow.show(_playing, pose.time * FRAME, on)
	_time_shown = pose.time


## How far he has come since the last frame, seen from the model. A platform that takes him along does not count.
func _way_gone() -> Vector3:
	var far: float = fighter.x - _last_x
	if fighter.grounded and fighter.surface >= 0:
		far -= fighter.world.surfaces[fighter.surface].get("dx", 0.0)
	return Basis(Vector3.UP, _model.rotation.y).inverse() * main.to_world(far, 0.0) * Vector3(_side, 1.0, _side)


## The way from his head to somebody else's, seen from the model, or null.
func _way_to(other):
	if other == null:
		return null
	var way: Vector3 = main.to_world(other.x, other.y + EYES) - bone("head").origin
	way.z = 0.0
	return Basis(Vector3.UP, _model.rotation.y).inverse() * (way * Vector3(_side, 1.0, 1.0))


## On which side of the model the camera is.
func _to_camera() -> float:
	return (Basis(Vector3.UP, _model.rotation.y).inverse() * Vector3.BACK).z


## Turns him toward the way he faces. hurry is how soon an attack that begins now has to be there.
func _turn_round(at_once: bool, frozen: bool, hurry: float) -> void:
	var goal := _goal_yaw()
	if at_once:
		_yaw = goal
		_turning = []
	elif fighter.facing != _facing_seen or hurry > 0.0 and not _turning.is_empty():
		var much := _yaw - goal
		_turning = [much, _yaw_speed, hurry if hurry > 0.0 else TURN, 0]
	_facing_seen = fighter.facing
	if _turning.is_empty() or frozen:
		return
	_turning[3] += 1
	var s: float = _turning[3] / _turning[2]
	_yaw = clampf(goal + _turning[0] * Flow.left(s) + _turning[1] * _turning[2] * Flow.push(s), deg_to_rad(-180.0 + TOWARD_CAMERA), deg_to_rad(-TOWARD_CAMERA))
	_yaw_speed = _yaw - _last_yaw
	if s >= 1.0:
		_turning = []
		_yaw_speed = 0.0


## The rules put him at a ledge or into somebody's hands from one frame to the next. On the screen he gets there
## quickly instead.
func _slide_there(changed: bool, frozen: bool) -> void:
	if changed and (fighter.state in PUT or _state_before in PUT) and fighter.pose.blend > 0:
		var here := Vector2(fighter.x, fighter.y)
		var was := Vector2(_last_x, _last_y) + _aside
		var off := was - here + Vector2(fighter.vx + fighter.kx, fighter.vy + fighter.ky)
		if off.length() > 1.0:
			_sliding = [off, 0]
			if absf(here.x - fighter.prev_x) >= 12.0 or absf(here.y - fighter.prev_y) >= 15.0:
				_last_aside = was - here
	if _sliding.is_empty():
		_aside = Vector2.ZERO
		return
	if not frozen:
		_sliding[1] += 1
	_aside = _sliding[0] * Flow.left(_sliding[1] / SLIDE)
	if _sliding[1] >= SLIDE:
		_sliding = []


## Where a bone is in the 3D world, for whatever hangs on it.
func bone(bone_name: String) -> Transform3D:
	var from := _drawn if _between else _skeleton
	return _drawn_from() * from.global_transform * from.get_bone_global_pose(from.find_bone(bone_name))


func _light_up() -> void:
	var glow := 0.0
	var tint := Color(0.75, 0.9, 1.0)
	if fighter.is_intangible():
		glow = 0.17 + 0.11 * sin(_time * 0.9)
	elif fighter.charge > 0:
		tint = Color(1.0, 0.85, 0.35)
		glow = 0.10 + 0.25 * fighter.charge / fighter.c.charge_max_frames * (0.6 + 0.4 * sin(_time * 0.8))
	elif fighter.move.get("rush", {}).has("aim_clip") and fighter.state_frame < fighter.move.rush.go_frame + fighter.move.rush.rush_frames:
		# Lit by his own fire.
		tint = Color(1.0, 0.42, 0.06)
		glow = 0.24 * clampf((fighter.state_frame - 8.0) / 30.0, 0.0, 1.0) * (0.75 + 0.25 * sin(_time * 1.1))
	elif blade_light and blade_light.power > 0.0:
		tint = Color(0.50, 0.16, 1.0)
		glow = 0.20 * blade_light.power * (0.7 + 0.3 * sin(_time * (0.9 if blade_light.power >= 1.0 else 0.45)))
	elif fighter.move.has("wind") or fighter.special.fully_wound():
		# Red with it, and he throbs as long as a full punch waits in his arm.
		tint = Color(1.0, 0.40, 0.10)
		glow = 0.13 * Steam.share_wound(fighter) * (0.55 + 0.45 * sin(_time * (0.22 if fighter.special.fully_wound() else 0.7)))
	elif fighter.enraged:
		# He boils, and not evenly.
		tint = Color(1.0, 0.20, 0.03)
		glow = 0.075 + 0.045 * sin(_time * 0.17)
	_overlay.albedo_color = Color(tint, glow)
	for m in _meshes:
		m.material_overlay = _overlay if glow > 0.0 else null
	_shield.visible = fighter.info().get("shield", false)
	_shield_flash = 1.0 if fighter.hitlag > 0 else maxf(_shield_flash - 0.12, 0.0)
	_shield.mesh.material.set_shader_parameter("flash", _shield_flash if fighter.state == "shield_stun" else 0.0)
	var worn: float = 1.0 - clampf(fighter.shield_hp / fighter.c.shield_max, 0.0, 1.0)
	_shield.mesh.material.set_shader_parameter("tint", SHIELD_FULL.lerp(SHIELD_WORN, worn * worn * (3.0 - 2.0 * worn)))


func _react(state: String) -> void:
	match state:
		"jump", "air_jump":
			_squash_goal = 1.15
		"landing", "landing_special", "landing_attack", "knockdown", "tech":
			_squash_goal = _manners.squash() if state.begins_with("landing") else 0.82
		"jumpsquat":
			_squash_goal = 0.90
		"hurt_ground", "hurt_air", "launched", "shield_stun", "held_hit":
			_squash_goal = 1.0


## Facing right is slightly toward the camera from the right, and the same for
## left, so a turn always swings past the camera and never shows the back.
func _goal_yaw() -> float:
	return deg_to_rad(-TOWARD_CAMERA if fighter.facing > 0 else -180.0 + TOWARD_CAMERA)


## His chest faces the camera both ways: the mirror image takes over as he turns past the camera. The model
## stays where it is at that moment, so ears and scarf swing right through it.
## Left and right trade places with that, so he starts from the mirror image of the pose he was in. Returns true then.
func _choose_side(jumped := false) -> bool:
	if not fighter.character.get("mirrored", false):
		return false
	var side := -1.0 if _yaw < -PI / 2.0 else 1.0
	if absf(_yaw + PI / 2.0) < 0.0001:
		# Right in the middle he is still who he was, whichever way he turns.
		side = _side
	var x: float = position.x
	var traded := side != _side
	if traded:
		_shift += (_side - side) * x
		_side = side
		_flow.trade_sides()
		_frames.clear()
	if jumped:
		_shift = 0.0
	elif absf(_side * x + _shift) > ROAM:
		_shift = 0.0
		if _cloth:
			_cloth.reset()
	return traded


## From where the model moves about to where it is drawn.
func _drawn_from() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(_side, 1.0, 1.0)), Vector3(-_side * _shift, 0.0, 0.0))


## share is how far the picture is from the last frame to this one.
func _place(share := 1.0) -> void:
	# Nobody sees a vanishing act on its way.
	_model.visible = not fighter.special.flying() and fighter.state != "gone"
	var p: Vector2 = main.draw_position(fighter) + _last_aside.lerp(_aside, share)
	if not fighter.thrown_from.is_empty():
		p = Vector2(fighter.thrown_from.x, fighter.thrown_from.y)
	position = main.to_world(p.x + _shake, p.y)
	var yaw := lerpf(_last_yaw, _yaw, share)
	_model.rotation.y = yaw if _side > 0.0 else -PI - yaw
	_model.position.x = _side * position.x + _shift - position.x
	var tall := lerpf(_last_squash, _squash, share)
	var wide := 1.0 / sqrt(tall)
	_model.scale = Vector3(wide, tall, wide)
	if fighter.character.get("mirrored", false):
		var drawn := _drawn_from() * _skeleton.global_transform
		for m in _meshes:
			m.global_transform = drawn
	_shield.scale = Vector3.ONE * fighter.shield_radius() * main.world_scale()
	var middle: Vector2 = fighter.shield_at() - Vector2(fighter.x, fighter.y)
	_shield.position = Vector3(middle.x, middle.y, 0) * main.world_scale()


## The simulation is flat, so somebody who is whirled round by the collar would go right through whoever has him.
## Here he goes round behind them and past in front, wherever the hand is.
func _swing_round(share: float) -> void:
	var by: int = fighter.held_by
	if fighter.state == "thrown" and by >= 0 and by < main.fighter_views.size() and main.world.fighters[by].move.get("throw", {}).get("victim_clip", "").begins_with("swung"):
		var other = main.fighter_views[by]
		other._place(share)
		other._draw_bones(share)
		_deep = other.bone("hand.L").origin.z - bone("chest").origin.z
	else:
		_deep *= 0.8
	if absf(_deep) > 0.001:
		position.z += _deep


func _process(_delta: float) -> void:
	var share := clampf(main.frame_share(), 0.0, 1.0)
	_place(share)
	_draw_bones(share)
	_swing_round(share)
	_between = true
	if _claw_light:
		_claw_light.position = _drawn.get_bone_global_pose(_drawn.find_bone("hand.R")) * Vector3(0, 0.25, 0)
