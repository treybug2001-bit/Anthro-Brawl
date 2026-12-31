extends RefCounted
## A computer player. It looks at the match and holds a controller like anyone else: think() returns the
## Pad for this frame. It sees the other fighter a few frames late, so it cannot react faster than a person,
## and it knows what its attacks reach from trying each one out in an empty world first.
##
## Levels run from 1 to 9. Higher ones look later, wait less, and block, tech and steer their launches more often.
##
## With more than one opponent it picks one to go after and looks round again every so often. It still watches the
## others: it blocks whoever attacks it, and hits whoever comes within reach. It never goes after a teammate, and where
## teammates can be hurt it holds back the attacks that would hit one, more often the better it is.

const GameData := preload("res://sim/game_data.gd")
const Pad := preload("res://sim/pad.gd")
const Combat := preload("res://sim/combat.gd")
const BEST := 9

## How to ask for each attack: stick, right stick, button. x is toward the way he faces.
const GROUND := {
	"jab": [0.0, 0.0, 0, 0, Pad.ATTACK], "ftilt": [0.55, 0.0, 0, 0, Pad.ATTACK], "utilt": [0.0, 0.58, 0, 0, Pad.ATTACK], "dtilt": [0.0, -0.58, 0, 0, Pad.ATTACK],
	"fsmash": [0.0, 0.0, 1, 0, 0], "usmash": [0.0, 0.0, 0, 1, 0], "dsmash": [0.0, 0.0, 0, -1, 0], "grab": [0.0, 0.0, 0, 0, Pad.GRAB],
	"nspecial": [0.0, 0.0, 0, 0, Pad.SPECIAL], "sspecial": [1.0, 0.0, 0, 0, Pad.SPECIAL], "dspecial": [0.0, -1.0, 0, 0, Pad.SPECIAL],
}
const AIR := {
	"nair": [0.0, 0.0, 0, 0, Pad.ATTACK], "fair": [0.0, 0.0, 1, 0, 0], "bair": [0.0, 0.0, -1, 0, 0], "uair": [0.0, 0.0, 0, 1, 0], "dair": [0.0, 0.0, 0, -1, 0],
}
## And those that are another move in the air than on the floor.
const AIR_ONLY := {"dspecial": [0.0, -1.0, 0, 0, Pad.SPECIAL]}
## Half as wide and as tall as a fighter, for judging whether an attack will reach. Somebody lower than LOW is smaller all over.
const BODY := Vector2(3.0, 8.0)
const LOW := 15.0
## This much more room it leaves around a teammate it could hurt.
const MATE_ROOM := 3.0
const CAN_ACT := ["wait", "walk", "turn", "dash", "run", "skid", "squat", "crouch", "squat_rise", "shield_on", "shield", "shield_off"]
const CAN_ACT_IN_AIR := ["jump", "air_jump", "fall", "platform_drop", "tumble"]

## What each character's attacks reach, learned once: {id: {ground: {}, air: {}, rise}}
static var _known := {}

var level := 5
var me := 1
var _rng := RandomNumberGenerator.new()
## Whom it is after, and when it looks round for somebody else.
var target := -1
var _choose_at := 0
## What it has seen of each of the others, newest last: {fighter: [glimpses]}
var _seen := {}
## Those on its own team.
var _mates: Array = []
var _delay := 12
var _skill := 0.5
## Pads still to come of something that takes several frames.
var _script: Array = []
var _last = Pad.new()
var _plan := "approach"
var _plan_left := 0
## No attack before this frame.
var _ready_at := 0
var _guard_until := 0
## Choices made once for each thing that happens, so that it does not get a new chance every frame.
var _judged := {}
## Nobody should be further out than this. Where the floor goes on past the side lines, it is a little way in from them.
var _edge := 70.0
## Half as wide as the main floor. This is where it waits and backs off to.
var _home := 70.0
## It keeps this far from a side line that it can walk over.
const LINE_ROOM := 18.0
## When anybody last touched anybody, and what it tried last. After this long without a touch it stops trying the same thing.
var _touched := 0
var _tried := ""
const PATIENCE := 200


func _init(index: int, how_good: int, rng_seed: int) -> void:
	me = index
	level = clampi(how_good, 1, BEST)
	_skill = (level - 1) / float(BEST - 1)
	_delay = roundi(lerpf(26.0, 6.0, _skill))
	_rng.seed = rng_seed


# --- Learning ---

## Tries every attack in an empty world and notes where and when it can hit.
static func learn(data, character: Dictionary) -> Dictionary:
	if _known.has(character.id):
		return _known[character.id]
	var out := {"ground": {}, "air": {}, "rise": 0.0}
	for name in GROUND:
		if character.moves.has(name) or name == "dspecial" and character.moves.has("shine"):
			_try_out(data, character, name, GROUND[name], out.ground, false)
	for name in AIR:
		if character.moves.has(name):
			_try_out(data, character, name, AIR[name], out.air, true)
	for name in AIR_ONLY:
		if character.moves.get(name, {}).has("air_move") or character.moves.get(name, {}).has("mash"):
			_try_out(data, character, name, AIR_ONLY[name], out.air, true)
	if character.moves.has("uspecial"):
		var w = _empty_world(data, character, true)
		var f = w.fighters[0]
		var from: float = f.y
		for i in 90:
			w.step([Pad.make(0, 1, Pad.SPECIAL if i == 0 else 0)])
			out.rise = maxf(out.rise, f.y - from)
	_known[character.id] = out
	return out


static func _empty_world(data, character: Dictionary, in_air: bool):
	# Loaded late, as the world does not know about computer players either.
	var w = load("res://sim/world.gd").new(data)
	var f = w.add_fighter(character)
	if in_air:
		f.y = 100.0
		f.x = 0.0
	else:
		f.x = -20.0
		f.y = 0.0
		f._stand_on(0)
		f._set_state("wait", 0)
	f.facing = 1
	return w


static func _try_out(data, character: Dictionary, name: String, how: Array, into: Dictionary, in_air: bool) -> void:
	var w = _empty_world(data, character, in_air)
	var f = w.fighters[0]
	var from := Vector2(f.x, f.y)
	var began: float = f.x
	var reach := Rect2()
	var note := {"first": 0, "last": 0, "damage": 0.0, "kbg": 0.0, "bkb": 0.0, "end": 0, "grab": name == "grab", "reach": Rect2(), "carry": 0.0, "takes": false, "also": []}
	for i in 80:
		w.step([press(how, 1) if i == 0 else Pad.new()])
		if i == 0:
			note.end = f.move.get("iasa", 0)
		if f.move_id != name and f.move_id != "" and character.moves.get(name, {}).has("air_move") and not f.move_id in note.also:
			# One press, but these are what gets stale.
			note.also.append(f.move_id)
		if f.move.is_empty() or i > 40 and note.first > 0 and f.hitboxes.is_empty():
			break
		if in_air and not name in AIR_ONLY:
			from = Vector2(f.x, f.y)
		for h in f.hitboxes:
			var r: Vector2 = Vector2.ONE * h.box.radius
			var box := Rect2(h.to - from - r, r * 2.0)
			reach = box if note.first == 0 else reach.merge(box)
			if note.first == 0:
				note.first = i + 1
			note.last = i + 1
			# What feels its way to somebody counts as the blow that follows, and a grab that goes straight on as its throw.
			var blow: Dictionary = character.moves[f.move.strike.move].hitboxes[0] if h.box.get("touch", false) else h.box
			if f.move.has("snatch") and h.box.get("grab", false):
				blow = character.moves[f.move.snatch.move].throw
				note.takes = true
				note.also = [f.move.snatch.move]
			if blow.get("damage", 0.0) > note.damage:
				note.damage = blow.damage
				note.kbg = blow.get("kbg", 0.0)
				note.bkb = blow.get("bkb", 0.0)
	note.reach = reach
	# How far on it takes him, if nobody is in the way: a leap must not end beyond the edge.
	for i in 60:
		if f.grounded:
			break
		w.step([Pad.new()])
	note.carry = f.x - began
	if note.first > 0:
		into[name] = note


static func press(how: Array, side: int):
	var p = Pad.make(how[0] * side, how[1], how[4])
	p.cx = how[2] * side * 80
	p.cy = how[3] * 80
	return p


# --- Every frame ---

func think(w) -> Variant:
	var f = w.fighters[me]
	if w.versus and w.versus.is_beaten(me):
		return Pad.new()
	_home = w.surfaces[0].right
	_edge = w.blast.right - LINE_ROOM if w.closed else _home
	if w.events.any(func(e): return e.type in ["hit", "shield", "grab", "ko"]):
		_touched = w.frame
	_mates = range(w.fighters.size()).filter(func(i): return w.versus != null and w.versus.are_mates(me, i))
	for other in w.fighters:
		if other != f:
			_look(other)
	_pick_target(w, f)
	var q = w.fighters[target]
	# Whoever has just hit somebody knows where they are going. Better players make more of it.
	var following: bool = q.info().get("stun", false) and w.reports.get(target, {}).get("attacker", -1) == me and _judge("follow %d %d" % [target, q.state_count], lerpf(0.15, 0.95, _skill))
	if following:
		_ready_at = mini(_ready_at, w.frame)
	var pad = _choose(w, f, q, _seen[target][-1] if following else _glimpse(target))
	_last = pad
	return pad


func _look(q) -> void:
	var all: Array = _seen.get_or_add(q.index, [])
	all.append({"who": q.index, "at": Vector2(q.x, q.y), "speed": Vector2(q.vx + q.kx, q.vy + q.ky), "state": q.state, "count": q.state_count, "frame": q.state_frame,
		"move": q.move, "facing": q.facing, "grounded": q.grounded, "safe": q.is_intangible(), "percent": q.percent, "ledge": q.ledge >= 0, "tall": q.a.ecb_height})
	if all.size() > 40:
		all.pop_front()


## A fighter as it sees him by now, a few frames late.
func _glimpse(who: int) -> Dictionary:
	return _seen[who][maxi(_seen[who].size() - 1 - _delay, 0)]


## Stays after the same one for a while, unless he is gone or somebody else becomes much more tempting.
func _pick_target(w, f) -> void:
	if w.fighters.size() == 2:
		target = 1 - me
		return
	if target >= 0 and w.frame < _choose_at and not w.fighters[target].state in ["gone", "revive"]:
		return
	_choose_at = w.frame + 40 + _rng.randi() % 50
	var best := -INF
	var to: int = target if target >= 0 else range(1, w.fighters.size()).map(func(n): return (me + n) % w.fighters.size()).filter(func(i): return not i in _mates)[0]
	for q in w.fighters:
		if q == f or q.index in _mates or w.versus and w.versus.is_beaten(q.index):
			continue
		var pull := _temptation(w, f, q) + _rng.randf() * 16.0
		if pull > best:
			best = pull
			to = q.index
	target = to


## How much it wants to go after this one. In units of distance, more or less.
func _temptation(w, f, q) -> float:
	var seen := _glimpse(q.index)
	var off: Vector2 = seen.at - Vector2(f.x, f.y)
	var out := -off.length()
	if q.index == target:
		out += 20.0
	# He asked for it.
	if f.hit_by == q.index and f.hit_age < 180:
		out += 25.0
	out += minf(seen.percent, 150.0) * 0.12
	if seen.safe or seen.ledge or absf(seen.at.x) > _edge:
		out -= 45.0
	if seen.state in ["gone", "revive"]:
		out -= 400.0
	# Somebody else is already busy with him. Leaves him alone more often than not, or everyone would chase the same one.
	for other in w.fighters:
		if other != f and other != q and Vector2(other.x, other.y).distance_to(Vector2(q.x, q.y)) < minf(off.length(), 24.0):
			# And next to a teammate there is no room to swing where that hurts him.
			out -= 60.0 if other.index in _mates and w.can_hurt(me, other.index) else 22.0
	return out


## True with this chance, but always the same answer for the same thing.
func _judge(what: String, chance: float) -> bool:
	if not _judged.has(what):
		if _judged.size() > 60:
			_judged.clear()
		_judged[what] = _rng.randf() < chance
	return _judged[what]


func _choose(w, f, q, seen: Dictionary):
	if f.state == "gone" or (w.versus and w.versus.phase != "play"):
		_script.clear()
		return Pad.new()
	var busy = _when_hit(w, f)
	if busy != null:
		_script.clear()
		return busy
	if not _script.is_empty():
		return _script.pop_front()
	if f.state == "revive":
		return Pad.make(_way(-f.x) if f.state_frame > 50 + _rng.randi() % 60 else 0.0, 0)
	if f.ledge >= 0:
		return _on_ledge(f, seen)
	if f.info().get("carry", false):
		return _carrying(f, w.fighters[f.holding] if f.holding >= 0 else q)
	if f.state in ["hold", "catch", "pummel"]:
		return _holding(f, w.fighters[f.holding] if f.holding >= 0 else q)
	if not f.grounded and (absf(f.x) > _edge + 0.5 or f.y < -1.0 and not w.closed):
		return _recover(w, f)
	return _play(w, f, q, seen)


func _way(v: float) -> float:
	return -1.0 if v < 0.0 else 1.0


## Everything he cannot choose the time for: held, dizzy, struck, tumbling, down.
func _when_hit(w, f) -> Variant:
	var every := roundi(lerpf(14.0, 4.0, _skill))
	if f.held_by >= 0 or f.state == "dizzy":
		return Pad.make(0, 0, Pad.ATTACK if w.frame % every < every / 2 else 0)
	if f.hitlag > 0:
		if f.pending_launch.is_empty():
			return Pad.make(0, 0, Pad.SHIELD_L) if f.info().get("shield", false) else null
		if _judge("di %d" % f.state_count, lerpf(0.1, 0.9, _skill)):
			var stick: Vector2 = w._best_di(f)
			return Pad.make(stick.x, stick.y)
		return Pad.new()
	if f.info().get("tech", false) and f.vy + f.ky < 0.0:
		# Shield just before the floor, once, and mostly rolling.
		var near: bool = f._find_landing(f.x + (f.vx + f.kx) * 5.0, f.y + (f.vy + f.ky) * 5.0) >= 0
		if near and _judge("tech %d" % f.state_count, lerpf(0.05, 0.85, _skill)):
			return Pad.make([-1.0, 0.0, 1.0][w.frame / 8 % 3], 0, Pad.SHIELD_L if _last.buttons == 0 else 0)
	if f.state == "down":
		if f.state_frame < lerpf(40.0, 8.0, _skill):
			return Pad.new()
		return [Pad.make(0, 1), Pad.make(1, 0), Pad.make(-1, 0), Pad.make(0, 0, Pad.ATTACK)][_rng.randi() % 4]
	return Pad.new() if f.hitstun > 0 else null


func _on_ledge(f, seen: Dictionary):
	if f.state != "ledge_hang" or f.state_frame < lerpf(45.0, 10.0, _skill) + _rng.randi() % 12:
		return Pad.new()
	var close: bool = absf(seen.at.x - f.x) < 26.0
	var pick := _rng.randf()
	if pick < (0.32 if close else 0.04):
		return Pad.make(0, 0, Pad.ATTACK)
	if pick < (0.60 if close else 0.18):
		return Pad.make(0, 0, Pad.SHIELD_L)
	if pick < 0.78:
		return Pad.make(0, 0, Pad.JUMP_X)
	return Pad.make(-_way(f.x), 0)


func _holding(f, q):
	if f.state != "hold" or f.state_frame < 6 + _rng.randi() % 14:
		return Pad.new()
	if q.percent > 35.0 and _judge("pummel %d" % f.state_count, 0.35):
		return Pad.make(0, 0, Pad.GRAB)
	if not f.lift().is_empty() and _judge("lift %d" % f.state_count, 0.55):
		return Pad.make(f.facing, 0)
	# Out over the nearer edge once it might not come back, up or down before that.
	if q.percent > 70.0 or _judge("out %d" % f.state_count, 0.35):
		return Pad.make(_way(f.x), 0)
	return Pad.make(0, 1.0 if _rng.randf() < 0.5 else -1.0)


## With somebody over his head: takes them toward the nearer edge and throws them off it, or throws at once what is
## still too light to stay out there. Never lets them struggle free if he can help it.
func _carrying(f, q):
	if f.state_frame < 5 and f.state == "carry":
		return Pad.new()
	var out: int = 1 if f.x >= 0.0 else -1
	var press: int = Pad.ATTACK if _last.buttons & Pad.ATTACK == 0 else 0
	if q.percent < 60.0 and _judge("carry %d" % q.state_count, 0.5):
		return Pad.make(0, 1.0 if q.percent > 20.0 else -1.0, press)
	if absf(f.x) > _edge - 14.0 or q.hold_left < 24:
		return Pad.make(out, 0, press if f.facing == out else 0)
	return Pad.make(out, 0)


# --- Coming back ---

func _recover(w, f):
	var side := _way(f.x)
	var out: float = absf(f.x) - _edge
	var home := -side
	if out < 0.0 and f.y < -1.0:
		# Under the stage. Out from there first.
		home = side
	if f.state == "helpless" or not f.state in CAN_ACT_IN_AIR:
		return Pad.make(home, 0)
	if w.closed:
		# There is a floor down there. All that matters is not to drift over the line.
		var going: bool = (f.vx + f.kx) * side > 1.0 and f.jumps_used < int(f.a.max_jumps)
		return Pad.make(home, 0, Pad.JUMP_X if going and _last.buttons & Pad.JUMP_X == 0 else 0)
	var rise: float = learn(w.data, f.character).rise
	var trip: float = maxf(out, 0.0) / f.a.air_speed
	var low: float = f.y + f.vy - f.a.fall_speed * 0.7 * maxf(trip - 6.0, 0.0)
	if f.vy < 0.0 and f.jumps_used < int(f.a.max_jumps) and (low < -14.0 or f.y < -8.0) and _judge("late %d" % f.state_count, lerpf(0.75, 1.0, _skill)):
		return Pad.make(home, 0, Pad.JUMP_X if _last.buttons & Pad.JUMP_X == 0 else 0)
	var charge: Dictionary = f.character.moves.get("sspecial", {})
	if charge.has("snatch") and out > 34.0 and f.vy < 0.0 and f.y > -24.0 and f.jumps_used >= int(f.a.max_jumps) and not f.special.is_used_up("sspecial"):
		# A long way out: his charge takes him most of it.
		return Pad.make(home, 0, Pad.SPECIAL if _last.buttons & Pad.SPECIAL == 0 else 0)
	var spin: Dictionary = f.character.moves.get("dspecial", {}).get("mash", {})
	if not spin.is_empty() and f.vy < 0.0 and f.jumps_used >= int(f.a.max_jumps) and out > 14.0 and f.y < 14.0 and f.y > -rise * 0.7 and not f.special.is_used_up("dspecial_mash") and _judge("spin %d" % f.state_count, lerpf(0.3, 1.0, _skill)):
		# His tornado first: with the button hammered it carries him most of the way, and the punch is still there after it.
		_script.append(Pad.make(0, -1, Pad.SPECIAL))
		for i in 48:
			_script.append(Pad.make(home, 0, Pad.SPECIAL if i % 5 == 4 else 0))
		return Pad.make(0, 0)
	if f.vy < 0.0 and f.jumps_used >= int(f.a.max_jumps) and (f.y < -rise * 0.55 or low < -rise * 0.8) and not f.special.is_used_up("uspecial") and f.character.moves.has("uspecial"):
		# The stick then stays where it is, as some pick their way only as they go.
		var to: Vector2 = Vector2(side * (_edge + 1.5), 1.0) - Vector2(f.x, f.y)
		var aim := to.normalized()
		if aim.y < 0.62:
			aim = Vector2(_way(aim.x) * 0.75, 0.66)
		_script.append(Pad.make(aim.x * 0.6, maxf(aim.y, 0.8), Pad.SPECIAL))
		for i in 60:
			_script.append(Pad.make(aim.x, aim.y))
		return Pad.make(0, 0)
	return Pad.make(home, 0)


# --- On the stage ---

func _play(w, f, q, seen: Dictionary):
	if f.state == "shield_stun":
		return _while_blocking(w, f, seen)
	if f.grounded and not f.state in CAN_ACT or not f.grounded and not f.state in CAN_ACT_IN_AIR:
		if f.state == "air_attack" and f.vy < 0.0:
			return Pad.make(clampf((seen.at.x - f.x) / 8.0, -1, 1) if absf(f.x) < _edge - 12.0 else -_way(f.x), 0)
		return _keep_charging(f)
	var guard = _defend(w, f, seen)
	if guard != null:
		return guard
	var all := [seen]
	for i in _seen:
		if i != seen.who and not i in _mates:
			all.append(_glimpse(i))
	for s in all:
		if w.frame >= _ready_at and not s.safe and not s.state in ["gone", "revive"]:
			var attack = _pick_attack(w, f, s)
			if attack != null:
				return attack
	return _move(w, f, seen)


## Smash attacks are let go at once, needles and heavy blows are held for a while.
func _keep_charging(f):
	if f.move.has("stock") and f.special.needles < int(f.move.stock.most):
		return Pad.make(0, 0, Pad.SPECIAL)
	if f.move.get("wind", {}).get("keeps", false) and not f.special.fully_wound():
		return _keep_winding(f)
	return Pad.make(_last.sx / 80.0 if f.state == "jumpsquat" else 0.0, 0)


## A punch that can be put away: winds on while nobody is near, throws it at whoever comes close, and puts it away
## if there is no time for that.
func _keep_winding(f):
	var seen := _glimpse(target)
	var off: Vector2 = seen.at - Vector2(f.x, f.y)
	var coming: float = absf(off.x + seen.speed.x * 10.0)
	if absf(off.x) > 40.0 or absf(off.y) > 26.0 and coming > 14.0:
		return Pad.make(0, 0, Pad.SPECIAL)
	if off.x * f.facing > 0.0 and coming < 17.0 and absf(off.y) < 12.0 and _judge("throw %d" % f.state_count, 0.6):
		return Pad.new()
	return Pad.make(0, 0, Pad.SHIELD_L)


## Blocks an attack it has seen start, and grabs out of the shield.
func _defend(w, f, seen: Dictionary) -> Variant:
	var off: Vector2 = seen.at - Vector2(f.x, f.y)
	if not f.grounded:
		return null
	for i in _seen:
		if not w.can_hurt(i, me):
			continue
		var s := seen if i == seen.who else _glimpse(i)
		var away: Vector2 = s.at - Vector2(f.x, f.y)
		var threat: bool = s.state in ["attack", "air_attack"] and not s.move.is_empty() and absf(away.x) < 26.0 and absf(away.y) < 24.0
		if threat and _judge("block %d %d" % [i, s.count], lerpf(0.05, 0.62, _skill)):
			if s.move.has("snatch"):
				# A shield does not stop that one. Over him, then.
				_guard_until = 0
				return _jump(0.0, true) if f.state in CAN_ACT and s.frame < 30 and away.x * s.facing < 0.0 else null
			_guard_until = w.frame + 14
	if w.frame >= _guard_until or f.shield_hp < 16.0:
		if f.info().get("shield", false) and absf(off.x) < 11.0 and absf(off.y) < 8.0 and _rng.randf() < 0.7:
			return _grab_toward(f, _way(off.x))
		return null
	if f.state == "shield" and _judge("roll %d" % seen.count, lerpf(0.03, 0.14, _skill)):
		# Out from under it: away from him, or past him where there is no room left.
		_guard_until = 0
		var out := -_way(off.x)
		return Pad.make(out if absf(f.x + out * f.a.roll_x) < _edge - 6.0 else -out, 0, Pad.SHIELD_L)
	var known: Dictionary = f.character.moves.get("dspecial", {})
	if known.has("counter") and f.state in ["wait", "walk", "crouch"] and _judge("counter %d" % seen.count, 0.3):
		_guard_until = 0
		return Pad.make(0, -1, Pad.SPECIAL)
	return Pad.make(0, 0, Pad.SHIELD_L)


## A blocked hit still holds him. What he wants to do next he may press already.
func _while_blocking(w, f, seen: Dictionary):
	var off: Vector2 = seen.at - Vector2(f.x, f.y)
	_guard_until = maxi(_guard_until, w.frame + 6)
	if f.shield_stun <= 2 and seen.grounded and absf(off.x) < 11.0 and _judge("punish %d" % f.state_count, lerpf(0.05, 0.6, _skill)):
		return _grab_toward(f, _way(off.x))
	return Pad.make(0, 0, Pad.SHIELD_L)


## A grab to this side. With the stick behind him he turns round as he reaches out.
func _grab_toward(f, side: int):
	return Pad.make(0.45 * side if side != f.facing else 0.0, 0, Pad.GRAB)


## The attack that will reach the other one and does the most good, or null.
func _pick_attack(w, f, seen: Dictionary) -> Variant:
	var known: Dictionary = learn(w.data, f.character)
	var attacks: Dictionary = known.ground if f.grounded else known.air
	var best := ""
	var best_worth := 0.0
	var best_side := 1
	var helpless: bool = seen.state in ["dizzy", "shield_break"]
	var body: Vector2 = BODY * minf(1.0, seen.tall / LOW)
	for name in attacks:
		if name == "grab" and (not seen.grounded or seen.state in ["down", "knockdown", "launched", "tumble"]):
			continue
		if f.state in ["dash", "run"] and not name in ["grab", "sspecial", "dspecial", "usmash", "fsmash"]:
			continue
		if f.state in ["shield_on", "shield", "shield_off"] and not name in ["grab"]:
			continue
		var m: Dictionary = attacks[name]
		if m.first > 30 and not helpless:
			continue
		if name == _tried and w.frame - _touched > PATIENCE:
			continue
		# Where he will be by then, if he goes on as he was seen.
		var lead: float = m.first + _delay * 0.5
		var to: Vector2 = seen.at + seen.speed * lead * Vector2(0.8, 0.5) - Vector2(f.x, f.y)
		if w.closed:
			to.y = maxf(to.y, w.floor_under(seen.at.x, seen.at.y) - f.y)
		else:
			to.y = maxf(to.y, -f.y if f.y > 0.0 and absf(seen.at.x) < _edge else to.y)
		if not f.grounded:
			to -= Vector2(f.vx, maxf(f.vy - f.a.gravity * m.first * 0.5, -f.a.fall_speed)) * m.first
		for side in ([1, -1] if f.grounded and not f.state in ["dash", "run"] else [f.facing]):
			var reach: Rect2 = m.reach
			if side < 0:
				reach.position.x = -reach.end.x
			if not reach.intersects(Rect2(to.x - body.x, to.y, body.x * 2.0, body.y * 2.0)):
				continue
			if f.grounded and absf(m.carry) > 20.0 and absf(f.x + m.carry * side) > _edge - 4.0:
				continue
			var worth := _worth(f, m, name, seen) * float(f.character.get("computer", {}).get(name, 1.0))
			worth *= _rng.randf_range(lerpf(0.2, 0.75, _skill), 1.0)
			if _would_hit_a_mate(w, f, m, reach) and _judge("spare %d" % f.state_count, lerpf(0.3, 0.97, _skill)):
				continue
			if worth > best_worth:
				best = name
				best_worth = worth
				best_side = side
	if best == "":
		return null
	_tried = best
	_ready_at = w.frame + roundi(lerpf(70.0, 6.0, _skill)) + _rng.randi() % roundi(lerpf(60.0, 14.0, _skill))
	if _rng.randf() < lerpf(0.45, 0.04, _skill):
		# Did not see the chance.
		return null
	var how: Array = GROUND[best] if f.grounded else AIR_ONLY[best] if best in AIR_ONLY else AIR[best]
	if best == "grab":
		return _grab_toward(f, best_side)
	if f.grounded and best_side != f.facing and best in ["jab", "dtilt", "usmash", "dsmash", "nspecial", "dspecial"]:
		# These do not turn him around, so he turns first.
		_script.append(press(how, best_side))
		return Pad.make(0.45 * best_side, 0)
	return press(how, best_side if f.grounded else f.facing)


## Is a teammate where this attack goes, or will he be there before it is over? Only matters where it would hurt him.
func _would_hit_a_mate(w, f, m: Dictionary, reach: Rect2) -> bool:
	for i in _mates:
		if not w.can_hurt(me, i) or w.versus.is_beaten(i):
			continue
		var seen: Dictionary = _seen[i][-1]
		for t in [0, m.first, m.last]:
			var off: Vector2 = seen.at + seen.speed * t * Vector2(1.0, 0.5) - Vector2(f.x, f.y)
			if not f.grounded:
				off -= Vector2(f.vx, f.vy) * t
			if reach.intersects(Rect2(off.x - BODY.x, off.y, BODY.x * 2.0, BODY.y * 2.0).grow(MATE_ROOM)):
				return true
	return false


## Does a teammate stand between him and the one he wants to throw something at?
func _mate_in_the_way(w, f, off: Vector2) -> bool:
	return _mates.any(func(i):
		var to: Vector2 = _seen[i][-1].at - Vector2(f.x, f.y)
		return w.can_hurt(me, i) and to.x * off.x > 0.0 and absf(to.x) < absf(off.x) + 12.0 and absf(to.y) < BODY.y * 2.0)


## Damage, what it takes to do it, and whether it would finish him.
func _worth(f, m: Dictionary, name: String, seen: Dictionary) -> float:
	var worth: float = 6.0 + m.damage
	if name == "nspecial" and f.special.fully_wound():
		# Everything he has put into it.
		var hit: Dictionary = f.character.moves[f.character.moves.nspecial.wind.move]
		var all: float = hit.wound.damage[-1] + hit.hitboxes[0].damage
		return 14.0 + all + (14.0 if Combat.knockback(seen.percent + all, all, 95.0, hit.hitboxes[0].kbg + hit.wound.kbg[-1], hit.hitboxes[0].bkb) > 125.0 else 0.0)
	if m.grab:
		worth = 24.0 if seen.state in ["shield", "shield_on", "shield_stun"] else 9.0
	else:
		var kb := Combat.knockback(seen.percent + m.damage, m.damage, 95.0, m.kbg, m.bkb)
		var smash: bool = name.ends_with("smash")
		if kb > 125.0:
			worth += 14.0
		elif smash:
			# Too slow to follow up on. Those are for the end.
			worth *= 0.55
		elif kb < 85.0 and m.end - m.first < 30:
			# Light and quick: the next one may connect too.
			worth *= 1.35
		if seen.state in ["shield", "shield_on", "shield_stun"]:
			worth *= 1.4 if m.takes else 0.35
	worth *= 1.0 - 0.012 * m.first
	worth *= 1.0 - 0.10 * f.stale.count(name)
	for id in m.also:
		worth *= 1.0 - 0.16 * mini(f.stale.count(id), 4)
	return worth


# --- Moving about ---

func _move(w, f, seen: Dictionary):
	var off: Vector2 = seen.at - Vector2(f.x, f.y)
	var toward := _way(off.x)
	_plan_left -= 1
	if _plan_left <= 0:
		_make_plan(f, seen, off)
	if not f.grounded:
		return _drift(f, seen, off)
	var away: bool = seen.ledge or absf(seen.at.x) > _edge or seen.safe
	if away:
		# Waits for him a little way in from the edge, or keeps out of reach while he cannot be hit.
		var spot: float = _way(seen.at.x) * (_home - 22.0)
		if seen.safe and not seen.ledge:
			spot = f.x - toward * 25.0 if absf(off.x) < 34.0 else f.x
		return _go_to(f, clampf(spot, -_home + 14.0, _home - 14.0))
	if off.y > 14.0 and absf(off.x) < 30.0 and seen.state in ["launched", "hurt_air", "tumble"] and seen.speed.y < 1.5:
		return _jump(toward, off.y > 30.0)
	if off.y > 15.0 and absf(off.x) < 34.0 and seen.grounded or off.y > 24.0 and absf(off.x) < 20.0:
		return _jump(toward if absf(off.x) > 6.0 else 0.0, true) if _rng.randf() < lerpf(0.03, 0.14, _skill) else _go_to(f, f.x + clampf(off.x, -10.0, 10.0))
	if off.y < -12.0 and f._on_platform():
		if f.state in ["squat", "crouch"]:
			return Pad.make(0, 0) if _last.sy < 0 else Pad.make(0, -1)
		return Pad.make(0, -1 if _last.sy == 0 else 0)
	match _plan:
		"wait":
			return Pad.make(0.42 * toward if f.facing != toward else 0.0, 0)
		"back":
			return _go_to(f, clampf(f.x - toward * 30.0, -_home + 16.0, _home - 16.0))
		"shoot":
			_plan_left = 0
			if f.facing != toward:
				return Pad.make(0.42 * toward, 0)
			return _shoot(f) if not _mate_in_the_way(w, f, off) else _go_to(f, seen.at.x - toward * 5.0)
		"wind":
			_plan_left = 0
			return Pad.make(0.42 * toward, 0) if f.facing != toward else Pad.make(0, 0, Pad.SPECIAL)
		"hop":
			if absf(off.x) < 44.0 and f.state in ["wait", "walk", "dash", "run"]:
				_plan_left = 0
				return _jump(toward, false)
	return _go_to(f, seen.at.x - toward * 5.0)


func _make_plan(f, seen: Dictionary, off: Vector2) -> void:
	_plan_left = 12 + _rng.randi() % roundi(lerpf(60.0, 28.0, _skill))
	var pick := _rng.randf()
	var m: Dictionary = f.character.moves.get("nspecial", {})
	var taste: Dictionary = f.character.get("computer", {})
	if absf(off.x) > taste.get("shoot_from", 45.0) and (m.has("shots") or m.has("stock")) and pick < taste.get("shoot", 0.45) and seen.grounded:
		_plan = "shoot"
	elif absf(off.x) > 55.0 and m.get("wind", {}).get("keeps", false) and not f.special.fully_wound() and pick < 0.40:
		_plan = "wind"
	elif pick < lerpf(0.5, 0.10, _skill) + taste.get("wait", 0.0):
		_plan = "wait"
	elif pick < lerpf(0.6, 0.24, _skill):
		_plan = "back"
	elif pick < lerpf(0.75, 0.56, _skill):
		_plan = "hop"
	else:
		_plan = "approach"


## Runs there. A dash needs a fresh push, so the stick lets go first where it has to.
func _go_to(f, x: float):
	var gap: float = x - f.x
	if absf(gap) < 4.0:
		return Pad.new()
	var way := _way(gap)
	if f.state in CAN_ACT and _wall_ahead(f, way, absf(gap)):
		return _jump(way, f._rise_from(f.a.short_hop_speed) < 16.0)
	if f.state in ["squat", "crouch", "shield_on", "shield", "shield_off", "skid"]:
		return Pad.new()
	if absf(gap) < 11.0 and not f.state in ["dash", "run"]:
		return Pad.make(0.5 * way, 0)
	if f.state in ["wait", "walk", "turn", "squat_rise"] and _last.sx != 0:
		return Pad.new()
	return Pad.make(way, 0)


## Is there something to climb between him and where he wants to go, and is he close to it?
func _wall_ahead(f, way: float, far: float) -> bool:
	for s in f.world.solids:
		if s.top > f.y + 1.0 and f._width_against(s, f.y) > 0.0:
			var off: float = ((s.left if way > 0.0 else s.right) - f.x) * way
			if off > 0.0 and off < minf(far, 9.0 + 6.0 * absf(f.vx)):
				return true
	return false


## Jump is held for the whole of the jumpsquat for a full hop, and let go at once for a short one.
func _jump(way: float, high: bool):
	for i in (12 if high else 0):
		_script.append(Pad.make(way, 0, Pad.JUMP_X))
	return Pad.make(way, 0, Pad.JUMP_X)


func _drift(f, seen: Dictionary, off: Vector2):
	var x := clampf(off.x / 10.0, -1.0, 1.0)
	if absf(f.x) > _edge - 8.0 and f.x * x > 0.0:
		x = -_way(f.x)
	if off.y > 14.0 and f.vy < 0.0 and f.jumps_used < int(f.a.max_jumps) and absf(off.x) < 22.0 and _rng.randf() < lerpf(0.02, 0.10, _skill):
		return Pad.make(x, 0, Pad.JUMP_X)
	if f.vy < 0.0 and f.vy > -1.0 and off.y < 4.0 and not f.fast_falling and absf(f.x) < _edge - 4.0 and _judge("fast %d" % f.state_count, 0.5 * _skill):
		return Pad.make(0, -1 if _last.sy == 0 else 0)
	return Pad.make(x, 0)


func _shoot(f):
	var m: Dictionary = f.character.moves.nspecial
	var taps := 1 + _rng.randi() % 3 if m.has("shots") else 1
	var hold: int = 2 if m.has("shots") else 12 + _rng.randi() % 50
	for t in taps:
		for i in hold:
			_script.append(Pad.make(0, 0, Pad.SPECIAL))
		for i in 10:
			_script.append(Pad.new())
	return Pad.new()
