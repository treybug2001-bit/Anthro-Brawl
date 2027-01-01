extends RefCounted
## Decides what the camera frames. Decoration only: it reads the fighters and changes nothing.
## Works in game units on the plane of play. main.gd turns the result into a 3D camera.
##
## Every fighter gets a box with room around it. The view is at least camera_near_height
## tall, a step wider while anyone is sent flying, and grows until all the boxes fit.
## It opens up quickly and closes in slowly.
## It never shows anything past the blast lines, so a fighter leaves the screen right where
## the line is, and the fire of a knockout comes in from the edge of the picture.

const Knockout := preload("res://view/knockout.gd")

## Room around each fighter's feet: sideways, below, above.
const ROOM := Vector3(24.0, 12.0, 38.0)
## What must never leave the screen: the body itself.
const BODY := Vector3(8.0, 3.0, 21.0)
## The part of the view fighters are kept in, as shares of its size. The percents fill the bottom.
const EDGE := 0.03
const EDGE_BELOW := 0.135
## How long the spot of a knockout stays at the edge of the picture, in frames.
const KO_FRAMES := 42
## On a screen wider than this the view may pass the side lines, but only as far as it must to
## keep both bodies in the picture. Otherwise a launch to the top would lose the one below.
const WIDEST := 16.0 / 9.0
## How far the picture jumps when somebody shakes the floor, and for how many frames.
const QUAKE := 1.5
const QUAKE_FRAMES := 20.0
## A knockout pushes the picture away from the blast and back, by size (see knockout.gd): how far in game units, how much
## closer it gets for that as a share of its height, and for how many frames. Without coming closer there would be no
## room to move, as nothing past the blast lines may ever show.
const KICKS := [[2.6, 0.020, 16.0], [4.2, 0.034, 21.0], [6.4, 0.052, 28.0]]
## How far below the middle a winner stands, as a share of the picture.
const HERO_LOW := 0.31

## The middle of the view and its height.
var center := Vector2(0.0, 24.0)
var height := 130.0

var c: Dictionary
var blast: Dictionary
var _center_speed := Vector2.ZERO
var _height_speed := 0.0
## Recent knockouts: {at, left}, where they happened and how many frames they stay framed.
var knockouts: Array = []
## The pushes that are not over yet: {way, size, age}
var _kicks: Array = []
var _bodies := Rect2()
## On a course for Break the Targets: how high the picture is at least, and how much of the way from himself to a view of
## the whole course it is, 0 to 1. Nobody needs room for an opponent there, but wants to see where to go.
var course := 0.0
var overview := 0.0
## Frames since the floor last shook.
var _shaken := 99


func _init(common: Dictionary, blast_zone: Dictionary) -> void:
	c = common
	blast = blast_zone


## The match has jumped to another moment, where nobody has just been knocked out.
func forget() -> void:
	knockouts.clear()
	_kicks.clear()
	_shaken = 99


## One simulation frame has passed.
func tick(events: Array) -> void:
	for k in knockouts:
		k.left -= 1
	knockouts = knockouts.filter(func(k): return k.left > 0)
	_shaken += 1
	for k in _kicks:
		k.age += 1
	_kicks = _kicks.filter(func(k): return k.age < KICKS[k.size][2])
	for e in events:
		if e.type == "ko":
			var at := Vector2(e.x, e.y)
			knockouts.append({"at": at, "left": KO_FRAMES})
			_kicks.append({"way": -Knockout.inward(at, blast), "size": Knockout.size_of(e, blast), "age": 0})
		elif e.type in ["quake", "roar", "rage"]:
			_shaken = 0


## How far the picture has jumped, in game units. Only up and down, and over after a third of a second.
func jolt() -> float:
	return QUAKE * pow(1.0 - _shaken / QUAKE_FRAMES, 2.0) * cos(_shaken * 1.5) if _shaken < QUAKE_FRAMES else 0.0


## Where the knockouts of the last moments have pushed the picture, in game units, and how much closer it is, as a share.
func kick() -> Vector3:
	var out := Vector3.ZERO
	for k in _kicks:
		var how: Array = KICKS[k.size]
		var left: float = pow(1.0 - k.age / how[2], 2.0)
		var push: Vector2 = k.way * how[0] * left * cos(k.age * 1.25)
		out = Vector3(out.x + push.x, out.y + push.y, maxf(out.z, how[1] * left))
	return out


## The middle of the picture as it is shown, and in z its height.
func shown(aspect: float) -> Vector3:
	if _shaken >= QUAKE_FRAMES and _kicks.is_empty():
		return Vector3(center.x, center.y, height)
	var push := kick()
	# Never so close that somebody is cut off.
	var tall := maxf(height * (1.0 - push.z), minf(height, _height_for(_bodies, aspect)))
	var size := Vector2(tall * aspect, tall)
	var at := _keep_inside(_hold(center + Vector2(push.x, push.y - jolt()), _bodies, size), size)
	return Vector3(at.x, at.y, tall)


func view(aspect: float) -> Rect2:
	var size := Vector2(height * aspect, height)
	return Rect2(center - size * 0.5, size)


## What the camera needs to know about a fighter drawn at this spot.
static func subject(f, at: Vector2) -> Dictionary:
	var flying: bool = f.state == "launched" or f.state == "tumble"
	return {"at": at, "speed": Vector2(f.vx + f.kx, f.vy + f.ky), "flying": flying, "launched": flying or f.info().get("stun", false)}


## subjects come from subject(). close_in is the spot of a hit to move in on, or null.
## A hero is alone in subjects: he has won, and stands large in the lower half of the picture, below the word that says so.
func update(delta: float, subjects: Array, close_in: Variant, aspect: float, hero := false) -> void:
	if subjects.is_empty():
		return
	var need := Rect2()
	var bodies := Rect2()
	var hurry := not knockouts.is_empty()
	var least: float = c.camera_near_height
	for s in subjects:
		if s.flying:
			least = c.camera_launch_height
		var room := _box(s.at, BODY if hero else ROOM)
		if s.launched:
			# Look where the launch is going, so the view is already there when the fighter is.
			hurry = true
			room = room.expand(_inside(s.at + s.speed * c.camera_launch_lead))
		need = room if need == Rect2() else need.merge(room)
		bodies = _box(s.at, BODY) if bodies == Rect2() else bodies.merge(_box(s.at, BODY))
	for k in knockouts:
		need = need.expand(k.at)

	var goal: float = minf(maxf(least if close_in == null else c.camera_ko_height, _height_for(need, aspect)), _tallest(bodies, aspect))
	# Lean toward the middle of the stage, but never so far that a box is cut off.
	var middle := need.get_center()
	var look: Vector2 = Vector2(middle.x * 0.8, middle.y * 0.75 + 14.0) if close_in == null else close_in
	if hero:
		goal = minf(c.camera_win_height, goal)
		look = subjects[0].at + Vector2(0.0, goal * HERO_LOW)
	if course > 0.0 and not hero:
		goal = lerpf(minf(maxf(course, goal), _tallest(bodies, aspect)), _tallest(bodies, aspect), overview)
		look = subjects[0].at + Vector2(0.0, 14.0)
		if overview > 0.0:
			# From the top down to him.
			look = look.lerp(Vector2((blast.left + blast.right) * 0.5, blast.top), overview)
	look = _keep_inside(_hold(look, need, Vector2(goal * aspect, goal)) if overview == 0.0 else look, Vector2(goal * aspect, goal))

	var pan := 0.10 if close_in != null else (0.16 if hurry else 0.30)
	var zoom := 0.10 if close_in != null else (0.14 if goal > height else 0.85)
	if hero:
		pan = 0.35
		zoom = 0.35
	var x := _ease(center.x, look.x, _center_speed.x, pan, delta)
	var y := _ease(center.y, look.y, _center_speed.y, pan, delta)
	var h := _ease(height, goal, _height_speed, zoom, delta)
	center = Vector2(x.x, y.x)
	_center_speed = Vector2(x.y, y.y)
	height = h.x
	_height_speed = h.y

	if overview > 0.0:
		height = goal
		center = look
		_center_speed = Vector2.ZERO
		_height_speed = 0.0
		return
	_bodies = bodies
	# Whatever the easing did, both bodies stay on screen, and the view inside the blast lines.
	height = minf(maxf(height, _height_for(bodies, aspect)), _tallest(bodies, aspect))
	var size := Vector2(height * aspect, height)
	center = _keep_inside(_hold(center, bodies, size), size)


func _box(at: Vector2, room: Vector3) -> Rect2:
	return Rect2(at.x - room.x, at.y - room.y, room.x * 2.0, room.y + room.z)


func _inside(at: Vector2) -> Vector2:
	return Vector2(clampf(at.x, blast.left, blast.right), clampf(at.y, blast.bottom, blast.top))


func _tallest(bodies: Rect2, aspect: float) -> float:
	var wide: float = blast.right - blast.left
	var limit: float = minf(blast.top - blast.bottom, wide / aspect)
	return maxf(limit, minf(_height_for(bodies, aspect), wide / WIDEST)) if aspect > WIDEST else limit


## The nearest center to this one for which a view of this size stays inside the blast lines.
func _keep_inside(at: Vector2, size: Vector2) -> Vector2:
	var spare := (Vector2(blast.right - blast.left, blast.top - blast.bottom) - size).max(Vector2.ZERO) * 0.5
	var middle := Vector2(blast.left + blast.right, blast.bottom + blast.top) * 0.5
	return at.clamp(middle - spare, middle + spare)


## The shortest view that has room for a box between its edges.
func _height_for(box: Rect2, aspect: float) -> float:
	return maxf(box.size.y / (1.0 - EDGE - EDGE_BELOW), box.size.x / aspect / (1.0 - 2.0 * EDGE))


## The nearest center to this one that keeps a box between the edges of a view of this size.
func _hold(at: Vector2, box: Rect2, size: Vector2) -> Vector2:
	var half := Vector2(size.x * (0.5 - EDGE), size.y * (1.0 - EDGE - EDGE_BELOW) * 0.5)
	var lift := Vector2(0.0, size.y * (EDGE_BELOW - EDGE) * 0.5)
	var low := box.end - half - lift
	var high := box.position + half - lift
	return Vector2(clampf(at.x, minf(low.x, high.x), maxf(low.x, high.x)), clampf(at.y, minf(low.y, high.y), maxf(low.y, high.y)))


## A spring that settles without swinging past. Returns the new value and its speed.
func _ease(from: float, to: float, speed: float, time: float, delta: float) -> Vector2:
	var omega := 2.0 / time
	var fade := exp(-omega * delta)
	var off := from - to
	var push := (speed + omega * off) * delta
	return Vector2(to + (off + push) * fade, (speed - omega * push) * fade)
