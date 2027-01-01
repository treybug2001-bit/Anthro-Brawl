extends RefCounted
## The targets of a course for Break the Targets. Any blow breaks one, and so does whatever somebody throws. A grab does
## not. They hang in the air or go round on a route, and where they are follows from the frame number alone.
##
## In the stage file: "targets": [{x, y}], and those on the move also have a route, a swing or a circle like those of a
## moving platform: see World.way_along().

const Combat := preload("res://sim/combat.gd")

## How far from its middle a target can be hit. It looks a little smaller.
const RADIUS := 6.0
## Whoever breaks one stands still for so many frames, whatever he has done it with.
const FREEZE := 3

var world
## The frame each of them was broken on, or -1.
var broken: Array = []


func _init(w) -> void:
	world = w
	broken = world.data.stage.targets.map(func(_t): return -1)


func left() -> int:
	return broken.count(-1)


## Where this one is on a frame.
func at(i: int, frame: int) -> Vector2:
	var t: Dictionary = world.data.stage.targets[i]
	var spot := Vector2(t.x, t.y)
	return spot + world.way_along(t, frame) if world.moves(t) else spot


## After everybody has moved.
func resolve(frozen: Array) -> void:
	for i in broken.size():
		if broken[i] >= 0:
			continue
		var from := at(i, maxi(world.frame - 1, 0))
		var to := at(i, world.frame)
		for f in world.fighters:
			if frozen[f.index]:
				continue
			for h in f.hitboxes:
				if not world.is_harmless(h.box) and Combat.touching(h.from, h.to, h.box.radius, from, to, RADIUS):
					f.hitlag = maxi(f.hitlag, FREEZE)
					_break(i, to, f, to - h.from if h.to.is_equal_approx(h.from) else h.to - h.from)
					break
			if broken[i] >= 0:
				break
		if broken[i] < 0:
			_meet_flying(i, from, to)


## Does a charge that waits for somebody to run into feel one of them? Then it strikes here as well.
func are_felt_by(f) -> bool:
	for i in broken.size():
		if broken[i] < 0 and f.hitboxes.any(func(h): return h.box.get("touch", false) and Combat.touching(h.from, h.to, h.box.radius, at(i, world.frame), at(i, world.frame), RADIUS)):
			return true
	return false


func _meet_flying(i: int, from: Vector2, to: Vector2) -> void:
	for p in world.projectiles.list:
		if Combat.touching(Vector2(p.px, p.py), Vector2(p.x, p.y), p.box.radius, from, to, RADIUS):
			_break(i, to, world.fighters[p.owner], Vector2(p.vx, p.vy))
			if p.kind in world.projectiles.SMALL:
				world.projectiles.list.erase(p)
			return


func _break(i: int, spot: Vector2, f, way: Vector2) -> void:
	broken[i] = world.frame
	world.events.append({"type": "target", "x": spot.x, "y": spot.y, "target": i, "left": left(), "fighter": f.index, "move": f.move_id, "way": way.normalized()})
