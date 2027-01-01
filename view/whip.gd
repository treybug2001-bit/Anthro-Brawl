extends MeshInstance3D
## The thong of a whip. Left alone it hangs from the handle and trails over the floor like a rope, and while its owner strikes
## with it, it lies exactly where the simulation has the points that can hit ("lash1" to "lash3" of his pose). Decoration only.
##
## A character has one if his data has "whip": {"handle": where it begins, seen from the bone of his right hand,
## "loose": how long it is when it hangs, in game units}.

const POINTS := 22
## Curves between two points, and corners round the thong.
const FINE := 3
const SIDES := 6
## Half its thickness at the handle and at the end, in game units.
const THICK := 0.80
const THIN := 0.26
const GRAVITY := 0.17
const DRAG := 0.94
const FASTEST := 5.0
const PASSES := 8
## Its points are away from the handle by this much once it is thrown out all the way.
const THROWN := 9.0
## How fast it comes back to its loose length, as a share for each frame.
const SHRINK := 0.86
const LEATHER := Color(0.50, 0.17, 0.07)
## It is not lost from sight in a dark hall: so much of its colour shines by itself.
const SHEEN := 0.55
const EMBER := Color(1.0, 0.30, 0.05)

var main
var view
var fighter
## Where its points are and were a frame before, in game units, the third toward the camera.
var _now := PackedVector3Array()
var _was := PackedVector3Array()
var _piece := 1.0
var _out := 0.0
var _hot := 0.0
var _index := PackedInt32Array()
var _leather := StandardMaterial3D.new()


func _ready() -> void:
	mesh = ArrayMesh.new()
	extra_cull_margin = 30.0
	_leather.albedo_color = LEATHER
	_leather.roughness = 0.62
	_leather.rim_enabled = true
	_leather.rim = 0.6
	_leather.rim_tint = 0.4
	_leather.emission_enabled = true
	material_override = _leather
	var rows := (POINTS - 1) * FINE + 1
	for r in rows - 1:
		for k in SIDES:
			var a := r * SIDES + k
			var b := r * SIDES + (k + 1) % SIDES
			_index.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
	_piece = fighter.character.whip.loose / (POINTS - 1)


## Where the handle ends, as it is drawn.
func handle() -> Vector3:
	var h: Array = fighter.character.whip.handle
	return view.bone("hand.R") * Vector3(h[0], h[1], h[2]) / main.world_scale()


## One simulation frame has passed. Freezes along with the fighter.
func tick() -> void:
	visible = view.is_shown()
	if not visible:
		_now.clear()
		return
	var from := handle()
	if _now.is_empty() or _now[0].distance_to(from) > 40.0:
		# He has just come in. It hangs straight down.
		_now.clear()
		for i in POINTS:
			_now.append(from + Vector3(0, -_piece * i, 0))
		_was = _now.duplicate()
	if fighter.hitlag > 0 and fighter.pose.updated != fighter.world.frame:
		_was = _now.duplicate()
		return
	_hot = move_toward(_hot, 1.0 if fighter.enraged else 0.0, 0.03)
	var curve := _thrown(from)
	_piece = maxf(_piece * SHRINK, fighter.character.whip.loose / (POINTS - 1))
	var before := _now.duplicate()
	for i in range(1, POINTS):
		var speed: Vector3 = ((_now[i] - _was[i]) * DRAG).limit_length(FASTEST)
		speed.z += (from.z * 0.5 - _now[i].z) * 0.02
		_now[i] += speed + Vector3(0, -GRAVITY, 0)
	_now[0] = from
	for n in PASSES:
		for i in range(1, POINTS):
			var gap: Vector3 = _now[i] - _now[i - 1]
			var long := gap.length()
			if long > _piece:
				var back := gap * (1.0 - _piece / long)
				if i == 1:
					_now[i] -= back
				else:
					_now[i] -= back * 0.5
					_now[i - 1] += back * 0.5
	for i in range(1, POINTS):
		var low := _floor_at(_now[i])
		if _now[i].y < low:
			# Leather on the floor does not slide for long.
			_now[i].y = low
			_now[i].x = lerpf(_now[i].x, before[i].x, 0.35)
	if _out > 0.0:
		var long := 0.0
		for i in POINTS:
			_now[i] = _now[i].lerp(curve[i], _out)
			long += _now[i].distance_to(_now[i - 1]) if i > 0 else 0.0
		_piece = maxf(_piece, long / (POINTS - 1))
	_was = before


func _floor_at(at: Vector3) -> float:
	var thick := THICK * 0.8
	if fighter.grounded:
		return fighter.y + thick
	var s: Dictionary = fighter.world.surfaces[0]
	return s.y + thick if at.x > s.left and at.x < s.right and at.y > s.y - 6.0 else -INF


## All points while he strikes: a smooth curve from the handle through the three that hit. Sets how much of that is true now.
func _thrown(from: Vector3) -> PackedVector3Array:
	var pose = fighter.pose
	var at := [from]
	for n in ["1", "2", "3"]:
		var p: Vector2 = pose.point("lash" + n)
		# Around the plane of the fight, and as deep as he swings it.
		at.append(Vector3(fighter.x + p.x * fighter.facing, fighter.y + p.y, lerpf(from.z, 1.5, 0.5 if n == "1" else 1.0) - pose.point("deep" + n).x * fighter.facing * 0.8))
	_out = smoothstep(0.12, 1.0, pose.point("whip").distance_to(pose.point("lash3")) / THROWN)
	var out := PackedVector3Array()
	for i in POINTS:
		var t := i * 3.0 / (POINTS - 1)
		var k := mini(int(t), 2)
		out.append(at[k].cubic_interpolate(at[k + 1], at[maxi(k - 1, 0)], at[mini(k + 2, 3)], t - k))
	return out


func _process(_delta: float) -> void:
	if not visible or _now.is_empty():
		return
	var share: float = main.frame_share()
	var scale_: float = main.world_scale()
	var at := PackedVector3Array()
	for i in POINTS:
		at.append(_was[i].lerp(_now[i], share))
	# The hand is drawn between two frames in its own way. The thong never lets go of it.
	var off := handle() - at[0]
	for i in POINTS:
		at[i] += off * pow(1.0 - float(i) / (POINTS - 1), 3.0)
	var rows := (POINTS - 1) * FINE + 1
	var line := PackedVector3Array()
	for r in rows:
		var k := mini(r / FINE, POINTS - 2)
		line.append(at[k].cubic_interpolate(at[k + 1], at[maxi(k - 1, 0)], at[mini(k + 2, POINTS - 1)], float(r - k * FINE) / FINE))
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var side := Vector3.BACK
	for r in rows:
		var way := (line[mini(r + 1, rows - 1)] - line[maxi(r - 1, 0)]).normalized()
		if way == Vector3.ZERO:
			way = Vector3.DOWN
		# The same side goes on along the whole thong, so it never twists.
		side = (side - way * side.dot(way)).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.RIGHT).normalized()
		var up := way.cross(side)
		var thick := lerpf(THICK, THIN, sqrt(float(r) / (rows - 1)))
		for k in SIDES:
			var out := side * cos(TAU * k / SIDES) + up * sin(TAU * k / SIDES)
			normals.append(out)
			spots.append((line[r] + out * thick) * scale_)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = _index
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_leather.emission = LEATHER.lerp(EMBER, _hot)
	_leather.emission_energy_multiplier = lerpf(SHEEN, 1.5 + 0.5 * sin(main.world.frame * 0.35), _hot)
