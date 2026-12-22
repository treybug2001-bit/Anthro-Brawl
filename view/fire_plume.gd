extends Node3D
## The fire that bursts in from the blast line where a fighter was knocked out.
## Moves once per simulation frame, so it freezes and steps with everything else.

const LIFE := 58
const LENGTH := 140.0
const WIDTH := 92.0
## The root starts this far outside the line, off screen, so the fire seems to come from nowhere.
const OUTSIDE := 27.0
const EMBERS := 70

var age := 0
var _fire := ShaderMaterial.new()
var _sparks := ShaderMaterial.new()

static var _ember_mesh: ArrayMesh


## at is on the blast line, inward is the way the fire shoots. scale_ turns game units into 3D ones.
func start(at: Vector3, inward: Vector2, scale_: float, seed_: float) -> void:
	position = at
	rotation.z = inward.angle() - PI * 0.5
	_fire.shader = preload("res://view/fire_plume.gdshader")
	_sparks.shader = preload("res://view/embers.gdshader")
	# Which way is up, seen from the jet: sideways for one that shoots across the screen.
	var up := Vector2.UP.rotated(rotation.z) * Vector2(1.0, -1.0)
	_fire.set_shader_parameter("rise", up.x)
	_fire.set_shader_parameter("seed", seed_)
	_sparks.set_shader_parameter("up", up)
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDTH, LENGTH) * scale_
	quad.center_offset = Vector3(0.0, (LENGTH * 0.5 - OUTSIDE) * scale_, 0.0)
	_add(quad, _fire, 1.2)
	if _ember_mesh == null:
		_ember_mesh = _make_embers()
	_add(_ember_mesh, _sparks, 1.4).scale = Vector3.ONE * LENGTH * scale_
	_show_age()


func tick() -> void:
	age += 1
	_show_age()


func _show_age() -> void:
	for mat in [_fire, _sparks]:
		mat.set_shader_parameter("age", float(age) / LIFE)


func _add(mesh: Mesh, mat: Material, depth: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position.z = depth
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shaders move the points, so keep the engine from hiding them by their resting place.
	node.extra_cull_margin = 30.0
	add_child(node)
	return node


static func _make_embers() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in EMBERS:
		st.set_color(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		for p in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			st.set_uv(Vector2(p[0], p[1]) * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(p[0], p[1], 0))
	return st.commit()
