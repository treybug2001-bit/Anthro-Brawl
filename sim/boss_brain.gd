extends RefCounted
## The computer as a boss. Like sim/cpu.gd it holds a controller: think() returns the Pad for this frame. But where that one
## wants to win by whatever works, this one puts on a fight: blows that announce themselves, a rest after each of them in
## which he can be had, and no blocking, dodging or running away.
##
## data/bosses.json, for each boss:
##   plans      what he does when somebody is so far away ("near", either side) and so much higher up ("high"). weight: how
##              often, against the others that fit. behind, shielding: the weight if they stand behind him or hold a shield.
##              rest: frames without a blow after it. then: what he may go straight on to, once he has lost his temper
##   slowest    at level 1, and "best" at level 9: late: frames he sees them late. rest: the rests, times this. miss: how far
##              beside them he leaps at most. chain: how often he goes straight on
##   rage_rest  the rests once he has lost his temper, times this
##   on_rage    what he does first then, and rage_wait: for so many frames before it he only tells them
##   keeps      how close he likes to walk up to them
##   first_wait frames before his first blow

const Pad := preload("res://sim/pad.gd")
const Cpu := preload("res://sim/cpu.gd")
const TIRED_OF := 0.35          # the weight of what he has just done, times this
const GIVES_UP := 90            # frames in which a plan has to have come to its blow
const NEW_LOOK := 9             # frames between two looks round for something to do
const SMALL_STEP := 0.30        # a stick pushed less than this is no push at all
const OTHER_FLOOR := 5.0        # somebody who stands so much higher or lower stands on another floor
const CLIMB_FROM := 14.0        # he jumps from so close to the edge he wants to get up on

var me := 1
var level := 5
var how: Dictionary
var _rng := RandomNumberGenerator.new()
var _late := 12
var _rest := 1.0
var _miss := 0.0
var _chain := 0.5
## Whom he is after: {fighter: [[place, speed, state, grounded], ...]}, newest last.
var _seen := {}
var _target := -1
var _look_again := 0
## What he is about to do, since when, and what he has just done.
var _plan := {}
var _plan_at := 0
var _done := ""
## What he may go straight on to, if it fits.
var _goes_on: Array = []
## No blow before this frame.
var _ready_at := 0
var _was_enraged := false
var _quiet_until := 0
var _struck := false
var _spot := 0.0
var _last = Pad.new()


func _init(index: int, how_good: int, numbers: Dictionary, rng_seed: int) -> void:
	me = index
	level = clampi(how_good, 1, Cpu.BEST)
	how = numbers
	var skill := (level - 1) / float(Cpu.BEST - 1)
	_late = roundi(lerpf(how.slowest.late, how.best.late, skill))
	_rest = lerpf(how.slowest.rest, how.best.rest, skill)
	_miss = lerpf(how.slowest.miss, how.best.miss, skill)
	_chain = lerpf(how.slowest.chain, how.best.chain, skill)
	_ready_at = int(how.first_wait)
	_rng.seed = rng_seed


func think(w):
	_last = _think(w)
	return _last


func _think(w):
	var f = w.fighters[me]
	for q in w.fighters:
		if q != f:
			var all: Array = _seen.get_or_add(q.index, [])
			all.append({"at": Vector2(q.x, q.y), "speed": Vector2(q.vx + q.kx, q.vy + q.ky), "state": q.state, "grounded": q.grounded, "safe": q.is_intangible(), "shield": q.info().get("shield", false)})
			if all.size() > 40:
				all.pop_front()
	if w.versus and w.versus.phase != "play":
		_ready_at = w.frame + int(how.first_wait)
		_plan = {}
		return Pad.new()
	_pick_target(w, f)
	var seen: Dictionary = _seen[_target][maxi(_seen[_target].size() - 1 - _late, 0)]
	if f.enraged and not _was_enraged:
		# Everybody shall know.
		_was_enraged = true
		_quiet_until = w.frame + int(how.rage_wait)
		_set_plan(w, _plan_for(how.on_rage))
		_ready_at = 0
	if f.state in ["attack", "air_attack", "grab"]:
		return _in_a_blow(f, seen)
	if f.state in ["hold", "catch", "pummel"]:
		return _holding(f)
	if f.open_left > 0 or f.hitstun > 0 or f.held_by >= 0:
		# His own fault. He is slow to come to himself, and everybody may use it.
		_ready_at = w.frame + roundi(20 * _rest)
		_plan = {}
		return Pad.new()
	if f.state == "down":
		return Pad.make(0, 1) if f.state_frame > 24 else Pad.new()
	if not f.grounded:
		return _in_the_air(w, f, seen)
	if not f.state in Cpu.CAN_ACT:
		# A jump goes where he leans while he crouches for it.
		return Pad.make(signf(seen.at.x - f.x), 0, Pad.JUMP_X) if f.state == "jumpsquat" else Pad.new()
	return _on_his_feet(w, f, seen)


## He has jumped up to somebody, or fallen off after them.
func _in_the_air(w, f, seen: Dictionary):
	var gap: Vector2 = seen.at - Vector2(f.x, f.y)
	if f.move_id == "" and w.frame >= _ready_at and absf(gap.x) < 30.0 and absf(gap.y) < 14.0 and not seen.safe and f.character.moves.has("nair"):
		_ready_at = w.frame + roundi(30 * _rest)
		return _strike(w, Pad.make(0, 0, Pad.ATTACK))
	return Pad.make(signf(gap.x), 0) if absf(gap.x) > 6.0 else Pad.new()


func _pick_target(w, f) -> void:
	if _target >= 0 and w.frame < _look_again and not w.fighters[_target].state in ["gone", "revive"]:
		return
	_look_again = w.frame + 90 + _rng.randi() % 90
	var best := INF
	for q in w.fighters:
		if q == f or w.versus and (w.versus.are_mates(me, q.index) or w.versus.is_beaten(q.index)):
			continue
		var far: float = absf(q.x - f.x) + _rng.randf() * 30.0 + (400.0 if q.state in ["gone", "revive"] else 0.0)
		if far < best or _target < 0:
			best = far
			_target = q.index
	if _target < 0:
		_target = 1 - mini(me, 1)


# --- What to do ---

func _on_his_feet(w, f, seen: Dictionary):
	var dx: float = seen.at.x - f.x
	var main_floor: Dictionary = w.surfaces[0]
	if f.y < main_floor.y - OTHER_FLOOR and seen.at.y > main_floor.y - OTHER_FLOOR:
		# They are up there and he is down here. A leap would only hit the wall.
		_plan = {}
		var edge: float = clampf(f.x, main_floor.left, main_floor.right)
		var up: bool = absf(edge - f.x) < CLIMB_FROM and _last.buttons == 0
		return Pad.make(signf(edge - f.x), 0, Pad.JUMP_X if up else 0)
	if not _plan.is_empty() and w.frame - _plan_at > GIVES_UP:
		_plan = {}
	if _plan.is_empty() and w.frame >= _ready_at and w.frame % NEW_LOOK == 0 and not seen.state in ["gone", "revive"] and not seen.safe:
		_set_plan(w, _choose(f, seen))
		if _goes_on:
			# Once or not at all.
			_goes_on = []
			if _plan.is_empty():
				_ready_at = w.frame + roundi(30 * _rest)
	if w.frame < _quiet_until:
		_plan_at = w.frame
		return Pad.make(signf(dx) * 0.5, 0) if dx * f.facing < 0.0 and absf(dx) > 2.0 else Pad.new()
	if not _plan.is_empty():
		return _go_for_it(w, f, seen)
	# He walks up to them like somebody who has never had to hurry, and never turns his back.
	if dx * f.facing < 0.0 and absf(dx) > 2.0:
		return Pad.make(signf(dx) * 0.5, 0)
	if seen.grounded and absf(seen.at.y - f.y) > OTHER_FLOOR and absf(dx) > 3.0 and not seen.state in ["gone", "revive"]:
		# Off the edge after them. Back up he leaps.
		return Pad.make(signf(dx), 0)
	if absf(dx) > how.keeps and not seen.state in ["gone", "revive"]:
		return Pad.make(signf(dx) * (0.62 if absf(dx) > how.keeps * 1.6 else 0.45), 0)
	return Pad.new()


func _plan_for(move: String) -> Dictionary:
	var at: int = how.plans.find_custom(func(p): return p.move == move)
	return how.plans[at] if at >= 0 else {}


func _set_plan(w, plan: Dictionary) -> void:
	_plan = plan
	_plan_at = w.frame


## One of the plans that fit where they are, by their weights.
func _choose(f, seen: Dictionary) -> Dictionary:
	var sum := 0.0
	var fits := []
	for p in how.plans:
		var weight := _weight(f, seen, p)
		if weight > 0.0:
			sum += weight
			fits.append([sum, p])
	var at := _rng.randf() * sum
	for one in fits:
		if at <= one[0]:
			return one[1]
	return {}


func _weight(f, seen: Dictionary, p: Dictionary) -> float:
	var near: float = absf(seen.at.x - f.x)
	var high: float = seen.at.y - f.y
	if _goes_on and not p.move in _goes_on:
		return 0.0
	if near < p.near[0] or near > p.near[1] or high < p.high[0] or high > p.high[1] or not f.character.moves.has(p.move):
		return 0.0
	var out: float = p.weight
	if p.has("behind") and (seen.at.x - f.x) * f.facing < -4.0:
		out = p.behind
	if p.has("shielding") and seen.shield:
		out = p.shielding
	return out * (TIRED_OF if p.move == _done else 1.0)


## On the way to it, and then the press.
func _go_for_it(w, f, seen: Dictionary):
	var dx: float = seen.at.x - f.x
	var way := 1.0 if dx >= 0.0 else -1.0
	if _plan.move == "dash_attack":
		if absf(dx) > 34.0 or f.state != "run":
			return Pad.make(way, 0)
		return _strike(w, Pad.make(way, 0, Pad.ATTACK))
	if f.state in ["dash", "run"]:
		return Pad.new()
	if f.facing != int(way) and absf(dx) > 2.0 and not _plan.has("behind") and not _plan.move in ["sspecial", "nspecial"]:
		return Pad.make(way * 0.5, 0)
	if f.state == "turn":
		return Pad.new()
	_spot = (_rng.randf() * 2.0 - 1.0) * _miss
	return _strike(w, _press(_plan.move, way))


func _press(move: String, way: float):
	if move == "uspecial":
		return Pad.make(0, 1, Pad.SPECIAL)
	if move == "ftilt":
		return Pad.make(way * 0.55, 0, Pad.ATTACK)
	return Cpu.press(Cpu.GROUND[move], int(way))


## The button goes down now. If nothing comes of it he tries again on the next look.
func _strike(_w, pad):
	if _last.buttons != 0 or _last.cx != 0 or _last.cy != 0:
		return Pad.new()
	return pad


# --- In the middle of it ---

func _in_a_blow(f, seen: Dictionary):
	if not _plan.is_empty():
		# It has begun. What comes after it is settled now.
		_done = _plan.move
		var rest: float = _plan.rest * _rest * (how.rage_rest if f.enraged else 1.0)
		_ready_at = f.world.frame + int(f.move.get("frames", 40)) + roundi(rest * lerpf(0.8, 1.3, _rng.randf()))
		if f.enraged and _plan.has("then") and _rng.randf() < _chain:
			_ready_at = f.world.frame
			_goes_on = _plan.then
		_plan = {}
	var leap: Dictionary = f.move.get("leap", {})
	if leap.has("stick_x") and f.state_frame <= leap.leap_frame + 1:
		# As far as they will be by the time he comes down.
		var time: float = 2.0 * leap.y / f.move.gravity
		var far: float = seen.at.x + seen.speed.x * 0.5 * time * (0.4 if seen.grounded else 0.2) + _spot - f.x
		var stick := clampf(far / (leap.stick_x * time), -1.0, 1.0)
		return Pad.make(stick if absf(stick) >= SMALL_STEP * 0.5 else 0.0, 0)
	return Pad.new()


func _holding(f):
	if f.state != "hold" or f.state_frame < 10:
		return Pad.new()
	if not _struck:
		_struck = true
		return Pad.make(0, 0, Pad.GRAB)
	if f.state_frame < 16:
		return Pad.new()
	_struck = false
	var pick := _rng.randf()
	return Pad.make(f.facing, 0) if pick < 0.4 else Pad.make(0, -1) if pick < 0.75 else Pad.make(0, 1) if pick < 0.88 else Pad.make(-f.facing, 0)
