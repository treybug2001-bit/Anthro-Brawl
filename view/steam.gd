extends MeshInstance3D
## What comes off Bruno in his specials: steam from a fist that is wound up and from his nostrils, dust where he
## scrapes the floor and charges, the whirlwind of his spin, and the floor jumping where he drops onto it.
## Dr. Trotter's tornado blows from here as well.
## Drawn anew once per simulation frame, so it freezes and steps with everything else. Decoration only.

const SmokePuff := preload("res://view/smoke_puff.gd")
const DUST := [Color(0.50, 0.43, 0.38), Color(0.75, 0.68, 0.60), Color(0.97, 0.93, 0.86)]
const STEAM := [Color(0.62, 0.64, 0.70), Color(0.86, 0.88, 0.92), Color(1.0, 1.0, 1.0)]
const HOT := Color(1.0, 0.46, 0.10)
const WHITE_HOT := Color(1.0, 0.86, 0.52)
const WIND := Color(0.95, 0.92, 0.85)
const RING_FRAMES := 20
const CRACK_FRAMES := 46
const CHIP_FRAMES := 34
## The bands of the whirlwind: [height, how far out, how much of the way round, how fast, where it begins].
const BANDS := [[0.8, 6.4, 0.62, 1.0, 0.0], [3.6, 7.4, 0.70, 1.15, 2.1], [6.6, 8.8, 0.55, 0.95, 4.0], [9.6, 10.2, 0.66, 1.1, 1.0], [12.8, 11.6, 0.60, 0.9, 3.2], [16.0, 13.2, 0.45, 1.05, 5.1]]
## And those of somebody who spins with his arms out: widest at his hands.
const ARM_BANDS := [[0.8, 5.2, 0.60, 1.0, 0.0], [3.4, 7.2, 0.66, 1.15, 2.1], [6.2, 10.4, 0.62, 0.95, 4.0], [8.0, 12.2, 0.72, 1.1, 1.0], [10.0, 11.6, 0.58, 1.0, 3.2], [13.2, 7.6, 0.45, 1.05, 5.1]]
const CLEAN := Color(0.80, 0.92, 1.0)
## Lines of wind along a charge: [how far to the side, how long, how far back, how thick].
const LINES := [[11.0, 20.0, 1.0, 0.45], [7.5, 27.0, 4.0, 0.60], [3.5, 17.0, 7.0, 0.38], [0.0, 25.0, 5.0, 0.50], [-3.0, 19.0, 6.0, 0.42], [-5.6, 28.0, 2.0, 0.55]]

var main
var fighter
var _mesh := ImmediateMesh.new()
## Clouds in the air: {node, speed}, and those still to come: {in, at, speed, radius, life, tint}
var _puffs: Array = []
var _due: Array = []
## Where he has hit the floor: {at, age}, and the bits that flew up: {at, speed, turn, size, age}
var _quakes: Array = []
var _chips: Array = []
## 0 to 1 each, eased from frame to frame: how hot the fist is, how hard he spins and how hard he charges.
var _heat := 0.0
var _spin := 0.0
var _rush := 0.0
var _turn := 0.0
var _arms := false
var _way := Vector2.RIGHT
var _dust_at := 0.0
var _time := 0
var _corners := PackedVector3Array()
var _colors := PackedColorArray()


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
	return _puffs.is_empty() and _due.is_empty() and _quakes.is_empty() and _chips.is_empty() and maxf(_heat, maxf(_spin, _rush)) <= 0.01


## Does this fighter need one of these now?
static func wanted(f) -> bool:
	return f.move.get("effect", "") in ["steam", "tornado"] or f.special.fully_wound()


## 0 to 1: how much of a punch is in his arm, wound up now or put away.
static func share_wound(f) -> float:
	var r: Dictionary = f.character.moves.get("nspecial", {}).get("wind", {})
	if not r.get("keeps", false):
		return 0.0
	return minf(maxi(f.special.wound, f.special.kept) / float(r.every_frames * r.most), 1.0)


## One simulation frame has passed.
func tick() -> void:
	if fighter.hitlag == 0:
		_time += 1
		_move_on()
	for d in _due:
		d.in -= 1
		if d.in <= 0:
			_puff(d.at, d.radius, d.life, d.tint, d.speed)
	_due = _due.filter(func(d): return d.in > 0)
	for p in _puffs:
		p.node.tick()
		p.node.position += Vector3(p.speed.x, p.speed.y, 0.0) * main.world_scale()
		p.speed *= 0.93
	for p in _puffs.filter(func(q): return q.node.age >= q.node.life):
		p.node.queue_free()
		_puffs.erase(p)
	for q in _quakes:
		q.age += 1
	_quakes = _quakes.filter(func(q): return q.age < CRACK_FRAMES)
	for c in _chips:
		c.age += 1
		c.at += c.speed
		c.speed.y -= 0.115
		if c.at.y < c.floor and c.speed.y < 0.0:
			c.at.y = c.floor
			c.speed = Vector3(c.speed.x * 0.4, -0.35 * c.speed.y, c.speed.z * 0.4)
	_chips = _chips.filter(func(c): return c.age < CHIP_FRAMES)
	_draw()


func _move_on() -> void:
	var f = fighter
	var n: int = f.state_frame
	var share := share_wound(f)
	var heat := 0.0
	var spin := 0.0
	var rush := 0.0
	var feet := Vector2(f.x, f.y)
	var tornado: bool = f.move.get("effect", "") == "tornado"
	if tornado:
		_arms = true
		spin = 1.0 if n >= f.move.whirl.from_frame and n <= f.move.whirl.until_frame - 2 else 0.0
		if spin > 0.0 and f.grounded and n % 4 == 0:
			var side := 1.0 if n % 8 else -1.0
			_puff(feet + Vector2(side * 5.0, 1.0), 2.8, 24, DUST, Vector2(side * 0.40, 0.08))
	match "" if tornado else f.move_id:
		"nspecial":
			heat = share
			if n % maxi(9 - int(6.0 * share), 3) == 0 and share > 0.1:
				_puff(_fist(), 1.5 + 1.3 * share, 22, STEAM, Vector2(0.0, 0.10))
			if share > 0.5 and n % 24 == 14:
				_snort(0.6)
		"nspecial_hit":
			heat = share if n < 16 else 0.0
			if n >= 7 and n <= 13 and share > 0.2:
				_puff(_fist(), 2.0 + 2.2 * share, 20, STEAM, Vector2(-f.facing * 0.25, 0.05))
			if n == 8 and f.grounded:
				_puff(feet + Vector2(f.facing * 3.0, 1.0), 3.6, 24, DUST, Vector2(f.facing * 0.15, 0.0))
		"sspecial":
			if n in [4, 5, 11, 12] and f.grounded:
				# The hoof goes back over the floor.
				_puff(f.body_point("toe.R") + Vector2(-f.facing * 2.0, 0.6), 2.8, 24, DUST, Vector2(-f.facing * 0.55, 0.10))
			if n in [9, 16]:
				_snort(1.0)
			_way = f.special.way
			if f.special.rushing > 0:
				rush = 1.0
				_leave_dust()
			elif n == f.move.rush.go_frame - 1:
				_dust_at = f.x
			elif n > f.move.rush.go_frame and n < f.move.rush.go_frame + f.move.rush.rush_frames + 14 and n % 3 == 0 and f.grounded:
				# Both boots brake.
				_puff(feet + Vector2(f.facing * 4.0, 0.8), 3.2, 22, DUST, Vector2(f.facing * 0.4, 0.05))
		"sspecial_slam":
			if n == 5:
				_snort(1.0)
			if f.holding >= 0 and not f.grounded and f.vy < -1.5:
				_way = Vector2.DOWN
				rush = 0.7
		"uspecial":
			_arms = false
			spin = 1.0 if n >= 5 and n <= 31 else 0.0
			if spin > 0.0 and f.grounded and n % 3 == 0:
				var side := 1.0 if n % 2 else -1.0
				_puff(feet + Vector2(side * 6.0, 1.0), 3.4, 26, DUST, Vector2(side * 0.45, 0.10))
		"dspecial":
			if n == 9:
				for side in [-1.0, 1.0]:
					_puff(feet + Vector2(side * 3.0, 0.8), 4.0, 26, DUST, Vector2(side * 0.40, 0.05))
		"dspecial_drop":
			_way = f.special.way
			rush = 1.0 if f.special.rushing > 0 else 0.0
	if f.special.fully_wound():
		heat = 0.62 + 0.20 * sin(_time * 0.16)
		if _time % 8 == 0:
			_puff(_fist(), 1.9, 26, STEAM, Vector2(0.0, 0.12))
	_heat = move_toward(_heat, heat, 0.12)
	_spin = move_toward(_spin, spin, 0.20 if spin > _spin else 0.09)
	_rush = move_toward(_rush, rush, 0.25 if rush > _rush else 0.16)
	_turn += 0.52


## In the units of the game.
func _bone(bone_name: String) -> Vector3:
	return main.fighter_views[fighter.index].bone(bone_name).origin / main.world_scale()


func _fist() -> Vector2:
	var at := _bone("hand.R")
	return Vector2(at.x, at.y)


## Two jets out of his nostrils.
func _snort(much: float) -> void:
	var left := _bone("snarl.L")
	var right := _bone("snarl.R")
	var way: float = fighter.facing
	for at in [left, right]:
		_puff(Vector2(at.x + way * 2.0, at.y - 0.4), 1.1 * much + 0.35, 16, STEAM, Vector2(way * 0.85, -0.42) * (0.4 + 0.6 * much))


func _puff(at: Vector2, radius: float, life: int, tint: Array, speed: Vector2) -> void:
	var puff := SmokePuff.new()
	add_child(puff)
	puff.start(main.to_world(at.x, at.y) + Vector3(0, 0, 0.85), radius * main.world_scale(), life, 0.0, (_time * 7 + _puffs.size() * 13) % 97 * 0.37)
	puff.tint(tint[0], tint[1], tint[2])
	_puffs.append({"node": puff, "speed": speed})


## Off the floor behind him, as long as there is one close under him.
func _leave_dust() -> void:
	while absf(fighter.x - _dust_at) > 8.0:
		_dust_at += signf(fighter.x - _dust_at) * 8.0
		if _floor_at(_dust_at, fighter.y) and absf(fighter.y - _level(_dust_at)) < 4.0:
			_puff(Vector2(_dust_at - fighter.facing * 3.0, _level(_dust_at) + 1.4), 3.2 + 0.5 * (_puffs.size() % 3), 28, DUST, Vector2(-fighter.facing * 0.12, 0.08))


func _floor_at(x: float, y: float) -> bool:
	return main.world.surfaces.any(func(s): return x > s.left and x < s.right and absf(y - s.y) < 7.0)


func _level(x: float) -> float:
	var out := -INF
	for s in main.world.surfaces:
		if x > s.left and x < s.right and s.y < fighter.y + 4.0:
			out = maxf(out, s.y)
	return out


## He has come down on the floor with all his weight.
func quake(at: Vector2) -> void:
	_quakes.append({"at": at, "age": 0})
	for i in 4:
		for side in [-1.0, 1.0]:
			var x: float = at.x + side * (4.0 + 6.5 * i)
			if _floor_at(x, at.y):
				_due.append({"in": 1 + i * 2, "at": Vector2(x, at.y + 1.6), "speed": Vector2(side * 0.35, 0.16), "radius": 5.4 - 0.8 * i, "life": 34, "tint": DUST})
	for i in 14:
		var a := i * 2.399963
		var out := 0.35 + 0.55 * fposmod(i * 0.618, 1.0)
		_chips.append({"at": Vector3(at.x + cos(a) * 3.0, at.y + 0.5, sin(a) * 3.0), "speed": Vector3(cos(a) * out, 1.0 + 1.1 * fposmod(i * 0.381, 1.0), sin(a) * out * 0.7), "floor": at.y + 0.2, "size": 0.45 + 0.5 * fposmod(i * 0.77, 1.0), "turn": a, "age": 0})


# --- Drawing ---

func _draw() -> void:
	_corners.clear()
	_colors.clear()
	if _heat > 0.01:
		_draw_fist()
	if _spin > 0.01:
		_draw_whirl()
	if _rush > 0.01:
		_draw_rush()
	for q in _quakes:
		_draw_quake(q)
	for c in _chips:
		_draw_chip(c)
	_mesh.clear_surfaces()
	if _corners.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _corners.size():
		_mesh.surface_set_color(_colors[i])
		_mesh.surface_add_vertex(_corners[i])
	_mesh.surface_end()


func _corner(at: Vector3, col: Color) -> void:
	_corners.append(at)
	_colors.append(col)


func _four(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ab: Color, cd: Color) -> void:
	for p in [[a, ab], [b, ab], [c, cd], [a, ab], [c, cd], [d, cd]]:
		_corner(p[0], p[1])


## A soft round glow, from the middle outward.
func _glow(at: Vector3, radius: float, inner: Color, outer: Color) -> void:
	for i in 24:
		var p := Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0.0) * radius
		var q := Vector3(cos(TAU * (i + 1) / 24.0), sin(TAU * (i + 1) / 24.0), 0.0) * radius
		_corner(at, inner)
		_corner(at + p, outer)
		_corner(at + q, outer)


func _draw_fist() -> void:
	var s: float = main.world_scale()
	var at: Vector3 = _bone("hand.R") * s + Vector3(0, 0, 0.30)
	var beat := 0.90 + 0.10 * sin(_time * 0.55)
	_glow(at, (3.0 + 3.4 * _heat) * s * beat, Color(HOT, 0.62 * _heat), Color(HOT, 0.0))
	_glow(at + Vector3(0, 0, 0.01), (1.4 + 1.5 * _heat) * s * beat, Color(WHITE_HOT, 0.75 * _heat * _heat), Color(WHITE_HOT, 0.0))


## Bands of wind round him, narrow at his boots and wide over his head. They go behind him as well.
func _draw_whirl() -> void:
	var s: float = main.world_scale()
	var at: Vector2 = main.draw_position(fighter)
	var wind := CLEAN if _arms else WIND
	for band in ARM_BANDS if _arms else BANDS:
		var steps := 30
		var begin: float = band[4] - _turn * band[3]
		var rows := []
		for i in steps + 1:
			var u := float(i) / steps
			var a: float = begin + TAU * band[2] * u
			var out: float = band[1] * (0.86 + 0.14 * _spin) + 1.1 * sin(a * 2.0 + band[4])
			var high: float = band[0] + 0.9 * sin(a + band[4] * 1.7) + 1.5 * u
			var thick := 1.35 * pow(sin(PI * pow(u, 0.6)), 0.8)
			var p: Vector3 = main.to_world(at.x + cos(a) * out, at.y + high) + Vector3(0, 0, sin(a) * out * s)
			var alpha := 0.62 * _spin * pow(sin(PI * u), 0.7) * (0.62 + 0.38 * maxf(sin(a), 0.0))
			rows.append([p + Vector3(0, thick * 0.5 * s, 0), p - Vector3(0, thick * 0.5 * s, 0), Color(wind, alpha)])
		for i in steps:
			_four(rows[i][0], rows[i][1], rows[i + 1][1], rows[i + 1][0], rows[i][2], rows[i + 1][2])


## The air piles up in front of him, and streaks past.
func _draw_rush() -> void:
	var s: float = main.world_scale()
	var at: Vector2 = main.draw_position(fighter) + Vector2(0.0, 7.0)
	var along := _way.normalized() if _way != Vector2.ZERO else Vector2(fighter.facing, 0.0)
	var side := along.orthogonal() * (1.0 if along.x >= 0.0 else -1.0)
	for i in LINES.size():
		var l: Array = LINES[i]
		var run := fposmod(_time * 0.17 + i * 0.37, 1.0)
		var from: Vector2 = at + side * l[0] - along * (l[2] + 9.0 * run)
		var to: Vector2 = from - along * l[1] * (0.5 + 0.5 * _rush)
		var half: Vector2 = side * l[3] * 0.5
		var col := Color(WIND, 0.60 * _rush * sin(PI * (0.15 + 0.85 * run)))
		var depth := Vector3(0, 0, -0.5 if i % 2 else 0.6)
		_four(_w(from + half) + depth, _w(from - half) + depth, _w(to) + depth, _w(to) + depth, col, Color(col, 0.0))
	for wave in 2:
		var ahead := 3.0 + 3.2 * wave + 0.6 * sin(_time * 0.9 + wave)
		var radius := 10.0 - 1.6 * wave
		var rows := []
		for i in 17:
			var a := lerpf(-1.25, 1.25, i / 16.0)
			var way: Vector2 = along * cos(a) + side * sin(a)
			var thick := 1.7 * pow(cos(a * 1.18), 0.8)
			var p: Vector2 = at + along * ahead + way * radius
			rows.append([_w(p) + Vector3(0, 0, 0.5), _w(p - way * thick) + Vector3(0, 0, 0.5), (0.55 - 0.2 * wave) * _rush * maxf(cos(a * 1.2), 0.0)])
		for i in 16:
			for k in [[i, 0, 1.0], [i, 1, 0.0], [i + 1, 1, 0.0], [i, 0, 1.0], [i + 1, 1, 0.0], [i + 1, 0, 1.0]]:
				_corner(rows[k[0]][k[1]], Color(WHITE_HOT.lerp(HOT, 0.35 * (1.0 - k[2])), rows[k[0]][2] * k[2]))


func _w(p: Vector2) -> Vector3:
	return main.to_world(p.x, p.y)


## A ring that runs out along the floor, and cracks under him that stay for a while.
func _draw_quake(q: Dictionary) -> void:
	var s: float = main.world_scale()
	var middle: Vector3 = main.to_world(q.at.x, q.at.y) + Vector3(0, 0.03, 0)
	var t := float(q.age) / RING_FRAMES
	if t < 1.0:
		var open := 1.0 - pow(1.0 - t, 2.4)
		for ring in [[24.0, 0.80, WIND], [15.0, 0.55, WHITE_HOT]]:
			var out: float = (3.0 + ring[0] * open) * s
			var thick: float = (4.5 - 3.4 * t) * s
			var col := Color(ring[2], ring[1] * (1.0 - t) * (1.0 - t))
			for i in 40:
				var a := Vector3(cos(TAU * i / 40.0), 0.0, sin(TAU * i / 40.0) * 0.75)
				var b := Vector3(cos(TAU * (i + 1) / 40.0), 0.0, sin(TAU * (i + 1) / 40.0) * 0.75)
				if _floor_at(q.at.x + a.x * out / s, q.at.y) and _floor_at(q.at.x + b.x * out / s, q.at.y):
					_four(middle + a * out, middle + b * out, middle + b * (out - thick), middle + a * (out - thick), col, Color(col, 0.0))
	var left := 1.0 - smoothstep(0.55, 1.0, float(q.age) / CRACK_FRAMES)
	var grown := minf(q.age / 4.0, 1.0)
	for i in 8:
		var a := TAU * i / 8.0 + 0.35 * sin(i * 5.3)
		var long := (7.0 + 5.0 * fposmod(i * 0.618, 1.0)) * grown
		var way := Vector3(cos(a), 0.0, sin(a) * 0.7)
		var over := Vector3(-sin(a), 0.0, cos(a) * 0.7)
		var before := middle
		var width := 0.55
		for k in range(1, 6):
			var u := k / 5.0
			var next: Vector3 = middle + (way * long * u + over * sin(k * 2.7 + i * 1.9) * 1.1 * (0.4 + u)) * s
			var x: float = q.at.x + (next.x - middle.x) / s
			if not _floor_at(x, q.at.y):
				break
			var thin := 0.55 * (1.0 - u)
			var col := Color(0.07, 0.05, 0.06, 0.72 * left)
			_four(before + over * width * s * 0.5, before - over * width * s * 0.5, next - over * thin * s * 0.5, next + over * thin * s * 0.5, col, col)
			before = next
			width = thin


func _draw_chip(c: Dictionary) -> void:
	var s: float = main.world_scale()
	var at: Vector3 = main.to_world(c.at.x, c.at.y) + Vector3(0, 0, c.at.z * s)
	var a: float = c.turn + c.age * 0.35
	var fade := 1.0 - smoothstep(0.6, 1.0, float(c.age) / CHIP_FRAMES)
	for i in 3:
		var p: Vector3 = Vector3(cos(a + TAU * i / 3.0), sin(a + TAU * i / 3.0) * 0.7, 0.0) * c.size * s
		_corner(at + p, Color(0.36, 0.31, 0.30, fade).lightened(0.12 * i))
