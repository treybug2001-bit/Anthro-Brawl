extends Node3D
## The ropes at the sides of a ring. Whoever goes through them pushes them out of his way, until they slip past him
## and swing. The simulation knows nothing of them. Everything is in game units, but for the drawing.

const RopeShader := preload("res://view/rope.gdshader")
## So much room is between a rope and the body that pushes it.
const ROOM := 0.9
## A rope that is out this far slips past whoever pushes it.
const MOST := 10.0
## How fast it slips, and how fast it is where it is pushed to.
const SLIP := 6.0
## The swing after it: how hard it pulls back, and what is left of its speed after a frame.
const PULL := 0.16
const KEPT := 0.88
const POINTS := 40
const ROUND := 10

var main
## {x, high, push, before, speed, loose, mat, side: {fighter index: which side of the rope he comes from, -1 or 1}}
var ropes: Array = []


func set_up(how: Dictionary) -> void:
	var mesh := _tube(how.front, how.back, how.thick)
	for x in how.sides:
		for i in how.high.size():
			var mat := ShaderMaterial.new()
			mat.shader = RopeShader
			mat.set_shader_parameter("tint", Color(how.colors[i][0], how.colors[i][1], how.colors[i][2]).linear_to_srgb())
			mat.set_shader_parameter("front", how.front)
			mat.set_shader_parameter("back", how.back)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = mat
			node.extra_cull_margin = 2.0
			add_child(node)
			node.position = Vector3(x, how.high[i], 0) * 0.1
			ropes.append({"x": x, "high": how.high[i], "push": 0.0, "before": 0.0, "speed": 0.0, "loose": 1.0, "mat": mat, "side": {}})


func _tube(front: float, back: float, thick: float) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in POINTS + 1:
		for j in ROUND + 1:
			var a := TAU * j / ROUND
			made.set_normal(Vector3(cos(a), sin(a), 0))
			made.set_uv(Vector2(float(j) / ROUND, float(i) / POINTS))
			made.add_vertex(Vector3(cos(a) * thick, sin(a) * thick, lerpf(front, back, float(i) / POINTS)))
	for i in POINTS:
		for j in ROUND:
			var q := i * (ROUND + 1) + j
			for k in [q, q + 1, q + ROUND + 1, q + 1, q + ROUND + 2, q + ROUND + 1]:
				made.add_index(k)
	return made.commit()


## How far a body reaches to both sides at this height, or nothing if it is not there.
static func reach_at(f, high: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for h in f.hurtboxes:
		for i in 7:
			var p: Vector2 = Vector2(h.from.x, h.from.y).lerp(Vector2(h.to.x, h.to.y), i / 6.0)
			var off := absf(p.y - high)
			if off < h.radius:
				var half := sqrt(h.radius * h.radius - off * off)
				out = Vector2(minf(out.x, p.x - half), maxf(out.y, p.x + half))
	return out


## One simulation frame has passed.
func tick() -> void:
	for r in ropes:
		r.before = r.push
		var want := 0.0
		for f in main.world.fighters:
			if f.info().get("out_of_play", false):
				r.side.erase(f.index)
				continue
			var body := reach_at(f, r.high)
			var side: int = r.side.get(f.index, 0)
			if side == 0 or body.x > r.x + ROOM or body.y < r.x - ROOM:
				# Not at the rope. This is the side he will come from.
				r.side[f.index] = -1 if f.x < r.x else 1
				continue
			var to: float = body.y + ROOM - r.x if side < 0 else body.x - ROOM - r.x
			if absf(to) > MOST:
				r.side[f.index] = -side
				to = body.x - ROOM - r.x if side < 0 else body.y + ROOM - r.x
			if absf(to) > absf(want):
				want = to
		r.loose = move_toward(r.loose, 1.0 if want == 0.0 else 0.0, 0.2)
		if want != 0.0:
			r.push = move_toward(r.push, want, SLIP)
			r.speed = clampf(r.push - r.before, -4.0, 4.0)
		else:
			r.speed = (r.speed - r.push * PULL) * KEPT
			r.push += r.speed


func _process(_delta: float) -> void:
	var t: float = main.frame_share()
	for r in ropes:
		r.mat.set_shader_parameter("push", lerpf(r.before, r.push, t) * 0.1)
		r.mat.set_shader_parameter("loose", r.loose)


## The match has jumped to another moment.
func clear() -> void:
	for r in ropes:
		r.push = 0.0
		r.before = 0.0
		r.speed = 0.0
		r.loose = 1.0
		r.side.clear()
