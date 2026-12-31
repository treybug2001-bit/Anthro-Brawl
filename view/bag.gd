extends Node3D
## What comes out of a doctor's bag: two-tone capsules, in his hand and hopping along the floor, the sheet he whips
## around, and the electricity in his palm. Everything goes by the simulation's own frames, so it freezes, steps and
## goes back with everything else. Decoration only.

## [one half, the other half]. Each capsule thrown is the next kind.
const KINDS := [[Color("d8232f"), Color("f5c51f")], [Color("2f6fe0"), Color("e8eef6")], [Color("f5c51f"), Color("2f6fe0")], [Color("3fae5a"), Color("f6f3ea")], [Color("d8232f"), Color("2f6fe0")]]
## In game units: how thick, and how long from end to end.
const THICK := 2.5
const LONG := 5.4
const SPIN := 0.34
## The sheet: how long and wide it is, how many frames its far end is behind his hand, and how finely it is cut.
const SHEET := Vector2(13.5, 12.0)
const LAG := 5.0
const ROWS := 14
const COLUMNS := 12
## Which way it is flung: [frame, degrees], 0 straight ahead, 90 up, and how much of it is out of his coat: [frame, share].
const FLUNG := [[0, -96.0], [7, -112.0], [10, -60.0], [12, 2.0], [16, 26.0], [21, 74.0], [26, 168.0], [31, 250.0], [38, 262.0]]
const OUT := [[4, 0.0], [9, 1.0], [27, 1.0], [35, 0.0]]
## How far it goes round behind him on its way over his head, so that it never covers his face.
const BEHIND := [[18, 0.0], [23, -9.0], [38, -9.0]]
const LINEN := Color("f4f6fa")
const STRIPE := Color("7fb2ea")
const SPARK := Color(0.16, 0.50, 1.0)
const CORE := Color(1.0, 1.0, 0.94)

const Face := preload("res://view/face.gd")

var main
## The two halves of each kind of capsule.
var _meshes: Array = []
## {projectile id: node}
var _flying := {}
## {fighter index: node}, the one in his hand.
var _held := {}
## {fighter index: MeshInstance3D}
var _sheets := {}
var _light := ImmediateMesh.new()
var _linen := StandardMaterial3D.new()


func _ready() -> void:
	for kind in KINDS:
		_meshes.append(_capsule(kind))
	_linen.vertex_color_use_as_albedo = true
	_linen.vertex_color_is_srgb = true
	_linen.cull_mode = BaseMaterial3D.CULL_DISABLED
	_linen.roughness = 0.95
	_linen.backlight_enabled = true
	_linen.backlight = Color(0.35, 0.37, 0.42)
	var node := MeshInstance3D.new()
	node.mesh = _light
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 30.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	node.material_override = mat
	add_child(node)


## A capsule lying along x, one unit thick, in two shells: the second one goes over the first, like the real thing.
func _capsule(colors: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var half := LONG / THICK * 0.5
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var radius := 0.5 if i == 0 else 0.475
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# From the rim in the middle to the end: [along, how far out]
		var rows := [Vector2(-0.10 if i == 0 else 0.0, radius * 0.94), Vector2(-0.08 if i == 0 else 0.0, radius), Vector2(half - radius, radius)]
		for k in range(1, 8):
			var a := PI * 0.5 * k / 7.0
			rows.append(Vector2(half - radius + sin(a) * radius, cos(a) * radius))
		for r in rows.size() - 1:
			for s in 20:
				var quad := []
				for c in [[r, s], [r, s + 1], [r + 1, s + 1], [r + 1, s]]:
					var turn: float = TAU * c[1] / 20.0
					quad.append(Vector3(rows[c[0]].x * side, cos(turn) * rows[c[0]].y, sin(turn) * rows[c[0]].y))
				for c in ([0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]):
					var p: Vector3 = quad[c]
					var middle := Vector3(clampf(absf(p.x), 0.0, half - radius) * side, 0, 0)
					st.set_normal((p - middle).normalized())
					st.add_vertex(p)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i]
		mat.roughness = 0.38
		mat.rim_enabled = true
		mat.rim = 0.35
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		st.commit(mesh)
	return mesh


func _add_pill(id: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[posmod(id, _meshes.size())]
	node.scale = Vector3.ONE * THICK * main.world_scale()
	node.layers |= main.StageView.FIGHTERS
	add_child(node)
	return node


## One simulation frame has passed.
func tick() -> void:
	var there := {}
	for p in main.world.projectiles.list:
		if p.kind == "pill":
			there[p.id] = p
			if not _flying.has(p.id):
				_flying[p.id] = _add_pill(p.id)
	for id in _flying.keys():
		if not there.has(id):
			_flying[id].queue_free()
			_flying.erase(id)
	for f in main.world.fighters:
		var shots: Dictionary = f.move.get("shots", {})
		var held: bool = shots.get("kind", "") == "pill" and f.state_frame >= 5 and f.state_frame < shots.fire_frame
		if held and not _held.has(f.index):
			_held[f.index] = _add_pill(main.world.projectiles.next_id())
		elif not held and _held.has(f.index):
			_held[f.index].queue_free()
			_held.erase(f.index)
		if f.move.get("effect", "") == "sheet" and not _sheets.has(f.index):
			var node := MeshInstance3D.new()
			node.mesh = ArrayMesh.new()
			node.material_override = _linen
			node.extra_cull_margin = 30.0
			node.layers |= main.StageView.FIGHTERS
			add_child(node)
			_sheets[f.index] = node
		elif f.move.get("effect", "") != "sheet" and _sheets.has(f.index):
			_sheets[f.index].queue_free()
			_sheets.erase(f.index)
	for kept in [_held, _sheets]:
		for index in kept.keys():
			if index >= main.world.fighters.size():
				kept[index].queue_free()
				kept.erase(index)


func _process(_delta: float) -> void:
	var share: float = main.frame_share()
	_light.clear_surfaces()
	for p in main.world.projectiles.list:
		if not _flying.has(p.id):
			continue
		var at := Vector2(lerpf(p.px, p.x, share), lerpf(p.py, p.y, share)) if p.age > 0 else Vector2(p.x, p.y)
		_flying[p.id].position = main.to_world(at.x, at.y) + Vector3(0, 0, 0.12)
		_flying[p.id].rotation = Vector3(0.0, 0.35, -SPIN * (p.age + share) * (1.0 if p.vx >= 0.0 else -1.0))
	for index in _held:
		if index < main.fighter_views.size():
			var hand: Transform3D = main.fighter_views[index].bone("hand.R")
			_held[index].position = hand.origin + hand.basis.y.normalized() * 1.35 * main.world_scale() * _size(index)
			_held[index].rotation = Vector3(0.0, 0.3, 0.9 * main.world.fighters[index].facing)
	for index in _sheets:
		if index < main.fighter_views.size():
			_cut(_sheets[index], main.world.fighters[index], share)
	var sparks := []
	for f in main.world.fighters:
		if f.move.get("effect", "") == "volts" and f.index < main.fighter_views.size():
			_crackle(f, sparks)
	if sparks.is_empty():
		return
	_light.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in sparks:
		_light.surface_set_color(s[1])
		_light.surface_add_vertex(s[0])
	_light.surface_end()


func _size(index: int) -> float:
	return Face.size_of(main.world.fighters[index].character.id)


## The value of a list of [frame, value] at this time.
func _keyed(keys: Array, n: float) -> float:
	if n <= keys[0][0]:
		return keys[0][1]
	for i in keys.size() - 1:
		if n < keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(0.0, 1.0, (n - keys[i][0]) / float(keys[i + 1][0] - keys[i][0])))
	return keys[-1][1]


## The sheet hangs from his hand, and every bit of it goes where the hand sent it, the far end last. That is what makes it whip.
func _cut(node: MeshInstance3D, f, share: float) -> void:
	var n: float = f.state_frame + (share if f.hitlag == 0 else 0.0)
	var out := _keyed(OUT, n)
	node.visible = out > 0.02
	if not node.visible:
		return
	var s: float = main.world_scale()
	var hand: Transform3D = main.fighter_views[f.index].bone("hand.R")
	var at := hand.origin + hand.basis.y.normalized() * 0.9 * s * _size(f.index)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rows := []
	var floor_at: float = main.to_world(0.0, f.y).y + 0.25 * s if f.grounded else -INF
	for r in ROWS + 1:
		var v := float(r) / ROWS
		var way := deg_to_rad(_keyed(FLUNG, n - LAG * v))
		var along := Vector3(cos(way) * f.facing, sin(way), 0.0)
		if r > 0:
			at += along * SHEET.x * out * s / ROWS
		# Gathered in his fist, and as wide as it is from a third of the way on.
		var wide := SHEET.y * out * s * (0.10 + 0.90 * smoothstep(0.0, 0.42, v))
		var across: Vector3 = Vector3(-along.y, along.x, 0.0) * f.facing
		var row := []
		for c in COLUMNS + 1:
			var u := float(c) / COLUMNS - 0.5
			var fold := sin(u * 15.0 + v * 2.0) * (0.75 - 0.35 * v) + sin(v * 7.5 - n * 0.75 + u * 3.0) * 1.1 * v
			var p: Vector3 = at + across * wide * u * (1.0 - 0.10 * v * absf(u)) + Vector3(0, 0, (fold * 0.95 + 0.6) * s * out) + along * cos(u * 5.0) * 0.8 * s * v
			p.z += _keyed(BEHIND, n) * smoothstep(0.02, 0.4, v) * s
			# It lies down on the floor instead of sinking into it.
			p.y = maxf(p.y, floor_at)
			row.append(p)
		rows.append(row)
	for r in ROWS:
		for c in COLUMNS:
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var v := float(r + k[0]) / ROWS
				# Two stripes along the hem, as on any hospital bed.
				st.set_color(STRIPE if r in [ROWS - 2, ROWS - 4] else LINEN)
				st.set_uv(Vector2(float(c + k[1]) / COLUMNS, v))
				st.add_vertex(rows[r + k[0]][c + k[1]])
	st.generate_normals()
	var mesh: ArrayMesh = node.mesh
	mesh.clear_surfaces()
	st.commit(mesh)


## Small bolts all over his open hand: a few while he winds up, and all of them when it lands.
func _crackle(f, out: Array) -> void:
	var first: int = f.move.hitboxes[0].active[0]
	var last: int = f.move.hitboxes[0].active[1]
	var n: int = f.state_frame
	if n < first - 9 or n > last + 9:
		return
	var much: float = 1.0 if n >= first and n <= last else 0.45 if n < first else 0.8 * (1.0 - float(n - last) / 10.0)
	var s: float = main.world_scale()
	var hand: Transform3D = main.fighter_views[f.index].bone("hand.R")
	var at := hand.origin + hand.basis.y.normalized() * 2.6 * s * _size(f.index) + Vector3(0, 0, 0.12)
	var rng := RandomNumberGenerator.new()
	rng.seed = main.world.frame / 2 * 37 + f.index
	var glow := 5.6 * s * (0.4 + 0.6 * much)
	for i in 20:
		out.append([at, Color(SPARK, 0.55 * much)])
		for k in 2:
			out.append([at + Vector3(cos(TAU * (i + k) / 20.0), sin(TAU * (i + k) / 20.0), 0.0) * glow, Color(SPARK, 0.0)])
	var bolts := roundi(3.0 + 6.0 * much)
	for i in bolts:
		var away := TAU * (i + rng.randf_range(-0.3, 0.3)) / bolts
		var bend := 1.0 if rng.randf() < 0.5 else -1.0
		var line := [Vector2(at.x, at.y) + Vector2.from_angle(away) * 0.9 * s]
		for step in 4:
			bend = -bend
			line.append(line[-1] + Vector2.from_angle(away + bend * rng.randf_range(0.55, 1.15)) * rng.randf_range(1.1, 2.1) * s * (0.5 + 0.7 * much))
		# Blue all round, and nearly white inside.
		for layer in [[0.62, SPARK, 0.04], [0.24, CORE, 0.07]]:
			for step in 4:
				var p: Vector2 = line[step]
				var q: Vector2 = line[step + 1]
				var side: Vector2 = (q - p).normalized().orthogonal() * float(layer[0]) * s
				var one := 1.0 - 0.22 * step
				var two := one - 0.22
				for c in [p + side * one, p - side * one, q + side * two, p - side * one, q - side * two, q + side * two]:
					out.append([Vector3(c.x, c.y, at.z + layer[2]), layer[1]])
