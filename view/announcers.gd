extends Node3D
## Those who call the match from the ringside. They follow the fight with their eyes, take turns talking, and lose their
## composure over a knockout. Nobody hears them, and nothing in the simulation knows of them. The stage's data says who sits
## where. Its model has them in pieces, each built round its own joint: Caster0Body, Caster0Head and so on.

const NECK := Vector3(0, 0.55, 0.01)
const SHOULDER := Vector3(0.215, 0.475, 0)
const ELBOW := Vector3(0, -0.25, 0)
## How high a chair is, and how far behind the middle of the desk it stands.
const SEAT := 0.47
const BEHIND := 0.93
## So far they turn their heads, sideways, down and up. In degrees.
const SIDEWAYS := 62.0
const DOWN := -14.0
const UP := 38.0
## What the arms do: [upper arm, forearm], both hanging down at zero, for the arm at the right of the picture. In degrees.
const ARMS := {
	"rest": [Vector3(-44, 0, 9), Vector3(-70, -28, 0)],
	"talk": [Vector3(-42, 0, 16), Vector3(-98, -14, 0)],
	"arms": [Vector3(-160, 0, 24), Vector3(-24, 0, 0)],
	"hold": [Vector3(-104, 0, 46), Vector3(-112, 0, -34)],
	"slam": [Vector3(-42, 0, 10), Vector3(-66, -14, 0)],
}
## For so many seconds they are beside themselves after a knockout, and startled by a heavy blow.
const WILD := 2.4
const STARTLED := 0.8

var main
var _all: Array = []
var _luck := RandomNumberGenerator.new()
var _time := 0.0
## Where the last knockout was, for as long as they stare there.
var _out_at := Vector2.ZERO


func set_up(model: Node3D, how: Dictionary, floor_y: float) -> void:
	_luck.seed = 5
	for d in how.desks.size():
		var desk: Dictionary = how.desks[d]
		for i in desk.who.size():
			var who: Dictionary = desk.who[i]
			var name_ := "Caster%d" % _all.size()
			var p := {"desk": d, "seat": i, "ko": who.ko, "wild": 0.0, "startled": 0.0, "talks": 0.0, "until": 0.0, "speaks": i == 0, "look": Vector2.ZERO, "lean": 0.0, "phase": _luck.randf() * 20.0, "arms": []}
			p.root = Node3D.new()
			p.root.position = Vector3(desk.x + who.x, floor_y + SEAT, -desk.behind - BEHIND)
			p.home = p.root.position
			p.root.scale = Vector3.ONE * who.size
			add_child(p.root)
			p.body = _joint(p.root, model, name_ + "Body", Vector3.ZERO)
			p.head = _joint(p.body, model, name_ + "Head", NECK)
			p.jaw = _joint(p.head, model, name_ + "Jaw", Vector3(who.hinge[0], who.hinge[2], -who.hinge[1]))
			for side in [["L", -1.0], ["R", 1.0]]:
				var up := _joint(p.body, model, name_ + "Up" + side[0], SHOULDER * Vector3(side[1], 1, 1))
				var fore := _joint(up, model, name_ + "Fore" + side[0], ELBOW)
				p.arms.append({"side": side[1], "up": up, "fore": fore, "at": [ARMS.rest[0], ARMS.rest[1]]})
			_all.append(p)


## A piece of the model, taken out of it and hung on what it moves with.
func _joint(on: Node3D, model: Node3D, piece: String, at: Vector3) -> Node3D:
	var node: Node3D = model.find_child(piece, true, false)
	node.get_parent().remove_child(node)
	node.owner = null
	on.add_child(node)
	node.position = at
	return node


## One simulation frame has passed.
func tick() -> void:
	for e in main.world.events:
		if e.type == "ko":
			_out_at = Vector2(e.x, e.y)
			for p in _all:
				p.wild = WILD + _luck.randf_range(-0.2, 0.5)
		elif e.type == "hit" and e.tumble and e.lethal:
			for p in _all:
				p.startled = STARTLED


## What they look at: the middle of the fight, or where somebody has just gone out.
func _worth_a_look(p: Dictionary) -> Vector2:
	if p.wild > WILD - 1.1:
		return _out_at
	var sum := Vector2.ZERO
	var n := 0
	for f in main.world.fighters:
		if not f.info().get("out_of_play", false):
			sum += Vector2(f.x, f.y + 9.0)
			n += 1
	return sum / n if n > 0 else Vector2(0, 10)


func _process(delta: float) -> void:
	var step := minf(delta, 0.05)
	_time += step
	for p in _all:
		_move(p, step)


func _move(p: Dictionary, step: float) -> void:
	p.wild = maxf(p.wild - step, 0.0)
	p.startled = maxf(p.startled - step, 0.0)
	var t: float = _time + p.phase
	var is_wild: bool = p.wild > 0.0
	# One of the two at a desk talks at a time. Both do when something happens.
	if _time > p.until:
		p.until = _time + _luck.randf_range(1.6, 4.2)
		if p.speaks:
			p.speaks = false
			var other: Dictionary = _all.filter(func(q): return q.desk == p.desk and q.seat != p.seat)[0]
			other.speaks = true
			other.until = p.until + 0.3
	var talks := 1.0 if p.speaks or is_wild else 0.0
	p.talks = move_toward(p.talks, talks, step * 6.0)
	var gape := clampf(p.wild - (WILD - 1.4), 0.0, 1.0)
	var word := absf(sin(t * 9.0) * 0.6 + sin(t * 14.3) * 0.4) * (0.6 + 0.4 * sin(t * 2.1))
	p.jaw.rotation.x = deg_to_rad(maxf(p.talks * word * 20.0, gape * 26.0))
	# His head goes ahead, his body follows a little.
	var from: Vector3 = p.root.position + Vector3(0, NECK.y, 0)
	var at: Vector3 = main.to_world(_worth_a_look(p).x, _worth_a_look(p).y) - from
	var want := Vector2(clampf(rad_to_deg(atan2(at.x, at.z)), -SIDEWAYS, SIDEWAYS), clampf(rad_to_deg(atan2(at.y, Vector2(at.x, at.z).length())), DOWN, UP))
	p.look = p.look.lerp(want, 1.0 - exp(-step * (9.0 if is_wild else 4.5)))
	var nod: float = p.talks * sin(t * 5.2) * 3.0
	var shake := sin(t * 9.0) * 7.0 if is_wild and p.ko == "hold" else 0.0
	p.body.rotation_degrees.y = p.look.x * 0.30
	p.head.rotation_degrees = Vector3(-p.look.y * 0.85 + nod, p.look.x * 0.70 + shake, sin(t * 0.9) * 3.0)
	# Forward when it gets exciting, back when it takes them by surprise.
	var lean := -9.0 if p.startled > STARTLED * 0.5 else 4.0 if is_wild else 2.0 + 2.5 * sin(t * 0.7)
	p.lean = lerpf(p.lean, lean, 1.0 - exp(-step * 10.0))
	p.body.rotation_degrees.x = p.lean
	var up := absf(sin(t * 8.0)) * 0.10 + 0.16 if is_wild and p.ko in ["arms", "hold"] else 0.0
	p.root.position.y = lerpf(p.root.position.y, p.home.y + up, 1.0 - exp(-step * 12.0))
	for i in 2:
		_reach(p, p.arms[i], i, t, is_wild, step)


func _reach(p: Dictionary, arm: Dictionary, i: int, t: float, is_wild: bool, step: float) -> void:
	var how: String = p.ko if is_wild else "talk" if p.talks > 0.5 and int(t * 0.45 + i) % 2 == 0 else "rest"
	var up: Vector3 = ARMS[how][0]
	var fore: Vector3 = ARMS[how][1]
	match how:
		"talk":
			up += Vector3(sin(t * 4.1) * 7.0, 0, 0)
			fore += Vector3(sin(t * 5.7) * 14.0, sin(t * 3.3) * 14.0, 0)
		"arms":
			up += Vector3(sin(t * 13.0 + i * 1.4) * 12.0, 0, 0)
			fore += Vector3(sin(t * 13.0 + i * 1.4 - 0.8) * 16.0, 0, 0)
		"slam":
			up += Vector3(-52.0 * maxf(sin(t * 12.0 + i * PI), 0.0), 0, 0)
			fore += Vector3(-30.0 * maxf(sin(t * 12.0 + i * PI), 0.0), 0, 0)
	var share := 1.0 - exp(-step * (16.0 if is_wild else 7.0))
	arm.at[0] = arm.at[0].lerp(up, share)
	arm.at[1] = arm.at[1].lerp(fore, share)
	var mirror := Vector3(1, arm.side, arm.side)
	arm.up.rotation_degrees = arm.at[0] * mirror
	arm.fore.rotation_degrees = arm.at[1] * mirror
