extends Node3D
## Shows the targets of a course: how they hang there, and how they fly apart. Decoration only. Which are broken, and where
## they are, is in sim/targets.gd. Where a piece is follows from the frame it broke on, so a replay can jump about.
## The model, whole and in its pieces, is made by art/blender/target.py.

const Course := preload("res://sim/course.gd")
const PIECES_LAST := 70
## They come one after the other as the count begins: after so many frames, so many apart, and each takes so long.
const FIRST := 6
const NEXT := 3
const GROWING := 12.0
## How hard they fly apart, in metres for each frame, and how fast they fall.
const BURST := 0.085
const DRIVE := 0.10
const WEIGHT := 0.0052

var main
var _meshes: Array = []
var _whole: Mesh
## The middle of each piece, round which it tumbles.
var _middles: Array = []
## One for every target: {node, pieces: [] until it breaks, way}
var _all: Array = []
var _of


func _ready() -> void:
	var model: Node3D = load("res://models/target.glb").instantiate()
	for mesh in model.find_children("*", "MeshInstance3D"):
		if mesh.name.begins_with("Piece"):
			_meshes.append(mesh.mesh)
			_middles.append(mesh.mesh.get_aabb().get_center())
		else:
			_whole = mesh.mesh
	model.free()


## The targets of this world, or none.
func _set_up() -> void:
	_of = main.world.targets
	for t in _all:
		t.node.queue_free()
	_all.clear()
	if _of == null:
		return
	for i in _of.broken.size():
		var node := Node3D.new()
		var mesh := MeshInstance3D.new()
		mesh.mesh = _whole
		node.add_child(mesh)
		add_child(node)
		_all.append({"node": node, "whole": mesh, "pieces": [], "way": Vector2.UP})


## One simulation frame has passed.
func tick() -> void:
	for e in main.world.events:
		if e.type == "target" and e.target < _all.size():
			_all[e.target].way = e.way


func _process(_delta: float) -> void:
	if main.world.targets != _of:
		_set_up()
	if _of == null:
		return
	var now: float = main.world.frame - 1.0 + main.frame_share()
	for i in _all.size():
		var t: Dictionary = _all[i]
		var broken: int = _of.broken[i]
		t.whole.visible = broken < 0
		if broken < 0:
			_hang(t, i, now)
		elif now - broken <= PIECES_LAST:
			_fly(t, i, now - broken)
		if t.pieces and (broken < 0 or now - broken > PIECES_LAST):
			for p in t.pieces:
				p.queue_free()
			t.pieces = []


func _hang(t: Dictionary, i: int, now: float) -> void:
	var from: Vector2 = _of.at(i, maxi(main.world.frame - 1, 0))
	var at: Vector2 = from.lerp(_of.at(i, main.world.frame), main.frame_share())
	t.node.position = main.to_world(at.x, at.y)
	# It turns a little to and fro, so that the light plays on it.
	t.whole.rotation = Vector3(0.10 * sin(now * 0.031 + i * 1.3), 0.34 * sin(now * 0.043 + i * 2.1), 0.05 * sin(now * 0.037 + i))
	var grown := clampf((now - FIRST - i * NEXT) / GROWING, 0.0, 1.0) if main.mode != "title" else 1.0
	# Past its size and back.
	var s := 1.0 + 2.4 * pow(grown - 1.0, 3.0) + 1.4 * pow(grown - 1.0, 2.0)
	t.whole.scale = Vector3.ONE * maxf(s, 0.001)


func _fly(t: Dictionary, i: int, age: float) -> void:
	if t.pieces.is_empty():
		for k in _meshes.size():
			var piece := MeshInstance3D.new()
			piece.mesh = _meshes[k]
			t.node.add_child(piece)
			t.pieces.append(piece)
		var at: Vector2 = _of.at(i, _of.broken[i])
		t.node.position = main.to_world(at.x, at.y)
	for k in t.pieces.size():
		var dice := RandomNumberGenerator.new()
		dice.seed = i * 100 + k
		var mid: Vector3 = _middles[k]
		var out := Vector3(mid.x, mid.y, 0.0).normalized() * BURST * dice.randf_range(0.5, 1.25)
		var speed := out + Vector3(t.way.x, t.way.y, 0.0) * DRIVE * dice.randf_range(0.3, 1.2) + Vector3(0.0, 0.045, dice.randf_range(0.01, 0.07))
		# Fast at first, as if the air held them.
		var far := 9.0 * (1.0 - exp(-age / 9.0)) + age * 0.35
		var spin := Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), dice.randf_range(-1, 1)).normalized()
		var turn := Basis(spin, age * dice.randf_range(0.14, 0.34))
		var small := clampf((PIECES_LAST - age) / 18.0, 0.0, 1.0)
		t.pieces[k].transform = Transform3D(turn.scaled(Vector3.ONE * maxf(small, 0.001)), mid + speed * far - Vector3(0.0, WEIGHT * age * age * 0.5, 0.0) - turn * mid * small)
