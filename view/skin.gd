extends RefCounted
## Dresses a fighter's model in its painted skin. Everything on him is matte. Only metal keeps a dull shine.

const FighterShader := preload("res://view/fighter.gdshader")
const EyeShader := preload("res://view/eye.gdshader")
const Colors := preload("res://view/colors.gd")
## [roughness, how much of a metal, highlights], by the name of the material. The rest has no highlights at all.
const SHEEN := {
	"Metal": [0.62, 0.35, 0.35], "Gold": [0.60, 0.40, 0.35], "Steel": [0.50, 0.45, 0.45],
	"Glass": [0.80, 0.0, 0.10], "Lens": [0.80, 0.0, 0.10],
}
const RELIEF := 0.010
## Lit from inside.
const GLOW := {"Claw": Color(0.42, 0.08, 1.0)}
## Not lost in the shade of a mouth.
const OWN_LIGHT := {"Tooth": 0.22}

## {path of a skin: {material name: weak reference}}. All models in the same colours share their materials, but for the
## eyes. They go when the last model does, and the big picture with them: twenty of those are too many to keep.
static var _made := {}


## Returns the material of his eyes, which belongs to this model alone.
static func dress(model: Node3D, id: String, color := 0) -> ShaderMaterial:
	var eye := ShaderMaterial.new()
	eye.shader = EyeShader
	wear(model, id, color, eye)
	return eye


## Puts on another set of colours. eye is what dress() has returned for this model.
static func wear(model: Node3D, id: String, color: int, eye: ShaderMaterial) -> void:
	var look := Colors.eyes(id, color)
	eye.set_shader_parameter("iris", Color(look.get("iris", "#7a4a1c")))
	eye.set_shader_parameter("white", Color(look.get("white", "#f5f2e8")))
	eye.set_shader_parameter("iris_size", look.get("iris_size", 0.62))
	for m in model.find_children("*", "MeshInstance3D"):
		for i in m.mesh.get_surface_count():
			var was: Material = m.mesh.surface_get_material(i)
			var kind: String = was.resource_name if was else ""
			m.set_surface_override_material(i, eye if kind == "Eye" else _material(id, color, kind))


static func _material(id: String, color: int, kind: String) -> ShaderMaterial:
	var skin := Colors.skin(id, color)
	var all: Dictionary = _made.get_or_add(skin, {})
	var there = all[kind].get_ref() if all.has(kind) else null
	if there:
		return there
	var mat := ShaderMaterial.new()
	mat.shader = FighterShader
	mat.set_shader_parameter("skin", load(skin))
	mat.set_shader_parameter("relief", load("res://models/%s_relief.png" % id))
	mat.set_shader_parameter("height", RELIEF)
	var sheen: Array = SHEEN.get(kind, [1.0, 0.0, 0.0])
	mat.set_shader_parameter("rough", sheen[0])
	mat.set_shader_parameter("metal", sheen[1])
	mat.set_shader_parameter("shine", sheen[2])
	if GLOW.has(kind):
		mat.set_shader_parameter("glow", GLOW[kind])
	mat.set_shader_parameter("own_light", OWN_LIGHT.get(kind, 0.0))
	all[kind] = weakref(mat)
	return mat
