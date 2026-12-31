extends Node3D
## The blast that bursts in from the blast line where a fighter was knocked out: a spike of light across the picture, a
## ring, and fire that burns on for a moment, in ink like the sparks of a hit and in the colour of whoever is gone. It
## comes in three sizes, see knockout.gd. Moves once per simulation frame, so it freezes and steps with everything else.

const Knockout := preload("res://view/knockout.gd")

const LENGTH := 140.0
const WIDTH := 92.0
## The root starts this far outside the line, off screen, so the fire seems to come from nowhere.
const OUTSIDE := 27.0
## Everything below is drawn this much smaller than its numbers say, all three sizes alike.
const WHOLE := 0.85
const EMBERS := 70
const INK := Color(0.10, 0.05, 0.09)
## A flame is a purer colour than the cards of the players are.
const DEEPER := 1.35

## For each size: how long the fire burns, how large it is, its spikes as [turn in degrees, length, width] in game units,
## its rings as [radius, first frame], and how strongly it lights the stage.
const SIZES := {
	Knockout.NORMAL: {"life": 58, "fire": 1.0, "spikes": [[0.0, 250.0, 26.0], [21.0, 120.0, 13.0], [-24.0, 105.0, 12.0]], "rings": [[82.0, 0]], "light": 14.0},
	Knockout.HARD: {"life": 62, "fire": 1.18, "spikes": [[0.0, 420.0, 36.0], [17.0, 185.0, 17.0], [-19.0, 170.0, 16.0], [40.0, 110.0, 12.0], [-43.0, 120.0, 12.0]], "rings": [[118.0, 0]], "light": 22.0},
	Knockout.LAST: {"life": 76, "fire": 1.42, "spikes": [[0.0, 460.0, 50.0], [14.0, 270.0, 22.0], [-15.0, 250.0, 21.0], [32.0, 170.0, 17.0], [-34.0, 180.0, 17.0], [55.0, 120.0, 13.0], [-57.0, 115.0, 13.0]],
		"rings": [[125.0, 0], [185.0, 7]], "light": 32.0},
}
## Frames until a spike has shot through, and until a ring has run out.
const SPIKE_LIFE := 13.0
const RING_LIFE := 17.0
## Frames until the stage has its own light back.
const LIGHT_LIFE := 26.0
## All of it passes behind the fighters, so that nobody who still fights is lost from sight. Only the fire from below comes
## in front, or the stage would hide it.
const IN_FRONT := 1.2
const BEHIND := -1.5

var age := 0
var how: Dictionary = SIZES[Knockout.NORMAL]
var _fire := ShaderMaterial.new()
var _sparks := ShaderMaterial.new()
## [material, first frame, how many frames] for spikes and rings.
var _strokes: Array = []
var _lamp := OmniLight3D.new()

static var _ember_mesh: ArrayMesh


## at is on the blast line, inward is the way the fire shoots. scale_ turns game units into 3D ones. toward is the middle
## of the stage as seen from here, for the light.
func start(at: Vector3, inward: Vector2, scale_: float, seed_: float, tint := Color(1.0, 0.4, 0.28), size := Knockout.NORMAL, toward := Vector2.ZERO) -> void:
	how = SIZES[size]
	position = at
	rotation.z = inward.angle() - PI * 0.5
	_fire.shader = preload("res://view/fire_plume.gdshader")
	_sparks.shader = preload("res://view/embers.gdshader")
	# Which way is up, seen from the jet: sideways for one that shoots across the screen.
	var up := Vector2.UP.rotated(rotation.z) * Vector2(1.0, -1.0)
	_fire.set_shader_parameter("rise", up.x)
	_fire.set_shader_parameter("seed", seed_)
	_fire.set_shader_parameter("life", float(how.life))
	_sparks.set_shader_parameter("up", up)
	tint = Color.from_hsv(tint.h, minf(tint.s * DEEPER, 1.0), tint.v)
	var hot := hot_of(tint)
	for mat in [_fire, _sparks]:
		_paint(mat, tint, hot)
	var much: float = how.fire * WHOLE
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDTH, LENGTH) * scale_ * much
	quad.center_offset = Vector3(0.0, (LENGTH * 0.5 * much - OUTSIDE) * scale_, 0.0)
	_add(quad, _fire, IN_FRONT if inward.y > absf(inward.x) else BEHIND)
	if _ember_mesh == null:
		_ember_mesh = _make_embers()
	_add(_ember_mesh, _sparks, IN_FRONT + 0.2).scale = Vector3.ONE * LENGTH * scale_ * much
	for s in how.spikes:
		var strip := QuadMesh.new()
		strip.size = Vector2(s[2], s[1]) * WHOLE * scale_
		strip.center_offset = Vector3(0.0, (s[1] * 0.5 * WHOLE - 6.0) * scale_, 0.0)
		_stroke(strip, preload("res://view/ko_spike.gdshader"), BEHIND - 0.1, 0, SPIKE_LIFE, tint, hot).rotation.z = deg_to_rad(s[0])
	for r in how.rings:
		var plate := QuadMesh.new()
		plate.size = Vector2.ONE * r[0] * 2.0 * WHOLE * scale_
		_stroke(plate, preload("res://view/ko_ring.gdshader"), BEHIND - 0.2, r[1], RING_LIFE, tint, hot)
	_lamp.light_color = tint.lerp(hot, 0.5)
	_lamp.omni_range = 230.0 * scale_
	_lamp.omni_attenuation = 0.7
	_lamp.shadow_enabled = false
	# Part of the way to the stage and well in front of it, or it would only reach what faces the edge.
	var spot := (toward * 0.45).rotated(-rotation.z) * scale_
	_lamp.position = Vector3(spot.x, spot.y, 42.0 * scale_)
	add_child(_lamp)
	_show_age()


func tick() -> void:
	age += 1
	_show_age()


func is_over() -> bool:
	return age >= how.life


## The colour of its hottest part before it turns white: further toward yellow for red and green, toward ice for blue.
static func hot_of(tint: Color) -> Color:
	var goal := 0.5 if tint.h > 0.42 and tint.h < 0.75 else 1.0 / 6.0
	var from := tint.h - 1.0 if goal < 0.3 and tint.h > 0.75 else tint.h
	return Color.from_hsv(fposmod(from + clampf(goal - from, -0.085, 0.085), 1.0), tint.s * 0.80, 1.0)


func _paint(mat: ShaderMaterial, tint: Color, hot: Color) -> void:
	for pair in [["ink", INK], ["tint", tint], ["hot", hot]]:
		mat.set_shader_parameter(pair[0], pair[1])


func _show_age() -> void:
	for mat in [_fire, _sparks]:
		mat.set_shader_parameter("age", float(age) / how.life)
	for s in _strokes:
		s[0].set_shader_parameter("age", (age - s[1]) / s[2])
	_lamp.light_energy = how.light * pow(maxf(1.0 - age / LIGHT_LIFE, 0.0), 1.6)
	_lamp.visible = _lamp.light_energy > 0.0


func _stroke(mesh: Mesh, shader: Shader, depth: float, from: int, life: float, tint: Color, hot: Color) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_paint(mat, tint, hot)
	_strokes.append([mat, from, life])
	return _add(mesh, mat, depth)


func _add(mesh: Mesh, mat: Material, depth: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position.z = depth
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shaders move the points, so keep the engine from hiding them by their resting place.
	node.extra_cull_margin = 30.0
	# Ring, spikes, fire and sparks lie over one another in that order, wherever their middles are.
	node.sorting_use_aabb_center = false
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
