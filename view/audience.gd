extends Node3D
## The people round a ring: who sits where, and how much there is to cheer about. Decoration only.
## The stage's data says where the rows are, its model holds one of each kind (Fan0 and so on), and
## all of them are drawn at once.

const PeopleShader := preload("res://view/audience.gdshader")
const FlashShader := preload("res://view/flash.gdshader")
const SEAT := 0.88
const CAMERAS := 70
## How much they cheer at a knockout, at a hit that sends somebody flying, and while nothing happens.
const KNOCKOUT := 1.0
const LAUNCH := 0.55
const CALM := 0.10
## What is left of it after each frame.
const FADE := 0.988

var main
var cheer := CALM
## Everything that takes part in it: people, placards, cameras, lamps, the screen.
var _moved: Array = []


func set_up(model: Node3D, how: Dictionary, moved: Array) -> void:
	_moved = moved
	var luck := RandomNumberGenerator.new()
	luck.seed = 77
	var seats := []
	for i in int(how.kinds):
		seats.append([])
	var last := -1
	for b in how.blocks:
		for row in int(b.rows):
			var behind: float = b.behind + row * b.deeper
			var gap: float = b.gap if behind < 14.6 else b.gap_far
			var x: float = -(b.wide + row * b.wider) + (row % 2) * SEAT * 0.5
			while x < b.wide + row * b.wider:
				if absf(x) > gap + 0.35 and luck.randf() < 0.95:
					# Never two of a kind next to each other.
					var kind := luck.randi() % seats.size()
					if kind == last:
						kind = (kind + 1) % seats.size()
					last = kind
					seats[kind].append(Vector3(x + luck.randf_range(-0.12, 0.12), b.high + row * b.higher, -behind + luck.randf_range(-0.15, 0.15)))
				x += SEAT
	var people := _shader(PeopleShader)
	for kind in seats.size():
		var one: MeshInstance3D = model.find_child("Fan%d" % kind, true, false)
		one.visible = false
		_add_many(one.mesh, people, seats[kind], how.shirts, luck)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 1.7)
	var all: Array = seats.reduce(func(a, b): return a + b, [])
	var spots := []
	for i in CAMERAS:
		spots.append(all[luck.randi() % all.size()] + Vector3(0, 1.35, 0.5))
	_add_many(quad, _shader(FlashShader), spots, [[0, 0, 0]], luck)


func _shader(which: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = which
	_moved.append(mat)
	return mat


func _add_many(mesh: Mesh, mat: Material, spots: Array, shirts: Array, luck: RandomNumberGenerator) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		var size := luck.randf_range(0.90, 1.10)
		# All eyes on the ring.
		var turn := Basis(Vector3.UP, atan2(-spots[i].x, -spots[i].z) * 0.6)
		many.set_instance_transform(i, Transform3D((turn if mesh is not QuadMesh else Basis.IDENTITY).scaled(Vector3.ONE * size), spots[i]))
		var shirt: Array = shirts[luck.randi() % shirts.size()]
		many.set_instance_custom_data(i, Color(shirt[0], shirt[1], shirt[2], luck.randf()) if shirts.size() > 1 else Color(luck.randf(), luck.randf(), luck.randf(), luck.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## One simulation frame has passed.
func tick() -> void:
	cheer = maxf(cheer * FADE, CALM)
	for e in main.world.events:
		if e.type == "ko" and main.world.targets == null:
			cheer = KNOCKOUT
		elif e.type == "target":
			cheer = maxf(cheer, LAUNCH if e.left > 0 else KNOCKOUT)
		elif e.type == "hit" and e.tumble:
			cheer = maxf(cheer, LAUNCH if e.lethal else LAUNCH * 0.7)
	if main.is_match_done():
		cheer = maxf(cheer, 0.7)


func _process(_delta: float) -> void:
	for mat in _moved:
		mat.set_shader_parameter("cheer", cheer)
