extends Node3D
## The wind of a roll. Air winds itself round him while he coils, then he drills through it: a twisting
## tunnel is left hanging where he went, a cone of vapor where he broke away, long gusts that curl up at
## the end, and dust off the floor. Moves once per simulation frame. Decoration only.

const SmokePuff := preload("res://view/smoke_puff.gd")
const FADE := 30
const AROUND := 32
const ALONG := 48
## The gusts: [height above his middle, how far behind the nose, length, width, delay, size of the curl].
const GUSTS := [[9.5, 0.10, 44.0, 1.5, 0, 4.2], [-6.0, 0.16, 36.0, 1.1, 2, -3.0], [5.0, 0.34, 40.0, 0.9, 3, 3.0], [12.5, 0.42, 26.0, 0.8, 5, 3.4], [-1.5, 0.02, 52.0, 1.0, 1, -3.6]]
const WHITE := Color(0.97, 1.0, 1.0)
const BLUE := Color(0.46, 0.70, 1.0)

var main
var fighter
## Frames since he stopped, or -1 before that.
var fading := -1
var _gather := 0.0
var _launched := -1
var _start := Vector2.ZERO
var _end := Vector2.ZERO
var _way := 1.0
var _spin := 0.0
var _dust_at := 0.0
var _coat := _tube()
var _tunnel := _tube()
var _cone := _tube()
var _lines := ImmediateMesh.new()
var _puffs: Array = []


func _ready() -> void:
	for node in [_coat, _tunnel, _cone]:
		node.visible = false
		node.material_override.set_shader_parameter("unit", main.world_scale())
		node.material_override.set_shader_parameter("seed", main.world.frame % 61 * 1.7)
		add_child(node)
	var node := MeshInstance3D.new()
	node.mesh = _lines
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 30.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	node.material_override = mat
	add_child(node)


static func _tube() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ALONG + 1:
		for j in AROUND + 1:
			st.set_uv(Vector2(float(i) / ALONG, float(j) / AROUND))
			st.add_vertex(Vector3(i, j, 0.0))
	for i in ALONG:
		for j in AROUND:
			var a := i * (AROUND + 1) + j
			var b := a + AROUND + 1
			for k in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(k)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/gale.gdshader")
	node.material_override = mat
	return node


func _shape(node: MeshInstance3D, from: Vector2, values: Dictionary) -> void:
	node.visible = values.get("cover", 1.0) > 0.02
	node.position = main.to_world(from.x, from.y)
	# Always built pointing forward, and turned round for the other side.
	node.rotation.y = 0.0 if _way > 0.0 else PI
	for key in values:
		node.material_override.set_shader_parameter(key, values[key])


## One simulation frame has passed.
func tick() -> void:
	var f = fighter
	var r: Dictionary = f.move.get("rush", {})
	var mine: bool = not r.is_empty() and not r.has("aim_clip") and fading < 0
	var body := Vector2(f.x, f.y + 6.2)
	if mine and f.state_frame < r.go_frame:
		_way = f.facing
		_gather = clampf((f.state_frame - 3.0) / (r.go_frame - 6.0), 0.0, 1.0)
		_end = body
	elif mine and (f.special.rushing > 0 or f.state_frame == r.go_frame):
		if _launched < 0:
			_launched = 0
			_way = f.facing
			_start = Vector2(f.prev_x, f.prev_y + 6.2)
			_dust_at = _start.x
		_end = body
		_leave_dust()
	elif fading < 0:
		# He has stopped, or something stopped him.
		fading = 0
	if fading >= 0:
		fading += 1
	if _launched >= 0:
		_launched += 1
	_spin += 0.05 + 0.10 * _gather if _launched < 0 else maxf(0.17 - 0.006 * maxi(fading, 0), 0.02)
	var left := 1.0 if fading < 0 else pow(maxf(1.0 - float(fading) / FADE, 0.0), 1.2)
	_draw_coat(left)
	if _launched >= 0:
		_draw_tunnel(left)
	_draw_gusts()
	for p in _puffs:
		p.tick()
	for p in _puffs.filter(func(p): return p.age >= p.life):
		p.queue_free()
		_puffs.erase(p)


func done() -> bool:
	return fading >= FADE + 8 and _puffs.is_empty() or fading >= 0 and _launched < 0 and fading > 10


## The air that turns with him: drawn in tighter and tighter as he winds up, then a drill point round him.
func _draw_coat(left: float) -> void:
	if _launched < 0:
		var g := _gather * (1.0 if fading < 0 else 1.0 - fading / 10.0)
		var long := lerpf(20.0, 15.0, g)
		_shape(_coat, _end - Vector2(_way * long * 0.68, 0.8), {"len": long, "front": lerpf(11.0, 7.0, g), "back": lerpf(13.0, 9.5, g), "nose": 5.0, "spin": _spin, "twist": 0.05, "cover": 0.22 + 0.20 * g if g > 0.0 else 0.0, "tail": 0.5})
	else:
		# Goes on a little past him when he stops, and opens up.
		var on := 1.0 - pow(left, 3.0)
		var long := 22.0 + 12.0 * on
		_shape(_coat, _end - Vector2(_way * (13.0 - 9.0 * on), 0.0), {"len": long, "front": 7.0 + 5.0 * on, "back": 8.5 + 4.0 * on, "nose": 11.0 - 5.0 * on, "spin": _spin * 1.3, "twist": 0.055, "cover": 0.50 * pow(left, 0.7), "tail": 0.55})


func _draw_tunnel(left: float) -> void:
	var gone := absf(_end.x - _start.x)
	var on := 1.0 - left
	if gone > 1.0:
		_shape(_tunnel, _start - Vector2(_way * 3.0, 0.0), {"len": gone + 3.0, "front": 6.6 + 3.0 * on, "back": 8.2 + 5.5 * on, "nose": 9.0, "spin": _spin, "twist": 0.021, "cover": 0.56 * pow(left, 0.55), "tail": 0.12 + 0.60 * on})
	# The cone of vapor where he broke away: it flares backward and is gone first.
	var t := clampf(_launched / 17.0, 0.0, 1.0)
	var open := 1.0 - pow(1.0 - t, 3.0)
	_shape(_cone, _start - Vector2(_way * (4.0 + 7.0 * open), 0.0), {"len": 8.0 + 9.0 * open, "front": 2.0 + 5.0 * open, "back": 7.0 + 9.0 * open, "nose": 1.5, "spin": _spin * 0.5, "twist": 0.012, "cover": 0.52 * (1.0 - t * t), "tail": 0.25 + 0.4 * t})


## Puffs off the floor, as long as there is one close under him.
func _leave_dust() -> void:
	while absf(_end.x - _dust_at) > 13.0:
		_dust_at += _way * 13.0
		for s in main.world.surfaces:
			var high: float = fighter.y - s.y
			if _dust_at > s.left and _dust_at < s.right and high > -0.5 and high < 7.0:
				var puff := SmokePuff.new()
				add_child(puff)
				puff.start(main.to_world(_dust_at, s.y + 1.6) + Vector3(0, 0, 0.9), (3.4 + 0.5 * (_puffs.size() % 3)) * main.world_scale(), 30, 0.0, _dust_at * 0.37)
				puff.tint(Color(0.50, 0.45, 0.47), Color(0.74, 0.69, 0.68), Color(0.96, 0.93, 0.90))
				_puffs.append(puff)
				break


## Long thin gusts that run after him and roll up at the end.
func _draw_gusts() -> void:
	_lines.clear_surfaces()
	if _launched < 0:
		return
	var whole := absf(_end.x - _start.x) + 14.0
	var any := false
	for g in GUSTS:
		var t: float = (_launched - 1 - g[4]) / 26.0
		if t <= 0.0 or t >= 1.0:
			continue
		var ahead: float = whole * (1.0 - g[1]) * (1.0 - pow(1.0 - t, 4.0))
		var curl: float = smoothstep(0.22, 0.75, t)
		var long: float = minf(g[2], ahead) * (1.0 - 0.55 * t)
		var fade: float = smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.62, t)
		var path := []
		var steps := 34
		for i in steps + 1:
			var s := float(i) / steps
			# The straight part, waving slowly, then a spiral that winds up while it dies.
			path.append(Vector2(ahead - long * (1.0 - s), g[0] + sin(s * 4.0 + t * 3.0 + g[2]) * 0.7))
		var turns := 1.35 * curl
		var tip: Vector2 = path[-1]
		for i in range(1, 27):
			var s := i / 26.0
			var size: float = g[5] * (1.0 - 0.72 * s) * curl
			var angle: float = -PI / 2.0 + TAU * turns * s
			var middle: Vector2 = tip + Vector2(0.0, g[5] * curl)
			path.append(middle + Vector2(cos(angle) * absf(size), sin(angle) * size))
		if not any:
			_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			any = true
		_ribbon(path, g[3] * 1.9, Color(BLUE, 0.55 * fade), 0.80)
		_ribbon(path, g[3], Color(WHITE, 0.95 * fade), 0.84)
	if any:
		_lines.surface_end()


## A strip that is thickest past its middle and runs out to nothing at both ends.
func _ribbon(path: Array, width: float, tint: Color, depth: float) -> void:
	var rows := []
	for i in path.size():
		var s := float(i) / (path.size() - 1)
		var way: Vector2 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side: Vector2 = way.normalized().orthogonal() * width * 0.5 * pow(sin(PI * pow(s, 1.4)), 0.8)
		rows.append([path[i] + side, path[i] - side])
	for i in rows.size() - 1:
		for corner in [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]]:
			var p: Vector2 = rows[i + corner[0]][corner[1]]
			_lines.surface_set_color(tint)
			_lines.surface_add_vertex(main.to_world(_start.x + p.x * _way, _start.y + p.y) + Vector3(0, 0, depth))
