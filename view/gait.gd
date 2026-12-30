extends RefCounted
## Feet that hold on to the floor. In the simulation a walk is a clip that repeats while the fighter glides along, and his
## feet used to glide with him. Here each foot is put down somewhere and stays there until he has gone past it.
##
## Walking: the steps are made here, as long as his legs allow and as quick as he has to be. The rest of the body follows
## the clip in the same rhythm. Running: the clip runs as it was made, and a foot that touches down is held where it is.
##
## Decoration only: the simulation keeps its own feet. Everything is in the space of the model, in metres.

const FRAME := 1.0 / 60.0
const STRIDES := ["walk", "carry_walk"]
const HOLDS := ["run"]
## A foot is on the floor for this share of two steps, strolling and hurrying.
const ON_FLOOR := [0.60, 0.37]
## Two steps take at least this many frames for a leg of LEG metres, and at most so many times that. Long legs are slower.
const QUICKEST := 19.0
const SLOWEST := 1.9
const LEG := 0.47
## How far the heel comes up behind him and the toes in front of him, in degrees, and how high a foot is carried, in legs.
const HEEL_UP := 48.0
const TOE_UP := 14.0
const LIFT := [0.08, 0.21]
## The furthest an ankle goes ahead of the hip and behind it, in legs, however low he crouches. He also sinks a little into long steps.
const AHEAD := 0.56
const BEHIND := 0.66
const SINK := 0.05
## Sole and floor count as touching this close together. A running foot is never drawn further off than PULL from the clip,
## and one that has to leave the floor early is lifted this high. Both in legs.
const TOUCH := 0.04
const PULL := 0.6
const CLEAR := 0.12

var _flow
## From the ankle to the ball of the foot and to the heel, along the sole, and how high the ankle is above it.
var _toe := 0.16
var _heel := 0.05
var _ankle: float
var _leg: float
var _flat: Array[Basis] = []

var _known := {}
var _clip := ""
var _phase := 0.0
var _cycle := 30.0
var _speed := 0.0
var _way := Vector3.RIGHT
## For each foot. at: where the print of it is on the floor. from, since, tip: where, when and how it was lifted. waits: it
## has not made its first step yet.
var _feet := []
var _shift: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Whether each foot is on the floor.
var stands := [false, false]


func _init(flow) -> void:
	_flow = flow
	_leg = flow.leg_length()
	for i in 2:
		_flat.append(flow.rest_of_foot(i).basis)
	_ankle = flow.rest_of_foot(0).origin.y
	_toe = _ankle / maxf(-_flat[0].y.y, 0.1) * _flat[0].y.x * 0.62
	# Found out before the fight, not at his first step.
	for clip in ["walk", "run"]:
		_facts(clip)


func forget() -> void:
	_clip = ""


static func walks(clip: String) -> bool:
	return clip in STRIDES


## Does the rest of him keep to the rhythm of his feet? Not with somebody on his hands: they are where the simulation has them.
static func sets_the_pace(clip: String) -> bool:
	return clip == "walk"


## Another clip begins. Where his feet are now is where the first step starts from.
func begin(clip: String, speed: Vector3) -> void:
	_clip = clip if clip in STRIDES or clip in HOLDS else ""
	if _clip == "":
		return
	_shift = [Vector3.ZERO, Vector3.ZERO]
	_speed = speed.length()
	if _speed > 0.0005:
		_way = speed / _speed
	if clip in HOLDS:
		return
	var c := _facts(clip)
	_feet = []
	for i in 2:
		var at: Vector3 = _flow.foot_now(i)
		_feet.append({"at": Vector3(at.x, 0.0, at.z), "up": false, "from": Vector3.ZERO, "since": 0.0, "tip": 0.0, "waits": true, "high": maxf(at.y - _ankle, 0.0)})
	# The one further back goes first.
	var first := 0 if _feet[0].at.dot(_way) < _feet[1].at.dot(_way) else 1
	_feet[first].waits = false
	_phase = fposmod(_share() - 0.5 * first, 1.0)
	_cycle = _pace(c)


## 0 when he strolls, 1 when he can hardly walk any faster.
func _hurry() -> float:
	return clampf(_speed / (_leg * 0.22), 0.0, 1.0)


func _share() -> float:
	return lerpf(ON_FLOOR[0], ON_FLOOR[1], _hurry())


## How many frames two steps take at this speed.
func _pace(c: Dictionary) -> float:
	var least := QUICKEST * sqrt(_leg / LEG)
	return clampf((c.front + c.back) / maxf(_speed * _share(), 0.0001), least, least * SLOWEST)


## Where in the clip he is, in seconds.
func time() -> float:
	var c: Dictionary = _facts(_clip)
	return fposmod(c.first + _phase * c.length, c.length)


## One frame further. by is how far the body has come, seen from the model.
func go(by: Vector3) -> void:
	if _clip == "" or by.length() > 0.8:
		return
	var v := by.length()
	_speed = lerpf(_speed, v, 0.35)
	if v > 0.0005:
		_way = by / v
	if _clip in STRIDES:
		_step(by)


func _step(by: Vector3) -> void:
	var c := _facts(_clip)
	var share := _share()
	_cycle = lerpf(_cycle, _pace(c), 0.3)
	var before := _phase
	_phase = fposmod(_phase + 1.0 / _cycle, 1.0)
	# At full speed even the quickest steps are too short for him. The rest is made up for by gliding a little.
	var room: float = c.front + c.back
	var need := _speed * share * _cycle
	var hold := minf(room / maxf(need, 0.0001), 1.0)
	var length := minf(need, room)
	for i in 2:
		var foot: Dictionary = _feet[i]
		var p := fposmod(_phase + 0.5 * i, 1.0)
		var under: Vector3 = c.under[i]
		var to: Vector3 = under + _way * (length * c.front / (c.front + c.back))
		if not foot.up:
			foot.at -= by * hold
			if p < share:
				foot.waits = false
			var behind: float = (under - foot.at).dot(_way)
			if p >= share and not foot.waits or behind > c.back:
				foot.merge({"up": true, "from": foot.at, "since": p, "tip": 0.0 if foot.waits else _tip(p / share), "waits": false}, true)
		elif p < fposmod(before + 0.5 * i, 1.0):
			foot.up = false
			foot.at = to
		if foot.up:
			var from: float = foot.since
			var q := clampf((p - from) / (1.0 - from), 0.0, 1.0)
			# It leaves the floor and comes back to it at the speed the floor has.
			var slope := -by * (1.0 - from) * _cycle * 0.7
			foot.at = foot.from * (2 * q * q * q - 3 * q * q + 1) + slope * (q * q * q - 2 * q * q + q) + to * (3 * q * q - 2 * q * q * q) + slope * (q * q * q - q * q)
		foot.high = move_toward(foot.high, 0.0, 0.03)
		stands[i] = not foot.up


## Where the ankles are to be, and how the soles lie: [[place, turn, does it stand], ...]
func feet() -> Array:
	var c := _facts(_clip)
	var out := []
	var share := _share()
	for i in 2:
		var foot: Dictionary = _feet[i]
		var p := fposmod(_phase + 0.5 * i, 1.0)
		var tip := 0.0
		var high: float = foot.high
		if foot.up:
			var from: float = foot.since
			var q := clampf((p - from) / (1.0 - from), 0.0, 1.0)
			tip = lerpf(foot.tip, -TOE_UP, smoothstep(0.05, 0.95, q)) + 10.0 * sin(PI * minf(q * 2.5, 1.0))
			high += lerpf(LIFT[0], LIFT[1], _hurry()) * _leg * sin(PI * q)
		elif not foot.waits:
			tip = _tip(p / share)
		out.append(_roll(i, foot.at, tip, c.turned[i], high) + [not foot.up])
	return out


## How a standing foot lies on the floor: it lands on the heel and leaves from the toes.
static func _tip(s: float) -> float:
	return HEEL_UP * smoothstep(0.45, 1.0, s) - TOE_UP * (1.0 - smoothstep(0.0, 0.18, s))


## A foot rolls over its heel and over its toes. tip: heel up, in degrees.
func _roll(i: int, at: Vector3, tip: float, turned: float, high: float) -> Array:
	var ahead := Vector3.RIGHT.rotated(Vector3.UP, turned)
	var turn := Basis(ahead.cross(Vector3.DOWN).normalized(), deg_to_rad(tip))
	var on := at + ahead * (_toe if tip > 0.0 else -_heel)
	return [on + turn * (at + Vector3.UP * _ankle - on) + Vector3.UP * high, turn * Basis(Vector3.UP, turned) * _flat[i]]


## How far a running foot is from where the clip has it, held back while it stands. time and rate are the clip's, in frames.
func shifts(time_: float, rate: float, by: Vector3) -> Array[Vector3]:
	var c := _facts(_clip)
	var n: int = c.frames
	var out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		out[i] = _ball(c, i, time_) - _made(c, i, time_)
		var h: Dictionary = c.held[i]
		if h.is_empty() or rate <= 0.0:
			continue
		var fast := maxf(_speed / rate, 0.0001)
		# It stands for as long as the leg can follow.
		var lasts := minf(h.lasts, (c.front + c.back) / fast)
		var since := fposmod(time_ - h.from, n)
		stands[i] = since <= lasts
		if stands[i]:
			_shift[i] -= by * minf(1.0, since / rate) + _ball(c, i, time_) - _ball(c, i, time_ - minf(rate, since))
			_shift[i].y = 0.0
		else:
			# On its way through the air it gets as far ahead as it will be held back.
			var down: float = (_ball(c, i, h.from) - c.under[i]).dot(_way) - _toe
			var lost: float = fast * lasts + (_ball(c, i, h.from + lasts) - _ball(c, i, h.from)).dot(_way)
			var ahead := minf(maxf(lost * 0.5, fast * lasts - c.back - down), c.front - down)
			_shift[i] += (_way * ahead - _shift[i]) * minf(1.0, 2.2 / maxf((n - since) / rate, 1.0))
			# If it had to leave before the clip lifts it, it is lifted here.
			var early: float = h.lasts - lasts
			_shift[i].y = CLEAR * _leg * sin(PI * minf((since - lasts) / (early + 3.0), 1.0)) if early > 0.5 else 0.0
		_shift[i] = _shift[i].limit_length(PULL * _leg)
		out[i] += _shift[i]
	return out


## Where the ball of a foot is. The model is turned toward the camera a little, but his feet go where he goes.
func _ball(c: Dictionary, i: int, time_: float) -> Vector3:
	return c.under[i] + Quaternion(Vector3.RIGHT, _way) * (_made(c, i, time_) - c.under[i])


## The same as the clip has it.
func _made(c: Dictionary, i: int, time_: float) -> Vector3:
	var n: int = c.frames
	var t := fposmod(time_, n)
	var a := int(t)
	return c.balls[i][a % n].lerp(c.balls[i][(a + 1) % n], t - a)


## What there is to know about a clip: found out once.
func _facts(clip: String) -> Dictionary:
	if _known.has(clip):
		return _known[clip]
	var length: float = _flow.length_of(clip)
	var n := roundi(length / FRAME)
	var c := {"length": length, "frames": n, "balls": [[], []], "held": [], "under": [], "turned": []}
	var low := [[], []]
	var ankles := [[], []]
	var hip := [Vector3.ZERO, Vector3.ZERO]
	var lowest := INF
	for t in n:
		for i in 2:
			var foot: Transform3D = _flow.foot_in(clip, i, t * FRAME)
			var turn := foot.basis * _flat[i].inverse()
			var toe := foot.origin + turn * Vector3(_toe, -_ankle, 0.0)
			var heel := foot.origin + turn * Vector3(-_heel, -_ankle, 0.0)
			c.balls[i].append(toe)
			ankles[i].append(foot.origin)
			low[i].append(minf(toe.y, heel.y))
			var joint: Vector3 = _flow.hip_in(clip, i, t * FRAME)
			hip[i] += joint / n
			lowest = minf(lowest, joint.y)
	for i in 2:
		# The foot stands still for as long as the sole is down, and that is once in a round.
		var least := maxf(low[i].min(), 0.0)
		var down := range(n).filter(func(t): return low[i][t] < least + TOUCH)
		var held := {}
		for t in down:
			var lasts := 0
			while lasts < n and (t + lasts + 1) % n in down:
				lasts += 1
			if lasts > held.get("lasts", 0) and lasts < n - 1:
				held = {"from": t, "lasts": lasts}
		c.held.append(held)
		var most := 0
		for t in n:
			if ankles[i][t].x > ankles[i][most].x:
				most = t
		if i == 0:
			c.first = most * FRAME
		var middle: Transform3D = _flow.foot_in(clip, i, fposmod(most + n * 0.25, n) * FRAME)
		var ahead := middle.basis * _flat[i].inverse() * Vector3.RIGHT
		c.turned.append(atan2(-ahead.z, ahead.x))
		c.under.append(Vector3(hip[i].x, 0.0, ankles[i].reduce(func(p, q): return p + q).z / n))
		if i == 0:
			# How far ahead of him and behind him the leg can stand. Behind him the heel is up, which makes it longer.
			var tip := deg_to_rad(HEEL_UP)
			var raised := _ankle * cos(tip) + _toe * sin(tip)
			var out: float = absf(c.under[i].z - hip[i].z)
			var long := _leg * _leg - out * out
			# A runner stands while his hips are low.
			var high: float = (hip[i].y if clip in STRIDES else lowest) - SINK * _leg
			c.front = minf(sqrt(maxf(long - pow(high - _ankle, 2.0), 0.0001)), AHEAD * _leg)
			c.back = minf(sqrt(maxf(long - pow(high - raised, 2.0), 0.0001)), BEHIND * _leg) + _toe - (_toe * cos(tip) - _ankle * sin(tip))
	_known[clip] = c
	return c
