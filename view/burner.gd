extends Node3D
## The fire Flak wraps himself in: it licks up around him while it builds, then streams out behind him
## as he flies. Moves once per simulation frame, so it freezes and steps with everything else.

const STANDING := Vector2(19.0, 27.0)
const FLYING := Vector2(15.0, 34.0)
## Where along the quad his middle is, from its front end.
const MIDDLE := 0.27

var main
var fighter
var heat := 0.0
var _comet := 0.0
var _time := 0.0
var _way := Vector2.UP
var _layers: Array = []


func _ready() -> void:
	# One sheet of flame behind him and a thin one in front, so that he stays easy to see.
	for layer in [[-0.55, 1.0], [0.75, 0.20]]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://view/burner.gdshader")
		mat.set_shader_parameter("veil", layer[1])
		var node := MeshInstance3D.new()
		node.mesh = QuadMesh.new()
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position.z = layer[0]
		add_child(node)
		_layers.append(node)


## strength is how high it should burn, stream which way the flames go.
func tick(strength: float, stream: Vector2, flying: bool) -> void:
	var comet := 1.0 if flying else 0.0
	var scale_: float = main.world_scale()
	_time += 1.0 / 60.0
	heat = move_toward(heat, strength, 0.12 if strength > heat else 0.13)
	_comet = move_toward(_comet, comet, 0.34)
	if strength > 0.0:
		# Once it is out of fuel it dies where it was going.
		_way = stream
	rotation.z = _way.angle() - PI * 0.5
	var size: Vector2 = STANDING.lerp(FLYING, _comet) * scale_
	for node in _layers:
		node.mesh.size = size
		node.mesh.center_offset = Vector3(0.0, size.y * (0.5 - MIDDLE), 0.0)
		for pair in [["time", _time], ["heat", heat], ["comet", _comet]]:
			node.material_override.set_shader_parameter(pair[0], pair[1])
	_process(0.0)


## Stays on him between two steps of the simulation as well.
func _process(_delta: float) -> void:
	var at: Vector2 = main.draw_position(fighter)
	position = main.to_world(at.x, at.y + fighter.a.ecb_height * lerpf(0.34, 0.5, _comet))
