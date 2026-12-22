extends Node3D
## The 3D stage: the airstrip model from Blender, sky, clouds and lights.
## Purely visual. Collision comes from the stage data file.

const SkyShader := preload("res://view/sky.gdshader")
const CloudShader := preload("res://view/cloud_sea.gdshader")
## How far the cloud banks go on downward, so the camera never sees under them.
const CLOUD_DEPTH := 4.0

var main


var _noise := NoiseTexture2D.new()
var _key: DirectionalLight3D


func _ready() -> void:
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = 0.01
	source.fractal_octaves = 5
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.noise = source
	add_child(load("res://models/%s.glb" % main.data.settings.stage).instantiate())
	_add_sky()
	_add_lights()
	# Cloud banks at several depths, so they slide past each other as the camera moves.
	for c in [[-9.0, -7.5, 60.0, 13.0, 1.0, 0.020], [-20.0, -8.0, 90.0, 20.0, 5.3, 0.012], [-42.0, -9.0, 160.0, 32.0, 9.1, 0.006], [5.5, -8.6, 34.0, 7.0, 3.7, 0.030]]:
		_add_clouds(c[0], c[1], Vector2(c[2], c[3]), c[4], c[5])


func _add_sky() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SkyShader
	mat.set_shader_parameter("noise_tex", _noise)
	var sky := Sky.new()
	sky.sky_material = mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.7
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.05
	var node := WorldEnvironment.new()
	node.environment = env
	add_child(node)


## Shadows are sharpest when they reach no further than they have to.
func _process(_delta: float) -> void:
	_key.directional_shadow_max_distance = main.camera.position.z + 15.0


func _add_lights() -> void:
	# Key light from high in front, so shadows land close under the feet.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, 24, 0)
	key.light_color = Color(1.0, 0.93, 0.84)
	key.light_energy = 1.9
	key.shadow_enabled = true
	key.shadow_blur = 1.2
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(key)
	_key = key
	# Warm light from the low sun behind, to lift outlines off the background.
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 205, 0)
	rim.light_color = Color(1.0, 0.70, 0.45)
	rim.light_energy = 1.5
	add_child(rim)


func _add_clouds(z: float, y: float, size: Vector2, shader_seed: float, speed: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = CloudShader
	mat.set_shader_parameter("noise_tex", _noise)
	mat.set_shader_parameter("seed", shader_seed)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("deep", CLOUD_DEPTH)
	if z > 0.0:
		mat.set_shader_parameter("lit", Color(0.80, 0.70, 0.62))
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y * CLOUD_DEPTH)
	quad.material = mat
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = Vector3(0, y - size.y * (CLOUD_DEPTH - 1.0) * 0.5, z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
