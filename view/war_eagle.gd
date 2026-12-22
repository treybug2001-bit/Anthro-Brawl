extends MeshInstance3D
## The golden eagle behind Marshal Talon's specials: its wings rise behind him as he winds up, it leaves with
## the punch, carries his charge and his climb, and dives with him. Feathers of light fall out of it.
## Drawn anew once per simulation frame, so it freezes and steps with everything else. Decoration only.

const SmokePuff := preload("res://view/smoke_puff.gd")
const PALE := Color(1.0, 0.97, 0.80)
const GOLD := Color(1.0, 0.76, 0.20)
const AMBER := Color(0.93, 0.42, 0.04)
const BEHIND := -0.75
const LAUNCH_FRAMES := 24

var main
var fighter
var _mesh := ImmediateMesh.new()
## Feathers in the air: {at, speed, angle, spin, size, age, life}
var _feathers: Array = []
## The eagle that has left with the punch: {at, way, age}, or empty.
var _sent := {}
## Rings running out along the floor: {at, age}
var _rings: Array = []
var _puffs: Array = []
## How strongly it shows, for each part, eased from frame to frame.
var _wings := 0.0
var _body := 0.0
var _heading := 0.0
var _at := Vector2.ZERO
var _way := 1.0
var _time := 0
var _seed := 0
var _corners := PackedVector3Array()
var _colors := PackedColorArray()
var _move_seen := ""


func _ready() -> void:
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 40.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	material_override = mat


## Is there anything left to see?
func done() -> bool:
	return _feathers.is_empty() and _sent.is_empty() and _rings.is_empty() and _puffs.is_empty() and _wings <= 0.01 and _body <= 0.01


## One simulation frame has passed.
func tick() -> void:
	var frozen: bool = fighter.hitlag > 0
	if not frozen:
		_time += 1
		_move_on()
	_draw()


func _move_on() -> void:
	var f = fighter
	var n: int = f.state_frame
	var id: String = f.move_id
	var wings := 0.0
	var body := 0.0
	var heading := 0.0
	var chest: Vector2 = f.body_point("chest")
	match id:
		"nspecial":
			wings = clampf((n - 8.0) / 34.0, 0.0, 1.0) if n < 52 else 0.0
			if n > 10 and n < 48 and n % 3 == 0:
				_gather(f.body_point("hand.R"))
			if n == 52:
				_sent = {"at": f.body_point("hand.R"), "way": f.facing, "age": 0}
				_scatter(f.body_point("hand.R"), 12, Vector2(f.facing * 1.6, 0.3), 1.1)
		"sspecial":
			body = 1.0 if f.special.rushing > 0 else 0.0
			wings = clampf((n - 3.0) / 10.0, 0.0, 0.7) if n < 14 else 0.0
			heading = 4.0
			if f.special.rushing > 0 and n % 2 == 0:
				_scatter(chest - Vector2(f.facing * 6.0, 0), 1, Vector2(-f.facing * 0.2, 0.1), 0.4)
		"sspecial_hit":
			body = 1.0 if n < 14 else 0.0
			heading = lerpf(20.0, 88.0, clampf(n / 6.0, 0.0, 1.0))
			if n == 5:
				_scatter(f.body_point("hand.R"), 9, Vector2(f.facing * 0.2, 1.1), 0.9)
		"sspecial_spike":
			body = 1.0 if n > 2 and n < 15 else 0.0
			heading = lerpf(30.0, -70.0, clampf((n - 3.0) / 5.0, 0.0, 1.0))
			if n == 7:
				_scatter(f.body_point("hand.R"), 9, Vector2(f.facing * 0.3, -0.9), 0.9)
		"uspecial":
			wings = clampf((n - 3.0) / 8.0, 0.0, 0.8) if n < 13 else 0.0
			body = 1.0 if n >= 13 and f.special.rising > 0.6 else 0.0
			heading = rad_to_deg(atan2(f.special.way.y, f.special.way.x * f.facing)) if n > 13 else 80.0
			if n == 14:
				_scatter(Vector2(f.x, f.y + 4.0), 14, Vector2(0, -0.5), 1.0)
			elif body > 0.0 and n % 3 == 0:
				_scatter(Vector2(f.x, f.y + 2.0), 1, Vector2(0, -0.3), 0.4)
		"uspecial_throw":
			wings = 0.9 if n < 17 else 0.0
			if n == 18:
				_scatter(f.body_point("toe.R"), 14, Vector2(f.facing * 1.0, 0.7), 1.2)
		"dspecial":
			wings = clampf((n - 3.0) / 10.0, 0.0, 0.8) if n < 15 else 0.0
			body = 1.0 if f.special.rushing > 0 else 0.0
			heading = rad_to_deg(atan2(f.special.way.y, f.special.way.x * f.facing)) if f.special.rushing > 0 else 0.0
			if f.special.rushing > 0 and n % 2 == 0:
				_scatter(chest, 1, Vector2(-f.facing * 0.2, 0.2), 0.5)
		"dspecial_land":
			if n <= 1 and _move_seen != id:
				_rings.append({"at": Vector2(f.x, f.y), "age": 0})
				_scatter(Vector2(f.x, f.y + 2.0), 18, Vector2(0, 0.9), 1.5)
				_dust(Vector2(f.x, f.y))
	_move_seen = id
	_wings = move_toward(_wings, wings, 0.12 if wings > _wings else 0.16)
	if body > 0.0:
		if _body <= 0.01:
			_heading = heading
		_heading = lerpf(_heading, heading, 0.5)
		_at = chest
		_way = f.facing
	elif not id.is_empty() and wings > 0.0:
		_way = f.facing
	_body = move_toward(_body, body, 0.25 if body > 0.0 else 0.11)
	for p in _feathers:
		p.age += 1
		p.at += p.speed
		p.speed = p.speed * 0.93 + Vector2(sin(p.age * 0.16 + p.spin * 40.0) * 0.012, -0.012)
		p.angle += p.spin * pow(0.97, p.age)
		if p.has("to"):
			# Drawn in by the fist.
			p.at = p.at.lerp(fighter.body_point("hand.R"), 0.12 + 0.02 * p.age)
	_feathers = _feathers.filter(func(p): return p.age < p.life)
	if not _sent.is_empty():
		_sent.age += 1
		if _sent.age > LAUNCH_FRAMES:
			_sent = {}
	for r in _rings:
		r.age += 1
	_rings = _rings.filter(func(r): return r.age < 20)
	for p in _puffs:
		p.tick()
	for p in _puffs.filter(func(p): return p.age >= p.life):
		p.queue_free()
		_puffs.erase(p)


## Always the same for the same move, so a replay looks the same too.
func _some() -> float:
	_seed += 1
	return fposmod(sin(_seed * 12.9898) * 43758.5453, 1.0)


func _scatter(at: Vector2, count: int, push: Vector2, spread: float) -> void:
	for i in count:
		var out := Vector2.from_angle(TAU * (i + _some()) / count) * spread * (0.4 + 0.9 * _some())
		_feathers.append({"at": at + out * 2.0, "speed": push * (0.5 + 0.8 * _some()) + out, "angle": TAU * _some(), "spin": (_some() - 0.5) * 0.4, "size": 1.7 + 1.5 * _some(), "age": 0, "life": 26 + int(20 * _some())})


func _gather(at: Vector2) -> void:
	var from := Vector2.from_angle(TAU * _some()) * (12.0 + 6.0 * _some())
	_feathers.append({"at": at + from, "speed": from.orthogonal() * 0.05, "angle": from.angle(), "spin": 0.1, "size": 1.8, "age": 0, "life": 15, "to": true})


func _dust(at: Vector2) -> void:
	for i in 6:
		var way := -1.0 if i % 2 else 1.0
		var puff := SmokePuff.new()
		main.add_child(puff)
		puff.start(main.to_world(at.x + way * (5.0 + 3.4 * (i / 2)), at.y + 1.6) + Vector3(0, 0, 0.9), (3.6 + 0.6 * (i / 2)) * main.world_scale(), 30, 0.0, i * 1.7)
		puff.tint(Color(0.50, 0.45, 0.47), Color(0.74, 0.69, 0.68), Color(0.96, 0.93, 0.90))
		_puffs.append(puff)


func _exit_tree() -> void:
	for p in _puffs:
		p.queue_free()


# --- Drawing ---

func _draw() -> void:
	_corners.clear()
	_colors.clear()
	var beat := 0.5 + 0.5 * sin(_time * 0.55)
	if _wings > 0.01:
		# Rising out of his back, seen from the front: one to each side.
		var root: Vector2 = fighter.body_point("chest") + Vector2(-fighter.facing * 1.0, 1.5)
		var size := 9.0 + 9.0 * _wings
		for side in [-1.0, 1.0]:
			_wing(root + Vector2(side * 0.8, 0), Vector2(side, 0), lerpf(-0.5, 0.75 + 0.06 * beat, _wings), size, 0.85 * _wings, BEHIND)
	if _body > 0.01:
		var up := 0.55 + 0.45 * sin(_time * 0.7)
		_eagle(_at, _heading, _way, 9.6, up, 0.72 * _body, BEHIND)
	if not _sent.is_empty():
		var t: float = float(_sent.age) / LAUNCH_FRAMES
		var on := 1.0 - pow(1.0 - t, 2.4)
		_eagle(_sent.at + Vector2(_sent.way * (2.0 + 22.0 * on), 1.0 + 3.0 * on), 6.0, _sent.way, 9.0 + 6.0 * on, 1.0 - 0.9 * smoothstep(0.1, 0.7, t), 0.95 * smoothstep(1.0, 0.45, t), 0.8)
	for r in _rings:
		var t: float = r.age / 20.0
		_shock(r.at, 6.0 + 22.0 * (1.0 - pow(1.0 - t, 2.5)), 1.0 - t)
	for p in _feathers:
		var t: float = float(p.age) / p.life
		_plume(p.at, p.angle, p.size * (1.0 - 0.3 * t), smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.6, t), 1.0)
	_mesh.clear_surfaces()
	if _corners.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _corners.size():
		_mesh.surface_set_color(_colors[i])
		_mesh.surface_add_vertex(_corners[i])
	_mesh.surface_end()


func _corner(p: Vector2, tint: Color, depth: float) -> void:
	_corners.append(main.to_world(p.x, p.y) + Vector3(0, 0, depth))
	_colors.append(tint)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, near: Color, far: Color, depth: float) -> void:
	for corner in [[a, near], [b, near], [c, far], [b, near], [d, far], [c, far]]:
		_corner(corner[0], corner[1], depth)


## A feather: round at the root, broadest past its middle, and pointed. Amber at the rim and pale along the quill.
func _feather(from: Vector2, to: Vector2, width: float, alpha: float, depth: float, tip := 0.35) -> void:
	var along := to - from
	var side := along.normalized().orthogonal() * width * 0.5
	for layer in [[1.0, AMBER, alpha * 0.75, 0.0], [0.72, GOLD, alpha, 0.004], [0.26, PALE, alpha, 0.008]]:
		var last := [from + side * 0.35 * layer[0], from - side * 0.35 * layer[0]]
		for i in range(1, 6):
			var s := i / 5.0
			var wide: float = [0.35, 0.82, 1.0, 0.98, 0.72, 0.0][i] * layer[0]
			var row := [from + along * s + side * wide, from + along * s - side * wide]
			var before := lerpf(1.0, tip, (i - 1) / 5.0)
			_quad(last[0], last[1], row[0], row[1], Color(layer[1], layer[2] * before), Color(layer[1], layer[2] * lerpf(1.0, tip, s)), depth + layer[3])
			last = row


func _plume(at: Vector2, angle: float, size: float, alpha: float, depth: float) -> void:
	var half := Vector2.from_angle(angle) * size * 0.5
	_feather(at - half, at + half, size * 0.34, alpha, depth, 0.8)


## One wing from its root. out is which way it points when level, lift how far it is raised: 0 level, 1 straight up, below 0 folded down.
func _wing(root: Vector2, out: Vector2, lift: float, size: float, alpha: float, depth: float, up := Vector2.UP * -1.0) -> void:
	var side := signf(out.cross(up)) if out.cross(up) != 0.0 else 1.0
	var arm := out.rotated(side * lift * PI * 0.5 * 0.9)
	var elbow := root + arm * size * 0.34
	var wrist := elbow + out.rotated(side * (lift * PI * 0.5 + 0.25)) * size * 0.34
	# The long ones fan out from the wrist, from nearly along the arm to well back.
	for i in 8:
		var t := i / 7.0
		var way := out.rotated(side * (lift * PI * 0.5 + 0.30 - 1.35 * t))
		var long := size * (0.92 - 0.30 * t * t) * (0.86 if i == 0 else 1.0)
		_feather(wrist.lerp(elbow, t * 0.35), wrist.lerp(elbow, t * 0.35) + way * long, size * 0.13, alpha, depth + i * 0.012)
	for i in 6:
		var t := i / 5.0
		var way := out.rotated(side * (lift * PI * 0.5 - 1.05 - 0.40 * t))
		_feather(elbow.lerp(root, t) + (wrist - elbow) * 0.25 * (1.0 - t), elbow.lerp(root, t) + way * size * (0.60 - 0.14 * t), size * 0.13, alpha, depth + 0.10 + i * 0.012)
	# Short ones cover where they all begin.
	for i in 9:
		var t := i / 8.0
		var at := wrist.lerp(elbow, t * 2.0) if t < 0.5 else elbow.lerp(root, t * 2.0 - 1.0)
		var way := out.rotated(side * (lift * PI * 0.5 - 0.35 - 0.85 * t))
		_feather(at, at + way * size * 0.30, size * 0.12, alpha, depth + 0.18 + i * 0.012, 0.9)


## The whole bird from the side, flying at an angle in degrees above straight ahead. beat goes from wings down to wings up.
func _eagle(at: Vector2, angle: float, way: float, size: float, beat: float, alpha: float, depth: float) -> void:
	var turn := deg_to_rad(angle)
	var place := func(p: Vector2) -> Vector2:
		var q := p.rotated(turn) * size
		return at + Vector2(q.x * way, q.y)
	var direct := func(p: Vector2) -> Vector2:
		var q := p.rotated(turn)
		return Vector2(q.x * way, q.y)
	var up: Vector2 = direct.call(Vector2(0, 1))
	var back: Vector2 = direct.call(Vector2(-1, 0.10))
	# Both wings sweep back. The far one shows a little ahead of the near one, and fainter.
	_wing(place.call(Vector2(0.42, 0.16)), back, lerpf(-0.05, 0.78, beat), size * 1.02, alpha * 0.62, depth, up)
	for i in 5:
		_feather(place.call(Vector2(-0.55, 0.02)), place.call(Vector2(-0.55, 0.02) + Vector2(-1.0, 0.0).rotated((i - 2) * 0.17) * (0.72 - 0.05 * absf(i - 2))), size * 0.16, alpha, depth + 0.16 + i * 0.01)
	_solid(place, [[-0.72, 0.03, 0.08], [-0.45, 0.02, 0.20], [-0.05, 0.02, 0.29], [0.35, 0.06, 0.28], [0.62, 0.14, 0.20], [0.80, 0.20, 0.17]], alpha, depth + 0.24)
	_head(place, alpha, depth + 0.30)
	_wing(place.call(Vector2(0.22, 0.12)), back, lerpf(-0.15, 0.62, beat), size * 1.18, alpha, depth + 0.40, up)


## A body from slices: [along, middle, half the height].
func _solid(place: Callable, slices: Array, alpha: float, depth: float) -> void:
	for layer in [[1.18, AMBER, 0.0], [1.0, GOLD, 0.01], [0.52, PALE, 0.02]]:
		for i in slices.size() - 1:
			var p: Array = slices[i]
			var q: Array = slices[i + 1]
			var tint := Color(layer[1], alpha)
			_quad(place.call(Vector2(p[0], p[1] + p[2] * layer[0])), place.call(Vector2(p[0], p[1] - p[2] * layer[0])), place.call(Vector2(q[0], q[1] + q[2] * layer[0])), place.call(Vector2(q[0], q[1] - q[2] * layer[0])), tint, tint, depth + layer[2])


## A white head, a hooked beak and an angry eye.
func _head(place: Callable, alpha: float, depth: float) -> void:
	var middle := Vector2(0.92, 0.23)
	var fan := func(points: Array, tint: Color, z: float) -> void:
		for i in range(1, points.size() - 1):
			for p in [points[0], points[i], points[i + 1]]:
				_corner(place.call(p), tint, z)
	for layer in [[0.23, AMBER, 0.0], [0.20, PALE, 0.01]]:
		var ring := []
		for i in 14:
			ring.append(middle + Vector2.from_angle(TAU * i / 14.0) * Vector2(1.12, 0.95) * layer[0])
		fan.call(ring, Color(layer[1], alpha), depth + layer[2])
	fan.call([Vector2(1.04, 0.36), Vector2(1.24, 0.34), Vector2(1.38, 0.24), Vector2(1.41, 0.07), Vector2(1.31, 0.14), Vector2(1.06, 0.12)], Color(AMBER, alpha), depth + 0.02)
	fan.call([Vector2(1.06, 0.33), Vector2(1.23, 0.31), Vector2(1.34, 0.23), Vector2(1.37, 0.13), Vector2(1.28, 0.19), Vector2(1.07, 0.18)], Color(GOLD, alpha), depth + 0.03)
	fan.call([Vector2(0.90, 0.33), Vector2(1.06, 0.27), Vector2(1.02, 0.22), Vector2(0.94, 0.25)], Color(0.45, 0.14, 0.02, alpha), depth + 0.04)


## A wave running out over the floor to both sides, with feathers of light standing up in it.
func _shock(at: Vector2, reach: float, left: float) -> void:
	for side in [-1.0, 1.0]:
		for i in 7:
			var t := i / 6.0
			var foot := at + Vector2(side * reach * (0.35 + 0.65 * t), 0.2)
			var high := (2.5 + 7.5 * sin(PI * (0.15 + 0.85 * t))) * (0.35 + 0.65 * left)
			_feather(foot, foot + Vector2(side * high * 0.55, high), 2.4, 0.95 * pow(left, 0.6), 0.75 + i * 0.012, 0.15)
