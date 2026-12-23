extends RefCounted
## Dresses a fighter's model in its painted skin. Everything on him is matte. Only metal keeps a dull shine.

const FighterShader := preload("res://view/fighter.gdshader")
const EyeShader := preload("res://view/eye.gdshader")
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

## {fighter id: {material name: material}}. All models of a fighter share them, but for the eyes.
static var _made := {}


## Returns the material of his eyes, which belongs to this model alone.
static func dress(model: Node3D, id: String, look: Dictionary) -> ShaderMaterial:
	if not _made.has(id):
		_made[id] = {}
	var eye := ShaderMaterial.new()
	eye.shader = EyeShader
	eye.set_shader_parameter("iris", Color(look.get("iris", "#7a4a1c")))
	eye.set_shader_parameter("white", Color(look.get("white", "#f5f2e8")))
	eye.set_shader_parameter("iris_size", look.get("iris_size", 0.62))
	for m in model.find_children("*", "MeshInstance3D"):
		for i in m.mesh.get_surface_count():
			var was: Material = m.mesh.surface_get_material(i)
			var kind: String = was.resource_name if was else ""
			m.set_surface_override_material(i, eye if kind == "Eye" else _material(id, kind))
	return eye


static func _material(id: String, kind: String) -> ShaderMaterial:
	if _made[id].has(kind):
		return _made[id][kind]
	var mat := ShaderMaterial.new()
	mat.shader = FighterShader
	mat.set_shader_parameter("skin", load("res://models/%s_skin.png" % id))
	mat.set_shader_parameter("relief", load("res://models/%s_relief.png" % id))
	mat.set_shader_parameter("height", RELIEF)
	var sheen: Array = SHEEN.get(kind, [1.0, 0.0, 0.0])
	mat.set_shader_parameter("rough", sheen[0])
	mat.set_shader_parameter("metal", sheen[1])
	mat.set_shader_parameter("shine", sheen[2])
	if GLOW.has(kind):
		mat.set_shader_parameter("glow", GLOW[kind])
	mat.set_shader_parameter("own_light", OWN_LIGHT.get(kind, 0.0))
	_made[id][kind] = mat
	return mat


## The same clothes in other colours, for the second of two equal fighters.
static func recolor(model: Node3D, tint: Color) -> void:
	for m in model.find_children("*", "MeshInstance3D"):
		for i in m.mesh.get_surface_count():
			var mat: ShaderMaterial = m.get_surface_override_material(i)
			if mat.shader == FighterShader:
				mat = mat.duplicate()
				m.set_surface_override_material(i, mat)
				mat.set_shader_parameter("tint", tint)
