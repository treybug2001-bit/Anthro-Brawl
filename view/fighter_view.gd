extends Node3D
## Shows one fighter as a 3D model made in Blender. It reads the fighter and
## never writes to it. Which clip plays, and how fast, comes from the fighter's
## pose. Cloth swings here, one step per simulation frame, so pausing, frame
## advance and hitlag freeze it too.

const ShieldShader := preload("res://view/shield.gdshader")
const SwingTrail := preload("res://view/swing_trail.gd")
const BladeLight := preload("res://view/blade_light.gd")
const Wear := preload("res://view/skin.gd")
const Face := preload("res://view/face.gd")
const FRAME := 1.0 / 60.0
## The model turns this far toward the camera, so faces stay visible.
const TOWARD_CAMERA := 27.0
const LOOPS := ["idle", "walk", "run", "crouch", "fall", "fast_fall", "helpless", "shield", "teeter", "ledge_hang", "tumble", "down", "dizzy", "hold", "held", "carry_stand", "carry_walk", "carry_fall", "carried"]
## The shield goes from the first colour to the second as it wears down.
const SHIELD_FULL := Color(0.35, 0.68, 1.0)
const SHIELD_WORN := Color(1.0, 0.24, 0.16)
## A mirrored fighter who has gone this far without a knockout starts over from the middle, in metres.
const ROAM := 300.0
## How far a hit character shakes during hitlag, in game units.
const SHAKE := 0.7
## Loose parts that swing: [first bone, last bone, stiffness, drag, gravity, radius]
const CLOTH := [
	["scarf1", "scarf3", 0.9, 0.30, 0.6, 0.03],
	["ear1.L", "ear2.L", 1.1, 0.25, 0.7, 0.03],
	["ear1.R", "ear2.R", 1.1, 0.25, 0.7, 0.03],
	["coat1", "coat2", 1.6, 0.40, 0.8, 0.03],
	["tail1", "tail3", 2.4, 0.35, 0.3, 0.03],
	["tail1", "tail2", 3.0, 0.40, 0.3, 0.03],
	["band1.L", "band3.L", 1.0, 0.30, 0.5, 0.03],
	["band1.R", "band3.R", 1.0, 0.30, 0.5, 0.03],
]

var main
var fighter
## Which of his sets he wears, see view/colors.gd. Set before he comes in.
var color := 0

var _model: Node3D
var _player: AnimationPlayer
var _library: AnimationLibrary
var _skeleton: Skeleton3D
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
var _yaw := 0.0
## 1, or -1 while he is drawn as his own mirror image. The model itself is never flipped, as the cloth cannot
## swing in a flipped world. It moves about as if he faced right, at _side * x + _shift, and only what is
## drawn of it is flipped and put where he really is.
var _side := 1.0
var _shift := 0.0
var _squash := 1.0
var _shake := 0.0
var _time := 0
var _state_seen := -1
var _state_name := ""
var _clip_seen := -1
## Frames have been played again, online. The clip may stand somewhere else now.
var replayed := false
var _playing := ""
var _last_x := 0.0
var _last_y := 0.0


func _ready() -> void:
	_model = load("res://models/%s.glb" % fighter.character.id).instantiate()
	add_child(_model)
	_player = _model.find_children("*", "AnimationPlayer")[0]
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_skeleton = _model.find_children("*", "Skeleton3D")[0]
	_library = _player.get_animation_library("")
	for clip in LOOPS:
		# Only fighters who can grab have a hold.
		if _library.has_animation(clip):
			_library.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_add_cloth()
	_dress_materials()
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
	_trail.top_level = true
	add_child(_trail)
	if fighter.character.has("blade"):
		blade_light = BladeLight.new()
		blade_light.main = main
		blade_light.fighter = fighter
		blade_light.holder = self
		blade_light.top_level = true
		add_child(blade_light)
	_yaw = _goal_yaw()
	_choose_side()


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
	for i in chains.size():
		var c: Array = chains[i]
		_cloth.set_root_bone_name(i, c[0])
		_cloth.set_end_bone_name(i, c[1])
		_cloth.set_extend_end_bone(i, true)
		_cloth.set_end_bone_length(i, 0.12)
		_cloth.set_stiffness(i, c[2])
		_cloth.set_drag(i, c[3])
		_cloth.set_gravity(i, c[4])
		_cloth.set_radius(i, c[5])


## Claws of light shine on the fist that wears them.
func _light_claws() -> void:
	if not fighter.character.poses.index.has("claw.R"):
		return
	_claw_light = OmniLight3D.new()
	_claw_light.light_color = Color(0.90, 0.22, 0.95)
	_claw_light.light_energy = 0.8
	_claw_light.omni_range = 0.75
	_skeleton.add_child(_claw_light)


func _dress_materials() -> void:
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(0.75, 0.9, 1.0, 0.0)
	_meshes = _model.find_children("*", "MeshInstance3D")
	var id: String = fighter.character.id
	face = Face.new(_skeleton, id, Wear.dress(_model, id, color), fighter.index)


## One simulation frame has passed.
func tick() -> void:
	_time += 1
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
	if held_pose:
		# A throw has let go: the victim keeps its last pose until it flies off.
		_player.seek(fighter.thrown_from.time * FRAME, true)
		_posed = true
	else:
		_play()
	_trail.tick()

	if held_pose:
		changed = false
	elif not frozen:
		_yaw = lerpf(_yaw, _goal_yaw(), 0.55 if fighter.state in ["dash", "ledge_catch", "attack", "air_attack"] else 0.34)
		_squash = lerpf(_squash, 1.0, 0.24)
	# An attack that turns around does so at once, like its hitboxes.
	if changed and (fighter.state in ["attack", "wall_tech", "wall_tech_jump"] or fighter.world.data.states[fighter.state].get("stun", false)) or (_pose_was_held and not held_pose):
		_yaw = _goal_yaw()
	_pose_was_held = held_pose
	# A respawn is a teleport, not a swing.
	var jumped: bool = Vector2(fighter.x - _last_x, fighter.y - _last_y).length() > 25.0
	_choose_side(jumped)
	_place()

	if _cloth and jumped:
		_cloth.reset()
	_last_x = fighter.x
	_last_y = fighter.y
	_make_a_face()
	if not frozen:
		_skeleton.advance(FRAME)
	if _claw_light:
		_claw_light.position = _skeleton.get_bone_global_pose(_skeleton.find_bone("hand.R")) * Vector3(0, 0.25, 0)
	if blade_light:
		blade_light.tick()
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
	replayed = true
	_player.stop()
	_playing = ""
	_state_seen = -1
	_squash = 1.0
	_shield_flash = 0.0
	_pose_was_held = false
	_face_was_held = false
	_yaw = _goal_yaw()
	_trail.forget()
	if _cloth:
		_cloth.reset()


## The clip has just put every bone in its place, so the face comes after it. He keeps an eye on the closest one.
func _make_a_face() -> void:
	var feeling: Array = face.feel(fighter)
	var other = _opponent()
	if other:
		var head := bone("head")
		var there: Vector3 = main.to_world(other.x, other.y + 11.0)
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


## Follows the pose frame by frame, blending when a new clip starts.
func _play() -> void:
	var pose = fighter.pose
	var other: bool = pose.starts != _clip_seen or pose.clip != _playing.trim_suffix("_twin")
	_posed = other or pose.updated == fighter.world.frame
	if replayed and not other:
		_player.seek(maxf(pose.time - (pose.rate if pose.updated == fighter.world.frame else 0.0), 0.0) * FRAME)
	replayed = false
	if other:
		_clip_seen = pose.starts
		var clip: String = pose.clip
		if clip == _playing:
			# A clip cannot blend with itself, so it restarts as its twin.
			clip += "_twin"
			if not _library.has_animation(clip):
				_library.add_animation(clip, _library.get_animation(pose.clip).duplicate())
		_playing = clip
		_player.play(clip, pose.blend * FRAME)
		# A clip taken up halfway starts one frame early, or the one it fades out of would race ahead by as much.
		var pace: float = minf(pose.rate, 1.0)
		_player.seek(maxf(pose.time - pace, 0.0) * FRAME)
		_player.speed_scale = pace
		_player.advance(FRAME)
	elif pose.updated == fighter.world.frame:
		if absf(pose.rate) < 1.0 and pose.time >= 1.0:
			# Fading over runs on the player's clock too. A pose that stands still would never finish it,
			# so the clip steps back a frame and forward again.
			_player.seek((pose.time - 1.0) * FRAME)
			_player.speed_scale = 1.0
		else:
			_player.speed_scale = pose.rate
		_player.advance(FRAME)


## Where a bone is in the 3D world, for whatever hangs on it.
func bone(bone_name: String) -> Transform3D:
	return _drawn_from() * _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone_name))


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
			_squash = 1.10
		"landing", "landing_special", "landing_attack", "knockdown", "tech":
			_squash = 0.88
		"jumpsquat":
			_squash = 0.93
		"hurt_ground", "hurt_air", "launched", "shield_stun", "held_hit":
			_squash = 1.0


## Facing right is slightly toward the camera from the right, and the same for
## left, so a turn always swings past the camera and never shows the back.
func _goal_yaw() -> float:
	return deg_to_rad(-TOWARD_CAMERA if fighter.facing > 0 else -180.0 + TOWARD_CAMERA)


## His chest faces the camera both ways: the mirror image takes over as he turns past the camera. The model
## stays where it is at that moment, so ears and scarf swing right through it.
func _choose_side(jumped := false) -> void:
	if not fighter.character.get("mirrored", false):
		return
	var side := -1.0 if _yaw < -PI / 2.0 else 1.0
	var x: float = position.x
	if side != _side:
		_shift += (_side - side) * x
		_side = side
	if jumped:
		_shift = 0.0
	elif absf(_side * x + _shift) > ROAM:
		_shift = 0.0
		if _cloth:
			_cloth.reset()


## From where the model moves about to where it is drawn.
func _drawn_from() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(_side, 1.0, 1.0)), Vector3(-_side * _shift, 0.0, 0.0))


func _place() -> void:
	# Nobody sees a vanishing act on its way.
	_model.visible = not fighter.special.flying() and fighter.state != "gone"
	var p: Vector2 = main.draw_position(fighter)
	if not fighter.thrown_from.is_empty():
		p = Vector2(fighter.thrown_from.x, fighter.thrown_from.y)
	position = main.to_world(p.x + _shake, p.y)
	_model.rotation.y = _yaw if _side > 0.0 else -PI - _yaw
	_model.position.x = _side * position.x + _shift - position.x
	var wide := 1.0 / sqrt(_squash)
	_model.scale = Vector3(wide, _squash, wide)
	if fighter.character.get("mirrored", false):
		var drawn := _drawn_from() * _skeleton.global_transform
		for m in _meshes:
			m.global_transform = drawn
	_shield.scale = Vector3.ONE * fighter.shield_radius() * main.world_scale()
	var middle: Vector2 = fighter.shield_at() - Vector2(fighter.x, fighter.y)
	_shield.position = Vector3(middle.x, middle.y, 0) * main.world_scale()


func _process(_delta: float) -> void:
	_place()
