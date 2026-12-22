extends MeshInstance3D
## The smoke a vanishing act leaves behind. Moves once per simulation frame, so it freezes
## and steps with everything else.

var age := 0
var life := 36
var _mat := ShaderMaterial.new()


## radius is how far the blast reaches, in the units of the 3D world.
func start(at: Vector3, radius: float, frames: int, flash: float, seed_: float) -> void:
	life = frames
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.5
	mesh = quad
	_mat.shader = preload("res://view/smoke_puff.gdshader")
	_mat.set_shader_parameter("seed", seed_)
	_mat.set_shader_parameter("flash", flash)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = at


## Other colours than violet, from its shadow side to its bright side.
func tint(dark: Color, middle: Color, bright: Color) -> void:
	for pair in [["dark", dark], ["middle", middle], ["bright", bright]]:
		var c: Color = pair[1].srgb_to_linear()
		_mat.set_shader_parameter(pair[0], Vector3(c.r, c.g, c.b))


func tick() -> void:
	age += 1
	_mat.set_shader_parameter("age", float(age) / life)
