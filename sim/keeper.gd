extends RefCounted
## Takes a picture of the whole simulation and puts it back, for rollback. See net/rollback.gd.
##
## Every variable of the world, the fighters and the match is found by itself, so a new one is kept without anybody
## having to remember it. What is left out is named below: links between objects, numbers from the data files, what
## follows from the frame number, and what is only there for the eyes.

const Pad := preload("res://sim/pad.gd")

const WORLD_OUT := ["data", "report", "fighters", "projectiles", "surfaces", "lift", "solids", "ledges", "blast", "closed", "events", "versus", "targets", "training"]
const FIGHTER_OUT := ["world", "index", "character", "a", "c", "pad", "special", "pose", "history", "errors", "habits"]
const OTHER_OUT := ["world", "f", "fighter", "c", "raw", "list", "cast"]
## Straight out of the data files, and never changed.
const DATA := ["move"]
## Lists of records that are made new every time and hold a link to the data. One level of copying is enough.
const SHAPES := ["hurtboxes", "hitboxes"]

## {script: [names]}
static var _names := {}

var world


func _init(w) -> void:
	world = w


## Nothing in the picture is shared with the running game, except the data files. It is made of plain values only,
## so it can also be sent to somebody else.
func save() -> Array:
	var out := [_read(world, WORLD_OUT), world.ledges.map(func(l): return l.occupant), _read(world.projectiles, OTHER_OUT), _copy_flying(world.projectiles.list)]
	for f in world.fighters:
		var raw = f.pad.raw
		out.append([_read(f, FIGHTER_OUT), _read(f.special, OTHER_OUT), _read(f.pose, OTHER_OUT), _read(f.pad, OTHER_OUT), [raw.sx, raw.sy, raw.cx, raw.cy, raw.buttons]])
	if world.versus:
		out.append(_read(world.versus, OTHER_OUT))
	if world.targets:
		out.append(world.targets.broken.duplicate())
	return out


## Back to how everything was. The same picture can be used again and again.
func restore(kept: Array) -> void:
	_write(world, WORLD_OUT, kept[0])
	for i in world.ledges.size():
		world.ledges[i].occupant = kept[1][i]
	_write(world.projectiles, OTHER_OUT, kept[2])
	world.projectiles.list = _copy_flying(kept[3])
	for i in world.fighters.size():
		var f = world.fighters[i]
		var part: Array = kept[4 + i]
		_write(f, FIGHTER_OUT, part[0])
		_write(f.special, OTHER_OUT, part[1])
		_write(f.pose, OTHER_OUT, part[2])
		_write(f.pad, OTHER_OUT, part[3])
		var raw = Pad.new()
		raw.sx = part[4][0]
		raw.sy = part[4][1]
		raw.cx = part[4][2]
		raw.cy = part[4][3]
		raw.buttons = part[4][4]
		f.pad.raw = raw
	if world.versus:
		_write(world.versus, OTHER_OUT, kept[4 + world.fighters.size()])
		for i in world.fighters.size():
			world.versus.recast(i)
	if world.targets:
		world.targets.broken = kept[-1].duplicate()
	world.place_platforms()


static func names_of(o: Object, left_out: Array) -> Array:
	var script: Script = o.get_script()
	if not _names.has(script):
		_names[script] = o.get_property_list().filter(func(p): return p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in left_out).map(func(p): return StringName(p.name))
	return _names[script]


func _read(o: Object, left_out: Array) -> Array:
	var out := []
	for name in names_of(o, left_out):
		out.append(_copy(name, o.get(name)))
	return out


func _write(o: Object, left_out: Array, values: Array) -> void:
	var names := names_of(o, left_out)
	for i in names.size():
		o.set(names[i], _copy(names[i], values[i]))


static func _copy(name: StringName, v: Variant) -> Variant:
	if not (v is Array or v is Dictionary) or name in DATA:
		return v
	if name in SHAPES:
		return v.map(func(shape): return shape.duplicate())
	return v.duplicate(true)


static func _copy_flying(list: Array) -> Array:
	return list.map(func(p):
		var q: Dictionary = p.duplicate()
		q.hit = p.hit.duplicate()
		return q)
