extends SceneTree
## Takes the pictures for the NWAH Launcher, .launcher/launcher-hero.png and launcher-icon.png, and the game's own icon,
## icon.png. All of them show the real models on the real stage. Run it when the fighters look different:
##   Godot --path . --resolution 1920x1080 --script res://art/launcher_art.gd

const Wear := preload("res://view/skin.gd")
const Face := preload("res://view/face.gd")

## Each fighter: clip, frame, where he stands, how far he turns away from facing right, his mood, and a bend in his tail.
const HERO := {
	"stage": "rooftop", "from": Vector3(0.4, 0.62, 7.6), "to": Vector3(0.1, 1.62, 0.0), "fov": 34.0,
	"logo": Rect2(0.372, 0.005, 0.29, 0.29),
	"cast": {
		"flak": ["fsmash", 16, Vector3(0.25, 0.0, 3.0), -62.0, "roar"],
		"halvard": ["dash_attack", 14, Vector3(2.45, 0.0, 1.9), 196.0, "strike", Vector3(0, 0, 1)],
		"talon": ["nspecial", 62, Vector3(-1.15, 0.0, 0.8), -52.0, "roar"],
		"yuzu": ["fair", 8, Vector3(2.12, 1.62, 0.6), 208.0, "strike"],
		"bruno": ["antic", 50, Vector3(-2.62, 0.0, 1.2), -55.0, "roar"],
		"trotter": ["fsmash", 16, Vector3(-1.52, 1.80, 2.1), -36.0, "roar"],
	},
}
const ICON := {
	"stage": "rooftop", "from": Vector3(0.75, 0.75, 6.2), "to": Vector3(0.75, 1.12, 0.0), "fov": 24.0,
	"logo": Rect2(0.0, 0.535, 0.47, 0.47),
	"cast": {
		"flak": ["fsmash", 16, Vector3(0.15, 0.0, 2.6), -58.0, "roar"],
		"halvard": ["dash_attack", 14, Vector3(1.6, 0.0, 2.0), 200.0, "strike", Vector3(0, 0, 1)],
	},
}
## The game's own icon: only his head.
const BADGE := {
	"stage": "rooftop", "head": Vector3(0.03, 0.14, 4.2), "fov": 13.5,
	"cast": {"flak": ["", 0, Vector3(1.0, 0.0, 2.6), -66.0, "focus"]},
}

var main
var _camera := Camera3D.new()
var _cast: Array = []


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	root.scaling_3d_scale = 2.0
	root.msaa_3d = Viewport.MSAA_4X
	root.add_child(_camera)
	_take.call_deferred()


func _take() -> void:
	main.menus.close()
	for layer in main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	await _shoot(HERO, Vector2i(1920, 1080), "res://.launcher/launcher-hero.png")
	await _shoot(ICON, Vector2i(640, 360), "res://.launcher/launcher-icon.png")
	await _shoot(BADGE, Vector2i(256, 256), "res://icon.png")
	quit()


func _shoot(what: Dictionary, size: Vector2i, path: String) -> void:
	main.show_stage(what.stage)
	for model in _cast:
		model.free()
	_cast.clear()
	for id in what.cast:
		_pose(id, what.cast[id])
	await _frames(40)
	_camera.fov = what.fov
	if what.has("head"):
		var skeleton: Skeleton3D = _cast[0].find_children("*", "Skeleton3D")[0]
		skeleton.force_update_all_bone_transforms()
		var head: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
		_camera.look_at_from_position(head + what.head, head + what.head * Vector3(1, 1, 0))
	else:
		_camera.look_at_from_position(what.from, what.to)
	_camera.make_current()
	await _frames(5)
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	if size.x == size.y:
		var tall := picture.get_height()
		picture = picture.get_region(Rect2i((picture.get_width() - tall) / 2, 0, tall, tall))
	if picture.get_size() != size:
		picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if what.has("logo"):
		# Its place as a part of the picture. It has the same shape, 16 to 9.
		var logo: Image = load("res://view/logo/logo.png").get_image()
		logo.clear_mipmaps()
		logo.convert(Image.FORMAT_RGBA8)
		logo.resize(roundi(what.logo.size.x * size.x), roundi(what.logo.size.y * size.y), Image.INTERPOLATE_LANCZOS)
		picture.convert(Image.FORMAT_RGBA8)
		picture.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), Vector2i(what.logo.position * Vector2(size)))
		picture.convert(Image.FORMAT_RGB8)
	picture.save_png(path)
	print(path, " ", size)


func _pose(id: String, how: Array) -> void:
	var model: Node3D = load("res://models/%s.glb" % id).instantiate()
	root.add_child(model)
	model.position = how[2]
	model.rotation_degrees.y = how[3]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer")[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if player.has_animation(how[0]):
		player.play(how[0])
		player.seek(how[1] / 60.0, true)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
	if how.size() > 5:
		# Tails only swing in a match. Here they are bent by hand, or they stick through a leg.
		var tail := skeleton.find_bone("tail1")
		skeleton.set_bone_pose_rotation(tail, skeleton.get_bone_pose_rotation(tail) * Quaternion.from_euler(how[5]))
	var face = Face.new(skeleton, id, Wear.dress(model, id))
	face.put_on(how[4])
	model.set_meta("face", face)
	_cast.append(model)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
