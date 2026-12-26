extends Node3D
## What fighters throw and swing: needles in flight, stuck in the floor or waiting between the
## fingers, and the chain. Everything sits exactly where the simulation has it. Decoration only.

const NEEDLE_LENGTH := 5.2
const NEEDLE_WIDTH := 0.80
const STREAK := 11.0
const STUCK_FRAMES := 48
const VIOLET := Color(0.92, 0.22, 0.94)
const PALE := Color(1.0, 0.86, 0.98)
## A bullet leaves a hot streak: [length, width, colour], from the glow to the core.
const TRACER := [[17.0, 2.1, Color(1.0, 0.22, 0.04, 0.55)], [11.0, 1.15, Color(1.0, 0.62, 0.12, 0.95)], [6.5, 0.55, Color(1.0, 0.98, 0.80, 1.0)]]

## Chain links, in game units.
const LINK_STEP := 1.25
const LINK_SIZE := Vector3(1.05, 0.62, 0.80)
const MOST_LINKS := 40
const SPARKS := 5

var main
var _needle: ArrayMesh
## {projectile id: node}
var _flying := {}
## [{node, age}]
var _stuck: Array = []
## Needles between the fingers, per fighter: {fighter index: [nodes]}
var _held := {}
## The chain of each fighter: {fighter index: {links, blade, was, now}}
var _chains := {}

var _light := ImmediateMesh.new()
## Bright steel for needles, dark iron for the chain.
var _steel := _metal(Color(0.80, 0.80, 0.90), 0.30)
var _iron := _metal(Color(0.30, 0.29, 0.38), 0.10)


func _metal(col: Color, glow: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = 0.5
	mat.roughness = 0.34
	mat.rim_enabled = true
	mat.rim = 0.5
	mat.emission_enabled = true
	mat.emission = VIOLET
	mat.emission_energy_multiplier = glow
	return mat


func _ready() -> void:
	_needle = _make_needle()
	var node := MeshInstance3D.new()
	node.mesh = _light
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	node.material_override = mat
	node.extra_cull_margin = 30.0
	add_child(node)


## A long four-sided spike pointing along x, thickest a third of the way from its tail.
func _make_needle() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var waist := -0.22
	for i in 4:
		var p := Vector2.from_angle(TAU * i / 4.0) * 0.5
		var q := Vector2.from_angle(TAU * (i + 1) / 4.0) * 0.5
		var a := Vector3(waist, p.x, p.y)
		var b := Vector3(waist, q.x, q.y)
		for corner in [Vector3(0.5, 0, 0), a, b, Vector3(-0.5, 0, 0), b, a]:
			st.add_vertex(corner)
	st.generate_normals()
	st.set_material(_steel)
	return st.commit()


func _add_needle(size := 1.0, width := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _needle
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3(NEEDLE_LENGTH * size, NEEDLE_WIDTH * width, NEEDLE_WIDTH * width) * main.world_scale()
	add_child(node)
	return node


## One simulation frame has passed.
func tick() -> void:
	for e in main.world.events:
		if e.type == "needle_stuck":
			var node := _add_needle()
			# The point is in, the rest still shows.
			var along := Vector2.from_angle(e.angle)
			node.position = main.to_world(e.x - along.x * NEEDLE_LENGTH * 0.34, e.y - along.y * NEEDLE_LENGTH * 0.34) + Vector3(0, 0, 0.2)
			node.rotation.z = e.angle
			_stuck.append({"node": node, "age": 0})
	for s in _stuck:
		s.age += 1
		s.node.transparency = smoothstep(0.7, 1.0, float(s.age) / STUCK_FRAMES)
		if s.age >= STUCK_FRAMES:
			s.node.queue_free()
	_stuck = _stuck.filter(func(s): return s.age < STUCK_FRAMES)

	var there := {}
	for p in main.world.projectiles.list:
		if p.kind == "needle":
			there[p.id] = p
			if not _flying.has(p.id):
				_flying[p.id] = _add_needle()
	for id in _flying.keys():
		if not there.has(id):
			_flying[id].queue_free()
			_flying.erase(id)

	for f in main.world.fighters:
		var points: Array = f.special.chain_points()
		if points.is_empty():
			_drop_chain(f.index)
			continue
		if not _chains.has(f.index):
			_chains[f.index] = _make_chain(points)
		_chains[f.index].was = _chains[f.index].now
		_chains[f.index].now = points
	for index in _chains.keys():
		if index >= main.world.fighters.size():
			_drop_chain(index)
	for index in _held.keys():
		if index >= main.world.fighters.size():
			_hold(index, 0)


func _make_chain(points: Array) -> Dictionary:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 1.0
	ring.rings = 14
	ring.ring_segments = 6
	ring.material = _iron
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ring
	many.instance_count = MOST_LINKS
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.extra_cull_margin = 30.0
	add_child(node)
	return {"links": node, "blade": _add_needle(0.95, 1.9), "was": points, "now": points}


func _drop_chain(index: int) -> void:
	if _chains.has(index):
		_chains[index].links.queue_free()
		_chains[index].blade.queue_free()
		_chains.erase(index)


func _process(_delta: float) -> void:
	var share: float = main.frame_share()
	_light.clear_surfaces()
	var light := []
	for p in main.world.projectiles.list:
		var at := Vector2(lerpf(p.px, p.x, share), lerpf(p.py, p.y, share)) if p.age > 0 else Vector2(p.x, p.y)
		var angle := atan2(p.vy, p.vx)
		if p.kind == "bullet":
			var along := Vector2.from_angle(angle)
			var gone: float = p.age * Vector2(p.vx, p.vy).length()
			for i in TRACER.size():
				var glow: Array = TRACER[i]
				var tip := at + along * (1.6 - i * 0.35)
				var tail := at - along * minf(glow[0], gone)
				light.append([[tip, at, tail], [glow[1] * 0.35, glow[1] * 0.35], [glow[2], glow[2]], 0.12 + i * 0.03])
				light.append([[at, tail], [glow[1], 0.0], [glow[2], Color(glow[2], 0.0)], 0.12 + i * 0.03])
		if not _flying.has(p.id):
			continue
		_flying[p.id].position = main.to_world(at.x, at.y) + Vector3(0, 0, 0.2)
		_flying[p.id].rotation.z = angle
		var back := Vector2.from_angle(angle) * -1.0
		var length := minf(STREAK, p.age * Vector2(p.vx, p.vy).length())
		light.append([[at + back * 0.8, at + back * (0.8 + length)], [0.62, 0.0], [Color(PALE, 0.75), Color(VIOLET, 0.0)], 0.15])
	for f in main.world.fighters:
		_hold(f.index, _in_hand(f))
	for index in _chains:
		# Somebody may have left since the last step.
		if index < main.fighter_views.size():
			_place_chain(index, share, light)
	if light.is_empty():
		return
	_light.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for ribbon in light:
		_add_ribbon(ribbon[0], ribbon[1], ribbon[2], ribbon[3])
	_light.surface_end()


## How many needles show between his fingers now.
func _in_hand(f) -> int:
	if f.move.has("stock"):
		return f.special.needles
	return f.special.to_throw() if f.move.has("needles") else 0


## Fans the needles out from the fingers of the left hand.
func _hold(index: int, count: int) -> void:
	if not _held.has(index):
		_held[index] = []
	var nodes: Array = _held[index]
	while nodes.size() > count:
		nodes.pop_back().queue_free()
	while nodes.size() < count:
		nodes.append(_add_needle(0.95, 0.85))
	if count == 0:
		return
	var hand: Transform3D = main.fighter_views[index].bone("hand.L")
	var fingers := hand.basis.y.normalized()
	# The fan opens across the picture, so that every needle can be counted.
	var out := Vector3(fingers.x, fingers.y, 0.0)
	out = out.normalized() if out.length() > 0.2 else Vector3.UP
	for i in count:
		var spread := (i - (count - 1) * 0.5) * 0.24
		var way := out.rotated(Vector3.BACK, spread)
		var node: MeshInstance3D = nodes[i]
		node.position = hand.origin + fingers * 0.10 + way * NEEDLE_LENGTH * 0.30 * main.world_scale() + Vector3(0, 0, 0.05)
		node.rotation = Vector3(0, 0, atan2(way.y, way.x))


func _place_chain(index: int, share: float, light: Array) -> void:
	var chain: Dictionary = _chains[index]
	var path := PackedVector2Array()
	for i in chain.now.size():
		path.append(chain.was[i].lerp(chain.now[i], share) if i < chain.was.size() else chain.now[i])
	var curve := PackedVector2Array()
	for i in path.size() - 1:
		for k in 4:
			curve.append(path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], k / 4.0))
	curve.append(path[-1])
	var total := 0.0
	for i in curve.size() - 1:
		total += curve[i].distance_to(curve[i + 1])
	var count := clampi(int(total / LINK_STEP), 0, MOST_LINKS)
	var scale_: float = main.world_scale()
	# From the hand, which is nearer to the camera, out to the plane where the fight happens.
	var near: float = main.fighter_views[index].bone("hand.R").origin.z
	var many: MultiMesh = chain.links.multimesh
	many.visible_instance_count = count
	var i := 0
	var gone := 0.0
	for n in count:
		var want := (n + 0.5) * LINK_STEP
		while i < curve.size() - 2 and gone + curve[i].distance_to(curve[i + 1]) < want:
			gone += curve[i].distance_to(curve[i + 1])
			i += 1
		var span := curve[i].distance_to(curve[i + 1])
		var at := curve[i].lerp(curve[i + 1], (want - gone) / span if span > 0.0 else 0.0)
		var way := (curve[i + 1] - curve[i]).normalized()
		var along := Vector3(way.x, way.y, 0.0)
		var across := Vector3(-way.y, way.x, 0.0)
		var side := Vector3.BACK
		if n % 2 == 1:
			# Every other link stands on edge, like a real chain.
			var turned := across
			across = side
			side = turned
		var basis_ := Basis(along * LINK_SIZE.x, across * LINK_SIZE.y, side * LINK_SIZE.z) * scale_
		many.set_instance_transform(n, Transform3D(basis_, main.to_world(at.x, at.y) + Vector3(0, 0, lerpf(near, 0.2, minf(want / 9.0, 1.0)))))
	var last := (curve[-1] - curve[-3]).normalized()
	var tip: Vector2 = curve[-1]
	chain.blade.position = main.to_world(tip.x, tip.y) + Vector3(0, 0, 0.2)
	chain.blade.rotation.z = last.angle()
	# A violet haze along the fastest part, and small bolts off the point.
	light.append([curve.slice(curve.size() / 2), [0.0, 1.5], [Color(VIOLET, 0.0), Color(VIOLET, 0.42)], 0.1])
	var rng := RandomNumberGenerator.new()
	rng.seed = main.world.frame / 2 * 31 + index
	for k in SPARKS:
		var angle := rng.randf() * TAU
		var bolt := [tip]
		for step in 3:
			bolt.append(bolt[-1] + Vector2.from_angle(angle + rng.randf_range(-0.8, 0.8)) * rng.randf_range(0.7, 1.7))
		light.append([bolt, [0.42, 0.06], [Color(PALE, 0.95), Color(VIOLET, 0.6)], 0.3])


## A flat strip along these points. Width and colour go from the first value to the second.
func _add_ribbon(path: Array, width: Array, tint: Array, depth: float) -> void:
	var rows := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var way: Vector2 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side: Vector2 = way.normalized().orthogonal() * lerpf(width[0], width[1], t) * 0.5
		rows.append([path[i] + side, path[i] - side, tint[0].lerp(tint[1], t)])
	for i in rows.size() - 1:
		for corner in [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]]:
			var row: Array = rows[i + corner[0]]
			_light.surface_set_color(row[2])
			_light.surface_add_vertex(main.to_world(row[corner[1]].x, row[corner[1]].y) + Vector3(0, 0, depth))
