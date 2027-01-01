extends Node3D
## The 3D stage: its model from Blender, sky, clouds, water and lights. Purely visual: collision comes from
## the stage data, and platforms that move are put where the simulation has them.
## What a stage does not say in its "look" is as it is on the airstrip.

const Announcers := preload("res://view/announcers.gd")
const Audience := preload("res://view/audience.gd")
const Ropes := preload("res://view/ropes.gd")
const SkyShader := preload("res://view/sky.gdshader")
const CloudShader := preload("res://view/cloud_sea.gdshader")
const SteamShader := preload("res://view/steam.gdshader")
## Materials of the models that are drawn by a shader of their own.
const SHADERS := {
	"Water": preload("res://view/water.gdshader"),
	"Fall": preload("res://view/waterfall.gdshader"),
	"City": preload("res://view/city.gdshader"),
	"Pulse": preload("res://view/pulse.gdshader"),
	"Ray": preload("res://view/ray.gdshader"),
	"Screen": preload("res://view/big_screen.gdshader"),
	"Shown": preload("res://view/shown.gdshader"),
	"Placard": preload("res://view/audience.gdshader"),
}
## The layer that everything belonging to a fighter is on besides the usual one, so that a light can be for them alone.
const FIGHTERS := 2
## How far the cloud banks go on downward, so the camera never sees under them.
const CLOUD_DEPTH := 4.0
const LOOK := {
	"sky": {},
	"key": {"angle": [-58, 24], "color": [1.0, 0.93, 0.84], "energy": 1.9},
	"rim": {"angle": [-20, 205], "color": [1.0, 0.70, 0.45], "energy": 1.5},
	"ambient": 0.8, "exposure": 1.15, "saturation": 1.18, "contrast": 1.05, "glow": 0.4,
	# Far things fade into this colour, or not at all without it.
	"haze": {},
	# Banks of cloud: how far behind, how high, width, height, which clouds, how fast.
	"clouds": [[-9.0, -7.5, 60.0, 13.0, 1.0, 0.020], [-20.0, -8.0, 90.0, 20.0, 5.3, 0.012], [-42.0, -9.0, 160.0, 32.0, 9.1, 0.006], [5.5, -8.6, 34.0, 7.0, 3.7, 0.030]],
	"cloud_lit": [0.98, 0.82, 0.68], "cloud_shade": [0.35, 0.46, 0.54], "cloud_front": [0.80, 0.70, 0.62],
	# Steam that rises: across, how high, how far behind, size.
	"steam": [], "steam_color": [1.0, 1.0, 1.0],
	# Leaves in the wind: their colours.
	"leaves": [],
	# Red lights that blink on top of things: across, how high, how far behind, size.
	"beacons": [],
	# How bright the windows of the city are.
	"windows": 1.0,
	# Lamps that light a patch of it: [{at, to, color, energy, wide (degrees), soft, shadow}]
	"spots": [],
	# One more light for the fighters alone, where the stage itself is too dark to see them by.
	"fill": {},
	# Ropes that give way (view/ropes.gd), rows of people (view/audience.gd), and those who call the match (view/announcers.gd).
	"ropes": {}, "audience": {}, "announcers": {},
	# What platforms hang on: {platform, at: [across, up] from the middle of its top, to: [across, up, behind], thick, color}.
	"cables": [],
	# Wheels of the model, by the names of their nodes: {node, at: [across, up], frames for once round (below zero to the left), start_frame}.
	"turning": [],
}

var main

var _noise := NoiseTexture2D.new()
## Every stage that has been shown so far, whole. Only one of them is in the scene.
var _built := {}
## Models that are loaded in the background, and those that have arrived.
var _coming: Array = []
var _models := {}
var _shown := ""
var _key: DirectionalLight3D
var _env: Environment
var _look: Dictionary
var _beacons: Array = []
var _spots: Array = []


func _init() -> void:
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = 0.01
	source.fractal_octaves = 5
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.noise = source


## Starts to load these stages in the background, so that switching between them does not stall.
func prepare(ids: Array) -> void:
	for id in ids:
		if ResourceLoader.load_threaded_request(_path(id)) == OK:
			_coming.append(id)


static func _path(id: String) -> String:
	return "res://models/%s.glb" % id


## Waits for the model if it is still on its way.
func _model_of(id: String) -> PackedScene:
	if id in _coming:
		_coming.erase(id)
		_models[id] = ResourceLoader.load_threaded_get(_path(id))
	elif not _models.has(id):
		_models[id] = load(_path(id))
	return _models[id]


func _exit_tree() -> void:
	for id in _coming.duplicate():
		_model_of(id)
	for id in _built:
		if id != _shown:
			_built[id].root.free()
	_built.clear()


## Puts this stage up instead of the one before.
func show_stage(stage: Dictionary) -> void:
	if stage.id == _shown:
		return
	if _shown != "":
		remove_child(_built[_shown].root)
	_shown = stage.id
	if not _built.has(_shown):
		_built[_shown] = _build(stage)
	var b: Dictionary = _built[_shown]
	_key = b.key
	_env = b.env
	_look = b.look
	_beacons = b.beacons
	_spots = b.spots
	light_up()
	add_child(b.root)


## As much light and shadow as view/picture.gd allows.
func light_up() -> void:
	if _env:
		main.picture.dress(_env, _key)
		for i in _spots.size():
			_spots[i].shadow_enabled = _look.spots[i].get("shadow", false) and _key.shadow_enabled


func _build(stage: Dictionary) -> Dictionary:
	var look := LOOK.duplicate(true)
	look.merge(stage.get("look", {}), true)
	var root := Node3D.new()
	var model: Node3D = _model_of(stage.id).instantiate()
	root.add_child(model)
	# What has to know how loud the people are.
	var moved := []
	for mesh in model.find_children("*", "MeshInstance3D"):
		if ["StageFar", "StageCity", "StageRay"].any(func(far): return mesh.name.begins_with(far)):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var kind: String = mesh.mesh.surface_get_material(i).resource_name
			if SHADERS.has(kind):
				var mat := ShaderMaterial.new()
				mat.shader = SHADERS[kind]
				mat.set_shader_parameter("noise_tex", _noise)
				if kind == "City":
					mat.set_shader_parameter("light", look.windows)
				elif kind in ["Ray", "Screen", "Placard"]:
					mat.set_shader_parameter("held", 1.0)
					moved.append(mat)
				mesh.set_surface_override_material(i, mat)
	var env := _add_sky(root, look)
	var key := _add_light(root, look.key)
	key.shadow_blur = 1.2
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	# Light from behind, to lift outlines off the background.
	_add_light(root, look.rim)
	if not look.fill.is_empty():
		_add_light(root, look.fill)
	var spots := []
	for s in look.spots:
		spots.append(_add_spot(root, s))
	# Cloud banks at several depths, so they slide past each other as the camera moves.
	for c in look.clouds:
		_add_clouds(root, look, c)
	for s in look.steam:
		_add_steam(root, look, s)
	if not look.leaves.is_empty():
		_add_leaves(root, look)
	var beacons := []
	for b in look.beacons:
		beacons.append(_add_beacon(root, b))
	var lively := []
	if not look.ropes.is_empty():
		lively.append(Ropes.new())
		lively[-1].set_up(look.ropes)
	if not look.audience.is_empty():
		lively.append(Audience.new())
		lively[-1].set_up(model, look.audience, moved)
	if not look.announcers.is_empty():
		lively.append(Announcers.new())
		lively[-1].set_up(model, look.announcers, stage.solids[-1].top * 0.1)
	for node in lively:
		node.main = main
		root.add_child(node)
	var cables := []
	for c in look.cables:
		cables.append(_add_cable(root, c))
	var wheels := []
	for t in look.turning:
		for node in model.find_children(t.node + "*", "MeshInstance3D"):
			wheels.append([node, t])
	var movers := {}
	for i in stage.solids.size() + stage.platforms.size():
		var node := model.find_child("Platform%d" % i, true, false)
		if node:
			movers[i] = node
	return {"root": root, "key": key, "env": env, "look": look, "beacons": beacons, "spots": spots, "movers": movers, "lively": lively, "cables": cables, "wheels": wheels}


## One simulation frame has passed.
func tick() -> void:
	for node in _built[_shown].lively:
		node.tick()


## The match has jumped to another moment.
func forget() -> void:
	for node in _built[_shown].lively:
		if node is Ropes:
			node.clear()


static func _color(c: Array) -> Color:
	return Color(c[0], c[1], c[2])


## Shadows are sharpest when they reach no further than they have to.
func _process(_delta: float) -> void:
	for id in _coming.duplicate():
		if ResourceLoader.load_threaded_get_status(_path(id)) == ResourceLoader.THREAD_LOAD_LOADED:
			_model_of(id)
	_key.directional_shadow_max_distance = main.camera.position.z + 15.0
	if not _look.haze.is_empty():
		# Never over the fighters, however far the camera is.
		_env.fog_depth_begin = main.camera.position.z + _look.haze.begin
		_env.fog_depth_end = main.camera.position.z + _look.haze.end
	for b in _beacons:
		b.visible = fmod(Time.get_ticks_msec() * 0.001 + b.position.x * 0.13, 1.6) < 0.8
	_place_movers()


## Where the simulation has them, drawn as far between two frames as the fighters are.
func _place_movers() -> void:
	var movers: Dictionary = _built[_shown].movers
	var on: Array = main.world.data.stage.platforms
	for i in movers:
		var s: Dictionary = main.world.surfaces[main.world.surfaces.size() - on.size() + i]
		var back: float = 1.0 - main.frame_share()
		movers[i].position = main.to_world((s.left + s.right) * 0.5 - s.dx * back, s.y - s.dy * back)
	for c in _built[_shown].cables:
		var s: Dictionary = main.world.surfaces[main.world.surfaces.size() - on.size() + int(c[1].platform)]
		var back: float = 1.0 - main.frame_share()
		_stretch(c[0], main.to_world((s.left + s.right) * 0.5 - s.dx * back, s.y - s.dy * back) + Vector3(c[1].at[0], c[1].at[1], -c[1].to[2]), Vector3(c[1].to[0], c[1].to[1], -c[1].to[2]))
	var now: float = main.world.frame - 1.0 + main.frame_share()
	for w in _built[_shown].wheels:
		var middle := Vector3(w[1].at[0], w[1].at[1], 0.0)
		var turn := Basis(Vector3.BACK, -TAU * (now + w[1].get("start_frame", 0.0)) / w[1].frames)
		w[0].transform = Transform3D(turn, middle - turn * middle)


func _add_cable(root: Node3D, c: Dictionary) -> Array:
	var tube := CylinderMesh.new()
	tube.top_radius = c.thick
	tube.bottom_radius = c.thick
	tube.height = 1.0
	tube.radial_segments = 8
	tube.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _color(c.color)
	mat.roughness = 0.7
	tube.material = mat
	var node := MeshInstance3D.new()
	node.mesh = tube
	root.add_child(node)
	return [node, c]


static func _stretch(node: Node3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1.0, way.length(), 1.0)), (from + to) * 0.5)


func _add_sky(root: Node3D, look: Dictionary) -> Environment:
	var mat := ShaderMaterial.new()
	mat.shader = SkyShader
	mat.set_shader_parameter("noise_tex", _noise)
	for key in look.sky:
		var value = look.sky[key]
		if value is Array:
			value = Vector3(value[0], value[1], value[2]) if key == "sun_dir" else _color(value)
		mat.set_shader_parameter(key, value)
	var sky := Sky.new()
	sky.sky_material = mat
	# The clouds never stand still, so the light that comes from the sky is worked out over and over. Bit by bit and
	# small it looks the same, and saves a weak graphics card most of a frame.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = look.ambient
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = look.exposure
	env.ssao_radius = 0.5
	env.ssao_intensity = 2.0
	env.glow_intensity = look.glow
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.7
	env.adjustment_enabled = true
	env.adjustment_saturation = look.saturation
	env.adjustment_contrast = look.contrast
	if not look.haze.is_empty():
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = _color(look.haze.color)
		env.fog_density = look.haze.most
		env.fog_sky_affect = 0.0
		env.fog_depth_curve = 1.0
	var node := WorldEnvironment.new()
	node.environment = env
	root.add_child(node)
	return env


func _add_light(root: Node3D, how: Dictionary) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(how.angle[0], how.angle[1], 0)
	light.light_color = _color(how.color)
	light.light_energy = how.energy
	if how.get("only_fighters", false):
		light.light_cull_mask = FIGHTERS
	root.add_child(light)
	return light


func _add_spot(root: Node3D, how: Dictionary) -> SpotLight3D:
	var light := SpotLight3D.new()
	var at := Vector3(how.at[0], how.at[1], how.at[2])
	var to := Vector3(how.to[0], how.to[1], how.to[2])
	light.light_color = _color(how.color)
	light.light_energy = how.energy
	light.spot_range = at.distance_to(to) * 1.6
	# Hardly any weaker farther down: it stands for a whole row of lamps.
	light.spot_attenuation = 0.15
	light.spot_angle = how.wide
	light.spot_angle_attenuation = how.get("soft", 1.0)
	light.shadow_blur = 1.2
	root.add_child(light)
	light.look_at_from_position(at, to, Vector3.FORWARD)
	return light


func _quad(root: Node3D, size: Vector2, mat: Material, at: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = mat
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node


func _add_clouds(root: Node3D, look: Dictionary, c: Array) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = CloudShader
	mat.set_shader_parameter("noise_tex", _noise)
	mat.set_shader_parameter("seed", c[4])
	mat.set_shader_parameter("speed", c[5])
	mat.set_shader_parameter("deep", CLOUD_DEPTH)
	mat.set_shader_parameter("lit", _color(look.cloud_front if c[0] > 0.0 else look.cloud_lit))
	mat.set_shader_parameter("shade", _color(look.cloud_shade))
	_quad(root, Vector2(c[2], c[3] * CLOUD_DEPTH), mat, Vector3(0, c[1] - c[3] * (CLOUD_DEPTH - 1.0) * 0.5, c[0]))


func _add_steam(root: Node3D, look: Dictionary, s: Array) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SteamShader
	mat.set_shader_parameter("noise_tex", _noise)
	mat.set_shader_parameter("seed", s[0] * 1.7)
	mat.set_shader_parameter("color", _color(look.steam_color))
	_quad(root, Vector2(s[3], s[3]), mat, Vector3(s[0], s[1] + s[3] * 0.5, s[2]))


## A few leaves that sail past behind the fighters.
func _add_leaves(root: Node3D, look: Dictionary) -> void:
	var leaf := PlaneMesh.new()
	leaf.size = Vector2(0.13, 0.085)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	leaf.material = mat
	var p := CPUParticles3D.new()
	p.mesh = leaf
	p.amount = 34
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13.0, 1.5, 2.6)
	p.position = Vector3(6.0, 8.0, -5.0)
	p.direction = Vector3(-1, -0.4, 0)
	p.spread = 25.0
	p.gravity = Vector3(-0.05, -0.05, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.3
	p.angular_velocity_min = -140.0
	p.angular_velocity_max = 140.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array(range(look.leaves.size()).map(func(i): return float(i) / look.leaves.size()))
	colors.colors = PackedColorArray(look.leaves.map(_color))
	p.color_initial_ramp = colors
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)


func _add_beacon(root: Node3D, at: Array) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.16, 0.10) * 3.0
	var ball := SphereMesh.new()
	ball.radius = at[3]
	ball.height = at[3] * 2.0
	ball.material = mat
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.position = Vector3(at[0], at[1], at[2])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node
