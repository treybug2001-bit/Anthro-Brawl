extends Node
## Pictures of the fighters, taken of the real models: one of each head for the menus and the stocks,
## and big live ones for the fighter select and the results. Each has a small world of its own.

const HEAD_SIZE := Vector2i(160, 160)
const BODY_SIZE := Vector2i(560, 620)
## Played once when a fighter is picked, and when he has won.
const SHOW := {"flak": "uspecial", "halvard": "nspecial_cut", "talon": "usmash", "yuzu": "fsmash"}

var main
## {fighter id: texture}
var heads := {}
## The live pictures: [{view, holder, camera, player, id}]
var _live: Array = []


func _ready() -> void:
	for id in main.data.settings.roster:
		var set_ := _studio(HEAD_SIZE)
		_put(set_, id)
		_frame_head(set_)
		set_.view.render_target_update_mode = SubViewport.UPDATE_ONCE
		heads[id] = set_.view.get_texture()
	for i in 2:
		var set_ := _studio(BODY_SIZE)
		set_.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_.camera.fov = 26.0
		set_.camera.position = Vector3(0.0, 0.92, 4.7)
		_live.append(set_)


func _studio(size: Vector2i) -> Dictionary:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.82)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	var room := WorldEnvironment.new()
	room.environment = env
	view.add_child(room)
	for l in [[Vector3(-38, 28, 0), Color(1.0, 0.94, 0.86), 2.0], [Vector3(-18, 200, 0), Color(1.0, 0.70, 0.45), 2.0]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = l[0]
		light.light_color = l[1]
		light.light_energy = l[2]
		view.add_child(light)
	var camera := Camera3D.new()
	view.add_child(camera)
	var holder := Node3D.new()
	view.add_child(holder)
	return {"view": view, "holder": holder, "camera": camera, "player": null, "id": ""}


func _put(set_: Dictionary, id: String) -> void:
	for child in set_.holder.get_children():
		child.queue_free()
	var model: Node3D = load("res://models/%s.glb" % id).instantiate()
	model.rotation_degrees.y = -62.0
	set_.holder.add_child(model)
	set_.player = model.find_children("*", "AnimationPlayer")[0]
	set_.id = id
	var idle: Animation = set_.player.get_animation("idle")
	idle.loop_mode = Animation.LOOP_LINEAR
	set_.player.play("idle")
	set_.player.advance(0.0)


## Close up on the face, wherever the pose has it.
func _frame_head(set_: Dictionary) -> void:
	var skeleton: Skeleton3D = set_.holder.find_children("*", "Skeleton3D", true, false)[0]
	skeleton.force_update_all_bone_transforms()
	var head := skeleton.find_bone("head")
	var at: Vector3 = skeleton.get_parent().transform * skeleton.get_bone_global_pose(head).origin
	at = set_.holder.get_child(0).transform * at
	set_.camera.fov = 24.0
	set_.camera.position = at + Vector3(0.04, 0.16, 1.75)


## Puts a fighter in one of the big pictures, seen from the left or the right, and returns it.
func live(slot: int, id: String) -> Texture2D:
	var set_: Dictionary = _live[slot]
	if set_.id != id:
		_put(set_, id)
	set_.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return set_.view.get_texture()


## Shows off once, then goes back to standing.
func show_off(slot: int) -> void:
	var set_: Dictionary = _live[slot]
	if set_.player and set_.player.has_animation(SHOW.get(set_.id, "")):
		set_.player.play(SHOW[set_.id], 0.08)
		set_.player.queue("idle")


## Nobody is looking at the big pictures any more.
func rest() -> void:
	for set_ in _live:
		set_.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
