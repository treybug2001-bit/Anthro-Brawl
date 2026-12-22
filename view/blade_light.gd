extends MeshInstance3D
## Purple light on a sword: it gathers there while a blow is wound up, and runs up the blade while the
## sword waits to answer one. Decoration only.

## How long the light takes to fade once the blow has been struck.
const FADE := 9.0
const MOTES := 14
const DARK := Color(0.16, 0.0, 0.42)
const VIOLET := Color(0.52, 0.18, 1.0)
const LILAC := Color(0.90, 0.76, 1.0)

var main
var fighter
## The fighter_view that holds the sword.
var holder
## 0 to 1: how much a blow is wound up, and how ready the sword is to answer.
var power := 0.0
var ready_glow := 0.0

var _mesh := ImmediateMesh.new()
var _paint := _material(BaseMaterial3D.BLEND_MODE_MIX)
var _glow := _material(BaseMaterial3D.BLEND_MODE_ADD)
var _lamp := OmniLight3D.new()
var _time := 0


func _ready() -> void:
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.light_color = Color(0.55, 0.22, 1.0)
	_lamp.omni_range = 1.7
	_lamp.visible = false
	add_child(_lamp)


func _material(blend: BaseMaterial3D.BlendMode) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = blend
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	return mat


## A place on the blade as it is drawn: 0 at the guard, 1 at the point.
func at(t: float) -> Vector3:
	var ends: Array = fighter.character.blade
	var a := Vector3(ends[0][0], ends[0][1], ends[0][2])
	var b := Vector3(ends[1][0], ends[1][1], ends[1][2])
	return holder.bone("hand.R") * a.lerp(b, t)


## One simulation frame has passed. The holder has already been put in place.
func tick() -> void:
	_time += 1
	var wind: Dictionary = fighter.move.get("wind", {})
	var struck: Dictionary = fighter.move.get("wound", {})
	if not wind.is_empty() and fighter.state_frame >= wind.first_frame:
		power = maxf(power, minf(0.22 + 0.78 * fighter.special.wound / float(wind.every_frames * wind.most), 1.0))
	elif struck.is_empty() or fighter.state_frame > fighter.move.hitboxes[0].active[1]:
		power = maxf(power - 1.0 / FADE, 0.0)
	ready_glow = 1.0 if fighter.special.stands_ready() else maxf(ready_glow - 1.0 / FADE, 0.0)
	_lamp.visible = power > 0.0 or ready_glow > 0.0
	_mesh.clear_surfaces()
	if not _lamp.visible:
		return
	var from := at(0.0)
	var to := at(1.0)
	_lamp.global_position = from.lerp(to, 0.6) + Vector3(0, 0, 0.3)
	_lamp.light_energy = maxf(power * 2.6 * _beat(), ready_glow * 1.0)
	var length := from.distance_to(to)
	if power > 0.0:
		# A dark flame around the blade with a bright one inside.
		_sheath(from, to, length * (0.10 + 0.24 * power), Color(DARK, 0.85), -0.10, _paint, 1.0)
		_sheath(from, to, length * (0.05 + 0.12 * power), Color(VIOLET, 0.75 * _beat()), 0.10, _glow, 0.7)
		_sheath(from, to, length * (0.02 + 0.03 * power), Color(LILAC, 0.55 + 0.40 * power), 0.12, _glow, 0.2)
		if not wind.is_empty():
			_motes(from, to, length)
	if ready_glow > 0.0:
		_sheath(from, to, length * 0.10, Color(VIOLET, 0.55 * ready_glow), 0.10, _glow, 0.15)
		# A glint that runs from the guard to the point, over and over.
		var run := fposmod(_time / 11.0, 1.35)
		if run < 1.0:
			_streak(from.lerp(to, maxf(run - 0.22, 0.0)), from.lerp(to, run), length * 0.085, Color(LILAC, ready_glow), 0.13)


## Quicker and stronger once the blow is as heavy as it gets.
func _beat() -> float:
	return 0.80 + 0.20 * sin(_time * (0.9 if power >= 1.0 else 0.45))


## Which way is sideways from the blade, as the camera sees it.
func _across(from: Vector3, to: Vector3) -> Vector3:
	var along := to - from
	var side := Vector3(-along.y, along.x, 0.0)
	return side.normalized() if side.length() > 0.001 else Vector3.RIGHT


## Light along the whole blade, soft at its edges, past the point a little. wild makes it lick about like fire.
func _sheath(from: Vector3, to: Vector3, width: float, col: Color, depth: float, mat: Material, wild: float) -> void:
	const STEPS := 14
	var side := _across(from, to)
	var clear := Color(col, 0.0)
	var rows := []
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var middle := from.lerp(to, t * (1.0 + 0.10 * wild)) + Vector3(0, 0, depth)
		# Narrow at the guard, pointed at the tip.
		var w := width * (0.55 + 0.45 * t) * sqrt(clampf((1.0 - t) * 5.0, 0.0, 1.0))
		var lick := 0.32 * wild
		var left := w * (1.0 + lick * sin(_time * 0.85 - i * 1.9) + lick * 0.6 * sin(_time * 1.7 - i * 3.1))
		var right := w * (1.0 + lick * sin(_time * 0.95 - i * 2.2 + 2.0) + lick * 0.6 * sin(_time * 1.5 - i * 2.7 + 1.0))
		rows.append([middle + side * left, middle, middle - side * right])
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	for i in STEPS:
		for j in 2:
			for corner in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				_mesh.surface_set_color(col if j + corner[1] == 1 else clear)
				_mesh.surface_add_vertex(rows[i + corner[0]][j + corner[1]])
	_mesh.surface_end()


## Splinters of light drawn in from all around. More of them the heavier the blow gets.
func _motes(from: Vector3, to: Vector3, length: float) -> void:
	for i in 5 + int((MOTES - 5) * power):
		var pace := 15.0 + i % 4 * 3.0
		var left := 1.0 - fposmod(_time / pace + i * 0.381, 1.0)
		var way := Vector3.RIGHT.rotated(Vector3.BACK, i * 2.4 + floorf(_time / pace + i * 0.381) * 1.3)
		var goal := from.lerp(to, 0.25 + 0.7 * fposmod(i * 0.618, 1.0))
		var near := goal + way * length * 0.95 * left * left
		_streak(near + way * length * (0.05 + 0.16 * left), near, length * 0.022, Color(LILAC, (1.0 - left) * 0.95), 0.14)


## A splinter of light, pointed at both ends.
func _streak(from: Vector3, to: Vector3, width: float, col: Color, depth: float) -> void:
	var side := _across(from, to) * width
	var off := Vector3(0, 0, depth)
	var middle := from.lerp(to, 0.65)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _glow)
	_mesh.surface_set_color(col)
	for p in [from, middle + side, middle - side, middle + side, to, middle - side]:
		_mesh.surface_add_vertex(p + off)
	_mesh.surface_end()
