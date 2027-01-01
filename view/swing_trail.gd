extends MeshInstance3D
## A fading ribbon behind the fist or boot of an attack, so its path and reach
## read at a glance. Follows the body points the hitboxes hang on. Decoration only.

## How many frames of the swing stay in sight. A move with trail_frames has its own number.
const KEEP := 7
const SMOOTH := 4
## The inner edge of the ribbon follows the next joint up the limb, or the middle of a blade.
const JOINT := {"toe": "knee", "hand": "elbow", "tip": "blade", "claw": "hand", "horns": "skull", "crown": "skull", "bat": "", "chair": "", "hammer": "", "lash3": "lash2", "lash2": "lash1"}
## Bruno's tools go round him, so their ribbons have depth and hang on what is drawn. The bone that holds each, and the outer and inner edge
## in that bone's own space (POINTS in art/blender/props.py, seen from the fist).
const WEAPONS := {
	"bat": ["bat.R", Vector3(0, 0.668, 0), Vector3(0, 0.288, 0)],
	"chair": ["chair.R", Vector3(0.088, 0.68, -0.234), Vector3(0.088, 0.24, -0.234)],
	"hammer": ["hammer.R", Vector3(0, 0.766, 0), Vector3(0, 0.326, 0)],
}
## A sword cuts a dark purple swath that gets lighter toward the point. Across the ribbon, from hilt to point: [place, colour].
const SWORD := [[0.0, Color(0.10, 0.0, 0.26, 0.0)], [0.22, Color(0.12, 0.0, 0.32, 0.90)], [0.66, Color(0.20, 0.0, 0.48, 0.96)], [0.90, Color(0.50, 0.20, 0.88, 0.97)], [1.0, Color(0.88, 0.72, 1.0, 1.0)]]
## Three claws leave three bright scratches with a haze between them, in a pinker violet than the sword.
const CLAWS := [[0.0, Color(0.72, 0.04, 0.80, 0.0)], [0.08, Color(0.86, 0.10, 0.88, 0.95)], [0.20, Color(1.0, 0.62, 0.96, 1.0)], [0.27, Color(0.78, 0.05, 0.82, 0.22)],
	[0.40, Color(0.78, 0.05, 0.82, 0.22)], [0.46, Color(0.90, 0.14, 0.90, 0.95)], [0.58, Color(1.0, 0.72, 0.97, 1.0)], [0.65, Color(0.78, 0.05, 0.82, 0.22)],
	[0.78, Color(0.78, 0.05, 0.82, 0.22)], [0.84, Color(0.94, 0.20, 0.92, 0.95)], [0.96, Color(1.0, 0.90, 0.99, 1.0)], [1.0, Color(0.96, 0.40, 0.94, 0.0)]]

var main
var fighter
var bones: Skeleton3D
## {limb point: [{tip, root}]} in the 3D world, newest first.
var _paths := {}
var _mesh := ImmediateMesh.new()
var _tint := Color.WHITE
var _glow := _material(BaseMaterial3D.BLEND_MODE_ADD, false)
## Light added to a picture can never be dark, so the sword paints over it instead.
var _paint := _material(BaseMaterial3D.BLEND_MODE_MIX, true)


func _ready() -> void:
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _material(blend: BaseMaterial3D.BlendMode, srgb: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = blend
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = srgb
	return mat


## One simulation frame has passed. Freezes along with the fighter.
func tick() -> void:
	if fighter.hitlag > 0 and fighter.pose.updated != fighter.world.frame:
		return
	if not fighter.state in ["attack", "air_attack", "pummel", "throw", "air_throw", "carry_throw"]:
		# Landing or getting hit ends the swing at once.
		forget()
		return
	var live := _swinging()
	for limb in live:
		if not _paths.has(limb):
			_paths[limb] = []
		if limb in WEAPONS:
			_paths[limb].push_front({"tip": held(limb, 1), "root": held(limb, 2)})
			continue
		if fighter.move.has("whirl"):
			# Both arms go round him, so theirs have depth as well.
			_paths[limb].push_front(_flung(limb.get_extension()))
			continue
		var root := _at(_joint(limb))
		if limb == "tip":
			root = root.lerp(_at("hand.R"), 0.6)
		_paths[limb].push_front({"tip": _world(_at(limb)), "root": _world(root)})
	for limb in _paths.keys():
		if not limb in live or _paths[limb].size() > fighter.move.get("trail_frames", KEEP):
			_paths[limb].pop_back()
		if _paths[limb].is_empty():
			_paths.erase(limb)
	if fighter.move.has("charge_frame"):
		_tint = Color(1.0, 0.62, 0.28)
	elif fighter.move.get("effect", "") == "eagle":
		_tint = Color(1.0, 0.72, 0.20)
	elif fighter.move.get("effect", "") == "steam":
		_tint = Color(1.0, 0.70, 0.40)
	elif fighter.move.get("effect", "") in ["tornado", "fist"]:
		_tint = Color(0.62, 0.84, 1.0)
	elif fighter.enraged:
		_tint = Color(1.0, 0.42, 0.12)
	elif not fighter.move.is_empty():
		_tint = Color(0.95, 0.90, 0.72)
	_draw_ribbons()


func forget() -> void:
	_paths.clear()
	_mesh.clear_surfaces()


func _joint(limb: String) -> String:
	var side: String = limb.get_extension()
	return JOINT[limb.get_basename()] + ("." + side if side else "")


## Limbs that are hitting now, or about to. A sword, claws or a tool hide the hand behind them.
func _swinging() -> Array:
	var out := []
	for box in fighter.move.get("hitboxes", []):
		var limb: String = box.get("at", "")
		if limb in out or not limb.get_basename() in JOINT:
			continue
		if fighter.state_frame >= box.active[0] - 2 and fighter.state_frame <= box.active[1]:
			out.append(limb)
	for held_thing in ["tip"] + WEAPONS.keys():
		if held_thing in out:
			out = [held_thing]
	for limb in out.duplicate():
		if limb.get_basename() == "claw":
			out.erase("hand." + limb.get_extension())
	# Pummels and throws have no hitboxes, so their moves name the limb: [point, first, last].
	for t in fighter.move.get("trail", []):
		if fighter.state_frame >= t[1] and fighter.state_frame <= t[2] and not t[0] in out:
			out.append(t[0])
	return out


func _at(point: String) -> Vector2:
	var p: Vector2 = fighter.pose.point(point)
	return Vector2(fighter.x + p.x * fighter.facing, fighter.y + p.y)


## Where the outer (1) or inner (2) edge of a tool is right now, as it is drawn.
func held(tool: String, edge: int) -> Vector3:
	var bone := bones.find_bone(WEAPONS[tool][0])
	return bones.global_transform * (bones.get_bone_global_pose(bone) * WEAPONS[tool][edge])


## An arm as it is drawn: from the elbow to just past the fist.
func _flung(side: String) -> Dictionary:
	var elbow: Vector3 = bones.global_transform * bones.get_bone_global_pose(bones.find_bone("forearm." + side)).origin
	var fist: Vector3 = bones.global_transform * bones.get_bone_global_pose(bones.find_bone("hand." + side)).origin
	return {"tip": fist + (fist - elbow) * 0.45, "root": elbow}


func _draw_ribbons() -> void:
	_mesh.clear_surfaces()
	var unit: float = main.world_scale()
	# A blow that was wound up leaves a broader mark.
	var heavy := 0.0
	if fighter.move.has("wound"):
		heavy = minf(fighter.special.wound / float(fighter.move.wound.every_frames * (fighter.move.wound.damage.size() - 1)), 1.0)
	for limb in _paths:
		var path: Array = _paths[limb]
		if path.size() < 2:
			continue
		var sword: bool = limb == "tip"
		var claws: bool = limb.get_basename() == "claw"
		var bands: Array = SWORD if sword else CLAWS if claws else [[0.0, Color(_tint, 0.0)], [1.0, Color(_tint, 0.80 if limb in WEAPONS else 0.55)]]
		var whole := minf(float(path.size()) / KEEP * 1.5, 1.0)
		var steps := (path.size() - 1) * SMOOTH
		var rows := []
		for i in steps + 1:
			var t := float(i) / SMOOTH
			var fade := pow(1.0 - float(i) / steps, 0.85 if sword or claws else 1.6)
			# Past the boot by a little, since the hitbox is.
			var root := _curve(path, "root", t)
			var tip := _curve(path, "tip", t)
			var along := (tip - root).normalized()
			tip += along * (1.6 + 1.6 * heavy) * unit
			rows.append([root, tip, fade * whole * _sweep(path, t, along)])
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _paint if sword or claws else _glow)
		for i in steps:
			for j in bands.size() - 1:
				for corner in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var row: Array = rows[i + corner[0]]
					var band: Array = bands[j + corner[1]]
					_mesh.surface_set_color(Color(band[1], band[1].a * row[2]))
					_mesh.surface_add_vertex(row[0].lerp(row[1], band[0]))
		_mesh.surface_end()


func _world(p: Vector2) -> Vector3:
	return main.to_world(p.x, p.y) + Vector3(0, 0, 0.35)


## 0 to 1: how fast the limb moves sideways here. A straight thrust leaves no ribbon.
func _sweep(path: Array, t: float, along: Vector3) -> float:
	var i := mini(int(t), path.size() - 2)
	var moved: Vector3 = (path[i].tip - path[i + 1].tip) / main.world_scale()
	return clampf((moved.slide(along).length() - 0.6) / 2.0, 0.0, 1.0)


## Smooth curve through the recorded points.
func _curve(path: Array, key: String, t: float) -> Vector3:
	var i := mini(int(t), path.size() - 2)
	var a: Vector3 = path[maxi(i - 1, 0)][key]
	var b: Vector3 = path[i][key]
	var c: Vector3 = path[i + 1][key]
	var d: Vector3 = path[mini(i + 2, path.size() - 1)][key]
	return b.cubic_interpolate(c, a, d, t - i)
