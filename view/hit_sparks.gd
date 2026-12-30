extends MeshInstance3D
## The sparks of blows that land, in ink like the lightning of a knockout: a dark edge, a strong colour, a white-hot heart.
## The spikes stand along the launch. While both fighters are frozen the spark stays at its full size, open in the middle
## so that the fist and the one it hits can be seen. As the victim takes off it flies apart. Decoration only.

## How hard it landed. size: how far the spikes reach, and per_damage how much each point adds. spikes: how many. wide: how thick they
## are. lean: how much longer the ones along the launch are. burst: how far they fly at the end, in sizes, and for how many frames.
const FORCE := {
	"light": {"size": 3.0, "per_damage": 0.32, "spikes": 6, "wide": 0.27, "lean": 0.35, "burst": 0.35, "frames": 5},
	"medium": {"size": 4.6, "per_damage": 0.17, "spikes": 8, "wide": 0.25, "lean": 0.60, "burst": 0.55, "frames": 7},
	"launch": {"size": 5.4, "per_damage": 0.18, "spikes": 11, "wide": 0.21, "lean": 0.95, "burst": 0.95, "frames": 10},
}
## Anything below this much damage that does not launch is a light hit.
const LIGHT_BELOW := 7.0
const TINTS := {
	"light": Color(1.0, 0.72, 0.0),
	"medium": Color(1.0, 0.40, 0.0),
	"launch": Color(1.0, 0.13, 0.0),
	"brass": Color(1.0, 0.56, 0.0),
	"point": Color(0.42, 0.06, 1.0),
	"sting": Color(1.0, 0.04, 0.62),
	"volts": Color(0.0, 0.28, 1.0),
}
const INK := Color(0.17, 0.085, 0.075)
const HEART := Color(1.0, 0.96, 0.80)
## Only the heart is brighter than paint. A bright tint would turn pale in the picture's tone, and yellow into sand.
const BRIGHT := 2.0
const TINT_BRIGHT := 0.9
const EDGE := 0.38
## How much of its size is open in the middle, on each of the first frames and from then on.
const OPEN := [0.0, 0.06, 0.20, 0.30, 0.34]
## The flash in the middle before it opens: a small star between the spikes.
const FLASH := [0.62, 0.52, 0.26]
## The ring of a sweetspot: gone after so many frames.
const RING_FRAMES := 8
const RING_WIDE := 0.10
## In front of the fighters, in game units like everything here.
const DEPTH := 8.4

var main
## {at, way, force, tint, size, hold, age, ring, seed}
var bursts: Array = []
var _drawing := ArrayMesh.new()
var _corners := PackedVector3Array()
var _colors := PackedColorArray()
var _in_front: StandardMaterial3D
## For what goes around a fighter, and so passes behind him.
var _around: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _ink := _lit(INK, 1.0)
var _heart := _lit(HEART, BRIGHT)
var _air := _lit(Color(1.0, 0.78, 0.50), 1.2)


func _ready() -> void:
	mesh = _drawing
	position = main.to_world(0.0, 0.0)
	scale = Vector3.ONE * main.world_scale()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	mat.albedo_color = Color(BRIGHT, BRIGHT, BRIGHT)
	_around = mat
	# No snout or sleeve may cut a spike in half.
	_in_front = mat.duplicate()
	_in_front.no_depth_test = true
	# After fur and trails, and before the lightning.
	_in_front.render_priority = 1


static func force_of(damage: float, launches: bool) -> String:
	return "launch" if launches else "light" if damage < LIGHT_BELOW else "medium"


## hold: for how many frames the victim is frozen.
func add(at: Vector2, way: Vector2, force: String, damage: float, hold: int, tint := "", ring := false, scale_ := 1.0) -> void:
	var how: Dictionary = FORCE[force]
	bursts.append({"at": at, "way": way.normalized(), "force": force, "tint": _lit(TINTS[tint if tint != "" else force], TINT_BRIGHT), "size": (how.size + how.per_damage * damage) * scale_,
		"hold": hold, "age": 0, "ring": ring, "seed": main.world.frame * 31 + bursts.size()})


static func _lit(col: Color, much: float) -> Color:
	var c := col.srgb_to_linear() * (much / BRIGHT)
	c.a = 1.0
	return c


## One simulation frame has passed.
func tick() -> void:
	for b in bursts:
		b.age += 1
	bursts = bursts.filter(func(b): return b.age < b.hold + FORCE[b.force].frames)


func draw() -> void:
	_drawing.clear_surfaces()
	if bursts.is_empty():
		return
	for b in bursts:
		if b.force == "launch" and b.age > b.hold:
			# The air he is driven through: a ring around the way he flies.
			var gone := gone_of(b)
			var away := 1.0 - (1.0 - gone) * (1.0 - gone)
			_ring(b.at + b.way * b.size * (0.2 + 0.9 * away), b.way, b.size * (0.45 + 0.85 * away), 0.34, b.size * 0.085 * (1.0 - gone), _air, 0.8)
	_finish(_around)
	for b in bursts:
		_draw_burst(b)
	_finish(_in_front)


## Hands over all that was drawn since the last time.
func _finish(mat: Material) -> void:
	if _corners.is_empty():
		return
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = _corners
	parts[Mesh.ARRAY_COLOR] = _colors
	_drawing.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_drawing.surface_set_material(_drawing.get_surface_count() - 1, mat)
	_corners.clear()
	_colors.clear()


## How far it has flown apart, 0 to 1.
static func gone_of(b: Dictionary) -> float:
	return clampf(float(b.age - b.hold) / FORCE[b.force].frames, 0.0, 1.0)


func _draw_burst(b: Dictionary) -> void:
	var how: Dictionary = FORCE[b.force]
	var gone := gone_of(b)
	var away := 1.0 - (1.0 - gone) * (1.0 - gone)
	var open: float = OPEN[mini(b.age, OPEN.size() - 1)]
	_rng.seed = b.seed
	if b.ring and b.age < RING_FRAMES:
		var t := float(b.age) / RING_FRAMES
		_ring(b.at, Vector2.RIGHT, b.size * (0.55 + 0.80 * sqrt(t)), 1.0, b.size * RING_WIDE * (1.0 - t), b.tint, 0.0)
	var spikes := []
	for i in how.spikes:
		var angle: float = b.way.angle() + TAU * (i + _rng.randf_range(-0.28, 0.28)) / how.spikes
		var along := Vector2.from_angle(angle)
		var ahead: float = maxf(along.dot(b.way), 0.0)
		var long: float = _rng.randf_range(0.74, 1.0) if i > 0 else 1.0
		long *= 0.85 + how.lean * ahead * ahead * ahead
		# It trembles a little while everything stands still.
		long *= 1.0 + 0.05 * sin(b.age * 2.4 + i * 1.9)
		var tip: float = b.size * long * (0.80 if b.age == 0 else 1.0) * (1.0 + how.burst * (0.55 + 0.9 * ahead) * away)
		var root: float = lerpf(b.size * open * (0.80 + 0.25 * long), tip, away * 0.80)
		var wide: float = b.size * how.wide * _rng.randf_range(0.75, 1.15) * (1.0 - gone)
		spikes.append([along, root, tip, wide])
	var flash: float = b.size * FLASH[b.age] if b.age < FLASH.size() else 0.0
	for s in spikes:
		_spike(b.at, s[0], s[1] - EDGE * 0.6, s[2] + EDGE * 2.4, s[3] + EDGE * minf(s[3], 1.0), _ink, 0.0)
	if flash > 0.0:
		_star(b.at, spikes, flash + EDGE * 1.6, _ink, 0.0)
	for s in spikes:
		_spike(b.at, s[0], s[1], s[2], s[3], b.tint, 0.1)
	if flash > 0.0:
		_star(b.at, spikes, flash, b.tint, 0.2)
	for s in spikes:
		_spike(b.at, s[0], s[1] + (s[2] - s[1]) * 0.06, s[1] + (s[2] - s[1]) * 0.55, s[3] * 0.36, _heart, 0.3)
	if flash > 0.0:
		_star(b.at, spikes, flash * 0.74, _heart, 0.4)


## Widest near its root, pointed at both ends.
func _spike(at: Vector2, along: Vector2, root: float, tip: float, wide: float, col: Color, depth: float) -> void:
	var side := along.orthogonal() * wide * 0.5
	var waist := at + along * lerpf(root, tip, 0.17)
	var a := at + along * maxf(root, 0.0)
	var z := at + along * tip
	var d := DEPTH + depth
	var left := Vector3(waist.x + side.x, waist.y + side.y, d)
	var right := Vector3(waist.x - side.x, waist.y - side.y, d)
	_corners.append_array([Vector3(a.x, a.y, d), left, right, left, Vector3(z.x, z.y, d), right])
	_paint(col, 6)


## Its points lie along the spikes.
func _star(at: Vector2, spikes: Array, radius: float, col: Color, depth: float) -> void:
	var d := DEPTH + depth
	var middle := Vector3(at.x, at.y, d)
	for i in spikes.size():
		var here: Vector2 = spikes[i][0]
		var next: Vector2 = spikes[(i + 1) % spikes.size()][0]
		var dent := at + (here + next).normalized() * radius * 0.56
		var one := at + here * radius
		var two := at + next * radius
		var low := Vector3(dent.x, dent.y, d)
		_corners.append_array([middle, Vector3(one.x, one.y, d), low, middle, low, Vector3(two.x, two.y, d)])
	_paint(col, spikes.size() * 6)


## flat: how much it is pressed together along the way it faces. round: how far it reaches to the front and to the back, in its own size.
func _ring(at: Vector2, way: Vector2, radius: float, flat: float, wide: float, tint: Color, round_: float) -> void:
	const PARTS := 32
	var across := way.orthogonal()
	var turns := []
	for i in PARTS + 1:
		var turn := Vector2.from_angle(TAU * i / PARTS)
		var out := way * turn.x * flat + across * turn.y
		turns.append(Vector3(out.x, out.y, turn.x * round_))
	var middle := Vector3(at.x, at.y, DEPTH if round_ == 0.0 else 0.0)
	for layer in [[wide * 0.5 + EDGE * 0.7 * minf(wide * 2.0, 1.0), _ink, 0.0], [wide * 0.5, tint, 0.1], [wide * 0.16, _heart, 0.2]]:
		var base := middle + Vector3(0.0, 0.0, layer[2])
		for i in PARTS:
			var a: Vector3 = base + turns[i] * (radius - layer[0])
			var b: Vector3 = base + turns[i] * (radius + layer[0])
			var c: Vector3 = base + turns[i + 1] * (radius - layer[0])
			var d: Vector3 = base + turns[i + 1] * (radius + layer[0])
			_corners.append_array([a, b, c, b, d, c])
		_paint(layer[1], PARTS * 6)


func _paint(col: Color, corners: int) -> void:
	var from := _colors.size()
	_colors.resize(from + corners)
	for i in corners:
		_colors[from + i] = col
