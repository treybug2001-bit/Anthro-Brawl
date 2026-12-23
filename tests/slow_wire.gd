extends "res://net/wire.gd"
## The real socket, kept to this computer, with a bad line put in: every packet is late, some are lost.

var late := 40
var wander := 20
var loss := 0.05
var _waiting: Array = []


func _init() -> void:
	only_here = true


func send(ip: String, port: int, bytes: PackedByteArray) -> void:
	if randf() >= loss:
		_waiting.append([now() + late + randi() % (wander + 1), ip, port, bytes])
	_push()


func take() -> Array:
	_push()
	return super.take()


func _push() -> void:
	var t := now()
	for p in _waiting.filter(func(q): return q[0] <= t):
		super.send(p[1], p[2], p[3])
	_waiting = _waiting.filter(func(q): return q[0] > t)


func close() -> void:
	# The goodbye has to get out.
	for p in _waiting:
		super.send(p[1], p[2], p[3])
	_waiting.clear()
	super.close()
