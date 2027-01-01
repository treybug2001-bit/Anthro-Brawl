extends RefCounted
## The whole simulation. step() advances exactly one frame and never sees a
## clock, a delta or a node. Same inputs in, same state out.

const Fighter := preload("res://sim/fighter.gd")
const Pad := preload("res://sim/pad.gd")
const Combat := preload("res://sim/combat.gd")
const Projectiles := preload("res://sim/projectiles.gd")
const Targets := preload("res://sim/targets.gd")

var data
var frame := 0
var fighters: Array = []
var projectiles = Projectiles.new(self)
## Walkable tops: {left, right, y, platform, dx, dy}. dx and dy are how far it has come since the last frame.
var surfaces: Array = []
## No platform ever rises faster than this.
var lift := 0.0
var solids: Array = []
## Grabbable corners: {x, y, side, occupant}. side is -1 for a left corner.
var ledges: Array = []
var blast: Dictionary
## Does the floor go on past both side lines? Then nobody can fall out below, and the line down there only tells the
## camera how far it may look.
var closed := false

## What happened this frame, for effects: {type, x, y, ...}. Never read back.
var events: Array = []
## The latest hit or grab each fighter has taken, measured for the training readout: {victim: record}. Nothing that
## moves or hits ever reads it back.
var reports: Dictionary = {}
var _latest := -1
## The latest of them all, or nothing. Setting it to {} forgets them all.
var report: Dictionary:
	get:
		return reports.get(_latest, {})
	set(r):
		if r.is_empty():
			reports.clear()
			_latest = -1
		else:
			_latest = r.victim
			reports[_latest] = r
## Settings for fighter 1 as a training dummy. Empty when there is none.
var training: Dictionary = {}
## The match being played, or null in training. See sim/versus.gd.
var versus = null
## What there is to break on a course for Break the Targets, or null anywhere else.
var targets = null
## All knockback times this. A match rule. 1 changes nothing.
var launch_rate := 1.0


func _init(game_data) -> void:
	data = game_data
	blast = data.stage.blast
	for s in data.stage.solids:
		solids.append(s)
		if not s.get("floor", true):
			# Its top is under another one.
			continue
		surfaces.append({"left": float(s.left), "right": float(s.right), "y": float(s.top), "platform": false, "dx": 0.0, "dy": 0.0})
		# Both corners, or only those on the sides that are named: a corner may lie against another block.
		for side in [-1, 1]:
			if s.ledges is bool and s.ledges or s.ledges is Array and float(side) in s.ledges:
				ledges.append({"x": float(s.left if side < 0 else s.right), "y": float(s.top), "side": side, "occupant": -1, "surface": surfaces.size() - 1})
	for p in data.stage.platforms:
		var s := {"left": float(p.left), "right": float(p.right), "y": float(p.y), "platform": true, "dx": 0.0, "dy": 0.0}
		if moves(p):
			s.route = p
			if p.has("swing"):
				lift = maxf(lift, TAU * p.swing.deep / p.swing.frames)
			elif p.has("circle"):
				lift = maxf(lift, TAU * absf(p.circle.radius) / p.circle.frames)
			else:
				for i in p.route.size():
					lift = maxf(lift, 1.5 * (p.route[(i + 1) % p.route.size()][1] - p.route[i][1]) / p.leg_frames)
			_place(s, 0)
		surfaces.append(s)
	if data.stage.has("targets"):
		targets = Targets.new(self)
	closed = surfaces.any(func(s): return not s.platform and s.left <= blast.left and s.right >= blast.right)


# --- Moving platforms ---

static func moves(p: Dictionary) -> bool:
	return p.has("route") or p.has("swing") or p.has("circle")


## Where a platform is on this frame, from the frame number alone. Its route is a list of stops, each
## counted from the place in the stage file. It rests at every stop, sets off gently, and goes round and round.
## Without a route it swings like a pendulum, so far to each side and so much higher there, or goes round in a circle,
## to the right at the top, or to the left if its radius is below zero.
static func way_along(p: Dictionary, at_frame: int) -> Vector2:
	if p.has("swing"):
		var side := sin(TAU * (at_frame + int(p.get("start_frame", 0))) / p.swing.frames)
		return Vector2(p.swing.wide * side, p.swing.deep * side * side)
	if p.has("circle"):
		var turn: float = TAU * (at_frame + int(p.get("start_frame", 0))) / p.circle.frames
		return Vector2(p.circle.radius * sin(turn), absf(p.circle.radius) * cos(turn))
	var each: int = int(p.rest_frames) + int(p.leg_frames)
	var t := posmod(at_frame + int(p.get("start_frame", 0)), each * p.route.size())
	var from: Array = p.route[t / each]
	var to: Array = p.route[(t / each + 1) % p.route.size()]
	return Vector2(from[0], from[1]).lerp(Vector2(to[0], to[1]), smoothstep(0.0, 1.0, float(t % each - int(p.rest_frames)) / p.leg_frames))


static func _place(s: Dictionary, at_frame: int) -> void:
	var now := way_along(s.route, at_frame)
	var before := way_along(s.route, at_frame - 1) if at_frame > 0 else now
	s.left = s.route.left + now.x
	s.right = s.route.right + now.x
	s.y = s.route.y + now.y
	s.dx = now.x - before.x
	s.dy = now.y - before.y


func place_platforms() -> void:
	for s in surfaces:
		if s.has("route"):
			_place(s, frame)


## A surface as it will be some frames from now.
func surface_at(i: int, ahead: int) -> Dictionary:
	var s: Dictionary = surfaces[i]
	if ahead == 0 or not s.has("route"):
		return s
	var out := s.duplicate()
	_place(out, frame + ahead)
	return out


## How far this one flies, times what the numbers say: by the rules of the match, and his own in an uneven one.
func launch_rate_on(f) -> float:
	return launch_rate * versus.own(f.index, "launch", 1.0) if versus else launch_rate


func add_fighter(character: Dictionary):
	var f = Fighter.new(self, fighters.size(), character)
	fighters.append(f)
	f.respawn()
	f.update_shapes()
	return f


func remove_last_fighter() -> void:
	# Lets go of the ledge, and of anyone it holds or is held by.
	fighters[-1].respawn()
	fighters.pop_back()
	projectiles.list.clear()
	training = {}
	report = {}


func step(pads: Array) -> void:
	frame += 1
	events.clear()
	if versus:
		pads = versus.begin_frame(pads)
	place_platforms()
	var frozen: Array = []
	for i in fighters.size():
		frozen.append(fighters[i].hitlag > 0)
		var p = pads[i] if i < pads.size() else Pad.new()
		fighters[i].step(_dummy_pad(p) if i == 1 else p)
	projectiles.step()
	for i in fighters.size():
		var f = fighters[i]
		if f.health > 0.0 and not f.is_finished():
			# A boss is not got rid of by a push over the line.
			f.x = clampf(f.x, blast.left + 1.0, blast.right - 1.0)
			f.y = minf(f.y, blast.top - 1.0)
		if is_out(f.x, f.y) and not (targets and versus and versus.phase == "over"):
			var at := _exit_point(Vector2(f.prev_x, f.prev_y), Vector2(f.x, f.y))
			events.append({"type": "ko", "x": at.x, "y": at.y, "victim": i, "by": f.owed_to(),
				# How fast the launch still was, and whether he has nothing left after this. Only for show.
				"speed": Vector2(f.kx, f.ky).length(), "last": versus != null and versus.has_none_left_after(i)})
			if versus:
				versus.knocked_out(i)
			else:
				f.respawn()
			frozen[i] = false
	_run_training()
	_measure_reports()
	_match_throws()
	for i in fighters.size():
		if frozen[i]:
			fighters[i].carry_shapes()
		elif fighters[i].held_by < 0:
			fighters[i].update_shapes()
	for i in fighters.size():
		if fighters[i].held_by >= 0 and not frozen[i]:
			fighters[i].hang_from_grip()
	for i in fighters.size():
		if not frozen[i]:
			fighters[i].special.let_fly()
	_resolve_touches(frozen)
	_resolve_clashes(frozen)
	_resolve_hits(frozen)
	projectiles.meet()
	projectiles.resolve()
	_resolve_grabs(frozen)
	_run_holds(frozen)
	if targets:
		targets.resolve(frozen)
	if versus:
		versus.end_frame()


## Do this fighter's attacks reach that one? Teammates only hurt each other if the rules say so.
func can_hurt(by: int, whom: int) -> bool:
	return by != whom and (versus == null or versus.can_hurt(by, whom))


func is_out(x: float, y: float) -> bool:
	return room_at(x, y) < 0.0


## Distance to the nearest blast line, below zero past it.
func room_at(x: float, y: float) -> float:
	return minf(minf(x - blast.left, blast.right - x), minf(INF if closed else y - blast.bottom, blast.top - y))


## Where the path from inside to outside crosses the blast line.
func _exit_point(from: Vector2, to: Vector2) -> Vector2:
	var t := 1.0
	for q in [[from.x, to.x, blast.left, blast.right], [from.y, to.y, blast.bottom, blast.top]]:
		if q[1] < q[2]:
			t = minf(t, clampf((q[2] - q[0]) / (q[1] - q[0]), 0.0, 1.0) if q[1] != q[0] else 1.0)
		elif q[1] > q[3]:
			t = minf(t, clampf((q[3] - q[0]) / (q[1] - q[0]), 0.0, 1.0) if q[1] != q[0] else 1.0)
	return from.lerp(to, t)


## The highest floor at or under this spot, or far below when there is none.
func floor_under(x: float, y: float) -> float:
	var best := -INF
	for s in surfaces:
		if x >= s.left and x <= s.right and s.y <= y + Combat.EPS:
			best = maxf(best, s.y)
	return best


# --- Hits -------------------------------------------------------------------

## Boxes that hurt nobody by themselves: a grab, or a charge that feels for somebody to strike.
static func is_harmless(box: Dictionary) -> bool:
	return box.get("grab", false) or box.get("touch", false)


## A charge that runs into somebody, or into their shield, turns into its blow. All are found first
## and turned after, so it does not matter who is player one.
func _resolve_touches(frozen: Array) -> void:
	var found: Array = fighters.filter(func(f): return not frozen[f.index] and f.move.has("strike") and (fighters.any(func(q): return can_hurt(f.index, q.index) and _feels(f, q)) or targets and targets.are_felt_by(f)))
	for f in found:
		f.special.strike()
		f.update_shapes()


func _feels(p, q) -> bool:
	for h in p.hitboxes:
		if not h.box.get("touch", false):
			continue
		if q.info().get("shield", false) and Combat.reaches(h.from, h.to, h.box.radius, q.shield_at(), q.shield_radius()):
			return true
		for part in q.hurtboxes:
			if part.state != "intangible" and Combat.touching(h.from, h.to, h.box.radius, part.from, part.to, part.radius):
				return true
	return false


## Grounded attacks that meet cancel out when their damage is close. Otherwise
## the weaker one stops. Aerials never clash.
func _resolve_clashes(frozen: Array) -> void:
	var range_: float = data.common.clash_damage_range
	for i in fighters.size():
		for j in range(i + 1, fighters.size()):
			var p = fighters[i]
			var q = fighters[j]
			if frozen[i] or frozen[j] or p.state != "attack" or q.state != "attack" or p.move.get("no_clash", false) or q.move.get("no_clash", false) or not can_hurt(i, j):
				continue
			if p.health > 0.0 or q.health > 0.0:
				# Nobody stops the blow of a boss with one of his own.
				continue
			var met := _first_clash(p, q)
			if met.is_empty():
				continue
			var gap: float = p.damage_of(met[0].box) - q.damage_of(met[1].box)
			var freeze := Combat.hitlag(maxf(p.damage_of(met[0].box), q.damage_of(met[1].box)))
			var middle: Vector2 = (met[0].to + met[1].to) * 0.5
			events.append({"type": "clash", "x": middle.x, "y": middle.y, "fighters": [i, j]})
			if absf(gap) <= range_ + Combat.EPS:
				p.clash(freeze)
				q.clash(freeze)
			elif gap > 0.0:
				q.clash(0)
			else:
				p.clash(0)
			for f in [p, q]:
				if f.state == "clash":
					f.update_shapes()


func _first_clash(p, q) -> Array:
	for a in p.hitboxes:
		for b in q.hitboxes:
			if is_harmless(a.box) or is_harmless(b.box) or _spent(p, a.box, q) or _spent(q, b.box, p):
				continue
			if Combat.touching(a.from, a.to, a.box.radius, b.from, b.to, b.box.radius):
				return [a, b]
	return []


## A hit group touches each target once, until the move refreshes it. A chain only comes back for more so often.
## Somebody who is being swung about is not hit with himself.
func _spent(attacker, box: Dictionary, victim) -> bool:
	return victim.index in attacker.hit_targets.get(box.group, []) or victim.chained > 1 and attacker.move.has("chain") or attacker.holding == victim.index


## Finds every contact first and applies them after, so two attacks landing on
## the same frame trade no matter who is player one.
func _resolve_hits(frozen: Array) -> void:
	var found: Array = []
	for i in fighters.size():
		if frozen[i]:
			continue
		for victim in fighters:
			if not can_hurt(i, victim.index):
				continue
			var hit := _contact(fighters[i], victim)
			if not hit.is_empty():
				found.append(hit)
	for hit in found:
		_land_hit(hit)
	for hit in found:
		if hit.get("shielded", false):
			hit.victim.update_shapes()
		elif not hit.blocked:
			hit.attacker.note_stale(hit.move)
			hit.victim.update_shapes()


## The hitbox with the lowest ID that reaches the victim. An invincible part
## only counts when nothing else was touched.
func _contact(attacker, victim) -> Dictionary:
	var shielded := _shield_contact(attacker, victim)
	if not shielded.is_empty():
		return shielded
	var blocked: Dictionary = {}
	for h in attacker.hitboxes:
		if is_harmless(h.box) or _spent(attacker, h.box, victim):
			continue
		for part in victim.hurtboxes:
			if part.state == "intangible" or (part.state == "invincible" and not blocked.is_empty()):
				continue
			if not Combat.touching(h.from, h.to, h.box.radius, part.from, part.to, part.radius):
				continue
			var spot: Vector2 = Geometry2D.get_closest_point_to_segment(h.to, part.from, part.to)
			var hit := {"attacker": attacker, "victim": victim, "box": h.box, "move": attacker.move_id,
				"damage": attacker.damage_of(h.box), "spot": (spot + h.to) * 0.5, "blocked": part.state == "invincible"}
			if not hit.blocked:
				return hit
			blocked = hit
	return blocked


## A shield stops an attack whose middle runs into it. One that only grazes the shield gets
## past it when it reaches a part of the body that sticks out: a poke.
func _shield_contact(attacker, victim) -> Dictionary:
	if not victim.info().get("shield", false):
		return {}
	var at: Vector2 = victim.shield_at()
	var r: float = victim.shield_radius()
	var graze: Dictionary = {}
	var poked := false
	for h in attacker.hitboxes:
		if is_harmless(h.box) or _spent(attacker, h.box, victim):
			continue
		var core: float = h.box.radius * data.common.shield_poke_core
		if Combat.reaches(h.from, h.to, h.box.radius, at, r) and (graze.is_empty() or Combat.reaches(h.from, h.to, core, at, r)):
			var toward: Vector2 = (h.to - at).limit_length(r)
			graze = {"attacker": attacker, "victim": victim, "box": h.box, "move": attacker.move_id,
				"damage": attacker.damage_of(h.box), "spot": at + toward, "blocked": true, "shielded": true}
			if Combat.reaches(h.from, h.to, core, at, r):
				return graze
		for part in victim.hurtboxes:
			var spot: Vector2 = Geometry2D.get_closest_point_to_segment(h.to, part.from, part.to)
			poked = poked or (spot.distance_to(at) > r and Combat.touching(h.from, h.to, h.box.radius, part.from, part.to, part.radius))
	return {} if poked else graze


## The hit sequence. Damage already includes staling and charge.
func _land_hit(hit: Dictionary) -> void:
	var attacker = hit.attacker
	var victim = hit.victim
	var box: Dictionary = hit.box
	var c: Dictionary = data.common
	var freeze := Combat.hitlag(hit.damage)
	var far: bool = hit.get("far", false)
	var countered: bool = not hit.blocked and victim.special.stands_ready()
	if countered:
		freeze = maxi(freeze, victim.move.counter.freeze_frames)
	if not far:
		attacker.hitlag = maxi(attacker.hitlag, freeze)
		if not attacker.hit_targets.has(box.group):
			attacker.hit_targets[box.group] = []
		attacker.hit_targets[box.group].append(victim.index)
	if hit.get("shielded", false):
		_land_on_shield(hit, freeze)
		return
	if hit.blocked:
		events.append({"type": "blocked", "x": hit.spot.x, "y": hit.spot.y})
		return
	if countered:
		victim.special.answer(hit.damage, attacker.x if not far else victim.x - _side_of(hit))
		victim.hitlag = freeze
		events.append({"type": "counter", "x": hit.spot.x, "y": hit.spot.y, "fighter": victim.index})
		return

	_hurt(victim, hit.damage, attacker)
	var last: bool = victim.is_finished()
	if not box.get("flinch", true) and not last:
		# Stings, and that is all: whoever is hit carries on with what they were doing.
		events.append({"type": "graze", "x": hit.spot.x, "y": hit.spot.y})
		_start_report(hit, 0.0, 0.0, 0, victim.open_frames, false)
		victim.lose_balance(hit.damage)
		return
	if victim.is_tough():
		# A boss takes it standing. Both freeze, and he goes on with what he was doing, unless it was one too many.
		victim.hitlag = maxi(victim.hitlag, freeze)
		victim.hit_by = attacker.index
		events.append({"type": "armor", "x": hit.spot.x, "y": hit.spot.y, "damage": hit.damage, "victim": victim.index, "sweet": box.get("sweet", false), "attacker": attacker.index, "way": Vector2(_side_of(hit), 0.3)})
		_start_report(hit, 0.0, 0.0, freeze, victim.open_frames, false)
		victim.lose_balance(hit.damage)
		return
	var kb: float
	if box.has("set_knockback"):
		kb = Combat.set_knockback(box.set_knockback, victim.weight(), box.kbg, box.bkb)
	else:
		kb = Combat.knockback(victim.felt_percent(), hit.damage, victim.weight(), box.kbg + (0.0 if far else attacker.special.extra("kbg")), box.bkb)
	var crouched: bool = victim.info().get("crouching", false)
	var pull: Dictionary = {} if far or last else attacker.special.hook(victim)
	if not pull.is_empty():
		kb = pull.knockback
	elif box.has("draw") and not last:
		kb = box.draw.knockback
	if crouched:
		kb *= c.crouch_knockback_mult
	if pull.is_empty() and not box.has("draw"):
		kb *= launch_rate_on(victim)
	if pull.is_empty():
		kb = victim.bears(kb)
	var angle := Combat.launch_angle(box.angle, kb, victim.grounded, c)
	if last:
		angle = data.common.sakurai_ground_angle
	var side := _side_of(hit)
	if not pull.is_empty():
		pull = {"to": attacker.special.pull_to(victim, pull), "frames": int(pull.frames), "steer": pull.steer, "hop": pull.hop}
	elif box.has("draw") and not last:
		pull = attacker.special.draw_to(victim, box.draw)
	if not pull.is_empty():
		pull.facing = -side
		var way: Vector2 = pull.to - Vector2(victim.x, victim.y)
		side = -side if way.x * side < 0.0 else side
		angle = rad_to_deg(Vector2(absf(way.x), way.y).angle())
	if (pull.is_empty() or pull.has("drawn")) and victim.shrugs_off(kb, hit.damage):
		# It hurts, and both freeze, but he goes on with what he was doing.
		victim.hitlag = maxi(victim.hitlag, freeze)
		events.append({"type": "armor", "x": hit.spot.x, "y": hit.spot.y, "damage": hit.damage, "victim": victim.index})
		_start_report(hit, 0.0, angle, freeze, victim.open_frames, false)
		report.armor = kb
		return
	var late: int = victim.open_frames
	var chased: bool = victim.info().get("floored", false)
	if (far or victim.hit_by != attacker.index) and not victim.pending_launch.is_empty() and victim.pending_launch.knockback > kb:
		# Still frozen from something stronger: this one only adds its damage.
		if not far:
			events.append({"type": "graze", "x": hit.spot.x, "y": hit.spot.y})
		return
	victim.hit_by = attacker.index
	var faced: int = victim.facing
	victim.take_hit(kb, angle, side, freeze, not far and attacker.move.get("meteor_cancel", false), 0.0 if far else (attacker.vx + attacker.kx) * side, false, pull)
	if box.get("turns", false):
		# Whichever way he was looking, now it is the other one.
		victim.facing = -faced
		events.append({"type": "turned", "x": hit.spot.x, "y": hit.spot.y, "victim": victim.index})
	_tell_hit(hit, kb, angle, side, freeze, late, crouched)
	report.chased = chased


func _hurt(victim, damage: float, by) -> void:
	var before: float = victim.percent
	victim.percent = minf(before + damage, 999.0)
	if versus:
		versus.note_damage(by.index, victim.index, victim.percent - before)


## Hits send away from the attacker, even when they land behind him. What was thrown sends its own way.
func _side_of(hit: Dictionary) -> int:
	if hit.has("side"):
		return hit.side
	if hit.box.get("ahead", false):
		# Too fast to tell which side it struck from: it always sends on ahead.
		return hit.attacker.facing
	return hit.attacker.facing if hit.victim.x == hit.attacker.x else (1 if hit.victim.x > hit.attacker.x else -1)


## A hit by something that left its owner's hands. He does not freeze with it.
func land_from_afar(hit: Dictionary) -> void:
	_land_hit(hit)
	if hit.get("shielded", false) or not hit.blocked:
		hit.victim.update_shapes()


## The event for effects, and the readout.
func _tell_hit(hit: Dictionary, kb: float, angle: float, side: int, freeze: int, late: int, crouched: bool) -> void:
	events.append({"type": "hit", "x": hit.spot.x, "y": hit.spot.y, "damage": hit.damage, "side": side, "angle": angle, "tumble": kb >= data.common.tumble_knockback,
		"victim": hit.victim.index, "attacker": hit.attacker.index, "move": hit.move, "lethal": hit.victim.will_be_ko(), "doomed": hit.victim.is_doomed(), "sweet": hit.box.get("sweet", false), "at": hit.box.get("at", ""), "electric": hit.box.get("electric", false)})
	_start_report(hit, kb, angle, freeze, late, crouched)


## Both freeze as for a hit, then the shield is stunned and both slide apart.
func _land_on_shield(hit: Dictionary, freeze: int) -> void:
	var c: Dictionary = data.common
	var attacker = hit.attacker
	var victim = hit.victim
	var side := _side_of(hit)
	var loss: float = hit.damage * c.shield_damage_mult + hit.box.shield_damage
	if not hit.get("far", false):
		loss += attacker.special.extra("shield_damage")
	var stun := Combat.shieldstun(hit.damage, c)
	var push: float = c.shield_push_base + c.shield_push_mult * hit.damage
	victim.hit_by = attacker.index
	victim.block(loss, freeze, stun, side * push)
	if not hit.get("far", false):
		attacker.kx = -side * (c.shield_recoil_base + c.shield_recoil_mult * hit.damage)
	var broke: bool = victim.state == "shield_break"
	events.append({"type": "shield", "x": hit.spot.x, "y": hit.spot.y, "damage": hit.damage, "victim": victim.index})
	report = {"kind": "shield", "attacker": attacker.index, "victim": victim.index, "frame": frame, "move": attacker.character.moves.get(hit.move, {"name": hit.move}).name,
		"box": hit.box.id, "damage": hit.damage, "percent": victim.percent, "loss": loss, "left": 0.0 if broke else victim.shield_hp, "stun": stun,
		"hitlag": freeze, "broke": broke, "attacker_free": -1, "victim_free": -1}


# --- Grabs ------------------------------------------------------------------

## Runs after the hits, so an attack that lands on the same frame beats a grab.
## Shields do nothing against one. Two fighters who grab each other both let go. A hand takes whoever is closest,
## and whoever is closest gets him.
func _resolve_grabs(frozen: Array) -> void:
	var found: Array = []
	for i in fighters.size():
		var p = fighters[i]
		if frozen[i] or p.hitlag > 0 or p.hitboxes.is_empty():
			continue
		var near: Array = fighters.filter(func(q): return can_hurt(i, q.index) and q.hitlag == 0 and not q.info().get("no_grab", false) and _grab_reaches(p, q))
		if not near.is_empty():
			found.append([p, near.reduce(func(a, b): return b if _gap(p, b) < _gap(p, a) else a)])
	if found.size() > 1:
		found.sort_custom(func(a, b): return _gap(a[0], a[1]) < _gap(b[0], b[1]) if _gap(a[0], a[1]) != _gap(b[0], b[1]) else a[0].index < b[0].index)
	for pair in found:
		if pair[1].is_tough():
			# He shakes them off.
			pair[0].release_grab()
			pair[0].update_shapes()
			events.append({"type": "escape", "x": pair[1].x, "y": pair[1].y + 8.0})
		elif [pair[1], pair[0]] in found and not pair[0].is_tough():
			pair[0].release_grab()
			pair[0].update_shapes()
		elif pair[0].held_by < 0 and pair[1].held_by < 0:
			_catch(pair[0], pair[1])


func _gap(p, q) -> float:
	return Vector2(p.x, p.y).distance_to(Vector2(q.x, q.y))


func _grab_reaches(p, q) -> bool:
	for h in p.hitboxes:
		if not h.box.get("grab", false):
			continue
		for part in q.hurtboxes:
			if part.state == "normal" and Combat.touching(h.from, h.to, h.box.radius, part.from, part.to, part.radius):
				return true
	return false


func _catch(holder, victim) -> void:
	var late: int = victim.open_frames
	var chased: bool = victim.info().get("floored", false)
	var last: Dictionary = reports.get(victim.index, {})
	var linked: bool = late == 0 and last.get("attacker", -1) == holder.index and last.kind == "hit"
	var by: String = holder.move.name
	victim.be_held(holder)
	if holder.move.has("snatch"):
		holder.special.snatch()
	else:
		holder.change_state("catch", 0)
	holder.holding = victim.index
	holder.update_shapes()
	victim.hang_from_grip()
	events.append({"type": "grab", "x": victim.x, "y": victim.y + victim.a.ecb_height * 0.6})
	report = {"kind": "grab", "attacker": holder.index, "victim": victim.index, "frame": frame, "move": by, "box": 0,
		"percent": victim.percent, "hold": victim.hold_left, "left": victim.hold_left, "mashes": 0, "pummels": 0, "escaped": false,
		"combo": linked, "late": late, "chased": chased, "hits": last.hits if linked else 0, "total": last.total if linked else 0.0}


## A victim starts its half of a throw on the same frame as the thrower.
func _match_throws() -> void:
	for f in fighters:
		if f.holding >= 0 and f.info().get("throw", false):
			var victim = fighters[f.holding]
			if victim.state != "thrown":
				victim.change_state("thrown", f.state_frame)
			victim.state_frame = f.state_frame


## Pummels land, throws let go, and victims who mashed enough break free. A throw that
## has begun can no longer be escaped.
func _run_holds(frozen: Array) -> void:
	for i in fighters.size():
		var f = fighters[i]
		if f.holding < 0 or frozen[i]:
			continue
		var victim = fighters[f.holding]
		if f.info().get("throw", false):
			if f.state_frame >= f.move.throw.frame:
				if f.move.has("lift"):
					f.lift_up(victim)
				else:
					_release_throw(f, victim)
		elif victim.hold_left <= 0:
			f.release_grab()
			f.update_shapes()
			victim.update_shapes()
			events.append({"type": "escape", "x": victim.x, "y": victim.y + 8.0})
			var r: Dictionary = reports.get(victim.index, {})
			if r.get("kind", "") == "grab":
				r.escaped = true
		elif f.state == "pummel" and f.state_frame == f.move.pummel.frame:
			_pummel(f, victim)


func _pummel(f, victim) -> void:
	var damage: float = f.damage_of(f.move.pummel)
	_hurt(victim, damage, f)
	if victim.is_finished():
		# The last of it takes a real blow.
		victim.percent = victim.health - 0.1
	var freeze := Combat.hitlag(damage)
	f.hitlag = freeze
	victim.hitlag = freeze
	victim.change_state("held_hit", 0)
	victim.pose.update()
	f.note_stale(f.move_id)
	events.append({"type": "pummel", "x": victim.x, "y": victim.y + victim.a.ecb_height * 0.5, "damage": damage})
	var r: Dictionary = reports.get(victim.index, {})
	if r.get("kind", "") == "grab":
		r.pummels += 1
		r.hits += 1
		r.total += damage
		r.percent = victim.percent


## The throw's hit: the usual knockback and freeze, but only DI steers it.
func _release_throw(f, victim) -> void:
	var c: Dictionary = data.common
	var t: Dictionary = f.move.throw
	var damage: float = f.damage_of(t)
	var at: Vector2 = victim.body_point("chest")
	var clip_time: float = victim.pose.time
	_hurt(victim, damage, f)
	var kb: float = victim.bears(Combat.knockback(victim.felt_percent(), damage, victim.weight(), t.kbg, t.bkb) * launch_rate_on(victim))
	var angle: float = c.sakurai_ground_angle if victim.is_finished() else Combat.launch_angle(t.angle, kb, false, c)
	var side: int = -f.facing if t.get("back", false) else f.facing
	var freeze := Combat.hitlag(damage)
	f.hitlag = freeze
	victim.hit_by = f.index
	victim.take_hit(kb, angle, side, freeze, false, 0.0, true)
	victim.leave_grip(at, f.y if f.grounded else floor_under(at.x, f.y), clip_time)
	_tell_hit({"attacker": f, "victim": victim, "box": {"id": 0}, "move": f.move_id, "damage": damage, "spot": at}, kb, angle, side, freeze, 0, false)
	f.note_stale(f.move_id)


# --- Training ---------------------------------------------------------------

## A true combo is a hit that lands before the victim could act again. It belongs to one attacker: somebody else's
## hit in the middle begins a new one.
func _start_report(hit: Dictionary, kb: float, angle: float, freeze: int, late: int, crouched: bool) -> void:
	var last: Dictionary = reports.get(hit.victim.index, {})
	var same: bool = late == 0 and last.get("attacker", -1) == hit.attacker.index and last.kind in ["hit", "grab"]
	# A throw belongs to the combo that led into its grab. Without one it is a first hit.
	var linked: bool = same and (last.kind == "hit" or last.combo)
	report = {
		"kind": "hit",
		"attacker": hit.attacker.index, "victim": hit.victim.index, "frame": frame,
		"move": hit.attacker.character.moves.get(hit.move, {"name": hit.move}).name, "box": hit.box.id, "damage": hit.damage, "percent": hit.victim.percent,
		"knockback": kb, "hitstun": Combat.hitstun(kb, data.common), "hitlag": freeze, "angle": angle,
		"speed": kb * data.common.launch_speed_mult, "lethal": hit.victim.will_be_ko(), "doomed": hit.victim.is_doomed(), "crouched": crouched,
		"turn": 0.0, "sdi": 0, "sdi_moved": 0.0, "tumble": kb >= data.common.tumble_knockback,
		"combo": linked, "late": last.late if same and last.kind == "grab" else late,
		"hits": last.hits + 1 if same else 1, "total": last.total + hit.damage if same else hit.damage,
		"attacker_free": -1, "victim_free": -1, "chased": false, "tech": {}, "sweet": hit.box.get("sweet", false), "at": hit.box.get("at", ""),
	}


## Frame advantage is measured, not predicted: it waits to see when each side
## could really act, so landing, knockdown and jump cancels all count.
func _measure_reports() -> void:
	for r in reports.values():
		_measure(r)


func _measure(r: Dictionary) -> void:
	var victim = fighters[r.victim]
	if r.kind == "grab":
		if victim.held_by == r.attacker:
			r.left = maxi(victim.hold_left, 0)
			r.mashes = victim.mashes
		return
	if r.kind == "hit" and r.victim_free < 0:
		r.turn = victim.di_turn
		r.sdi = victim.sdi_count
		r.sdi_moved = victim.sdi_moved
	if r.kind == "hit" and victim.tech_note.has("where"):
		r.tech = victim.tech_note
	if r.attacker_free < 0 and fighters[r.attacker].free:
		r.attacker_free = frame
	if r.victim_free < 0 and victim.free:
		r.victim_free = frame


## How many frames sooner the attacker could act, or null while still unknown.
func advantage() -> Variant:
	if report.is_empty() or report.kind == "grab" or report.attacker_free < 0 or report.victim_free < 0:
		return null
	return report.victim_free - report.attacker_free


## The attacks the dummy can use on the player: stick, buttons. The stick's x is toward the player.
const DUMMY_ATTACKS := {
	"jab": [0.0, 0.0, Pad.ATTACK], "ftilt": [0.5, 0.0, Pad.ATTACK], "utilt": [0.0, 0.5, Pad.ATTACK],
	"fsmash": [1.0, 0.0, Pad.ATTACK], "usmash": [0.0, 1.0, Pad.ATTACK], "dsmash": [0.0, -1.0, Pad.ATTACK],
	"shine": [0.0, -1.0, Pad.SPECIAL], "nspecial": [0.0, 0.0, Pad.SPECIAL], "sspecial": [1.0, 0.0, Pad.SPECIAL],
	"uspecial": [0.0, 1.0, Pad.SPECIAL], "dspecial": [0.0, -1.0, Pad.SPECIAL], "nair": [0.0, 0.0, Pad.JUMP_X | Pad.ATTACK],
	"grab": [0.0, 0.0, Pad.GRAB], "fthrow": [0.0, 0.0, Pad.GRAB], "bthrow": [0.0, 0.0, Pad.GRAB], "uthrow": [0.0, 0.0, Pad.GRAB], "dthrow": [0.0, 0.0, Pad.GRAB],
}
## How long the dummy stands still before each attack, and between SDI pushes.
const DUMMY_REST := 50
## After a grab: how long it holds on before the throw or the next pummel, and which way it throws.
const DUMMY_HOLD := 24
## It gathers every needle before it throws, and swings the chain round this long, at this speed.
const DUMMY_SWING := 120
const DUMMY_SWING_TURN := 0.16
const DUMMY_THROWS := {"fthrow": Vector2(1, 0), "bthrow": Vector2(-1, 0), "uthrow": Vector2(0, 1), "dthrow": Vector2(0, -1)}
## Told to block after a hit, it holds the shield this long. Mashing, it presses every few frames.
const DUMMY_GUARD := 90
const DUMMY_MASH_EVERY := 6
const DUMMY_SDI_EVERY := 4
## The wall drill: where the player starts, out from the right ledge, and the hit that sends them back at the wall.
const DRILL_AT := Vector2(30, -18)
const DRILL_KNOCKBACK := 110.0
const DRILL_ANGLE := 12.0
const DRILL_FREEZE := 12
## Told to stand on the ledge, the dummy returns there early once it has fallen this far below it.
const DUMMY_LOST := 50.0


## The frame it last started an attack.
var _dummy_swung := 0


## What the training options make the dummy do. Without any, a second pad can play it.
func _dummy_pad(p):
	if training.is_empty():
		return p
	var dummy = fighters[1]
	if dummy.ledge >= 0:
		return Pad.new()
	if training.get("mash", false) and (dummy.held_by >= 0 or dummy.state == "dizzy"):
		return Pad.make(0, 0, Pad.ATTACK if frame % DUMMY_MASH_EVERY < DUMMY_MASH_EVERY / 2 else 0)
	_plan_tech(dummy)
	if dummy.state == "down" and training.get("getup", "none") != "none":
		return _dummy_getup(dummy)
	var guard: String = training.get("shield", "none")
	dummy.shield_lasts = guard == "hold"
	# A shield press in a tumble would be a tech, and on the floor it would stand up.
	var guarding: bool = (guard == "hold" or (guard == "after" and dummy.hit_age < DUMMY_GUARD)) \
		and not dummy.info().get("tech", false) and dummy.state != "down"
	if dummy.hitlag > 0:
		return Pad.make(0, 0, Pad.SHIELD_L) if guarding and dummy.pending_launch.is_empty() else _dummy_influence(dummy, p)
	if training.get("meteor_cancel", false) and dummy.can_meteor_cancel() \
			and dummy.state_frame + 1 >= int(data.common.meteor_cancel_frame):
		return Pad.make(0, 0, Pad.JUMP_X)
	var attack: Array = DUMMY_ATTACKS.get(training.get("attack", "none"), [])
	if dummy.move.has("stock") and dummy.special.needles < int(dummy.move.stock.most):
		return Pad.make(0, 0, Pad.SPECIAL)
	if dummy.move.has("chain") and frame - _dummy_swung < DUMMY_SWING:
		var turn: float = (frame - _dummy_swung) * DUMMY_SWING_TURN
		return Pad.make(cos(turn) * dummy.facing, sin(turn), Pad.SPECIAL)
	if training.get("attack", "none") == "sspecial" and dummy.move.get("follow", {}).get("early", false):
		# Presses on until the last part.
		return Pad.make(0, 0, Pad.SPECIAL if frame % 4 < 2 else 0)
	if not attack.is_empty() and not dummy.character.moves.is_empty():
		if dummy.state == "hold" and dummy.state_frame >= DUMMY_HOLD:
			var way: Vector2 = DUMMY_THROWS.get(training.attack, Vector2.ZERO)
			return Pad.make(way.x * dummy.facing, way.y, Pad.GRAB if way == Vector2.ZERO else 0)
		if dummy.state == "carry" and dummy.state_frame >= DUMMY_HOLD:
			return Pad.make(0, 0, Pad.ATTACK)
		var toward: int = 1 if fighters[0].x >= dummy.x else -1
		if dummy.state == "turn" or (dummy.facing != toward and dummy.state in ["wait", "squat", "crouch", "squat_rise"]):
			return Pad.make(0.4 * toward, 0)
		if dummy.state in ["wait", "crouch"] and dummy.state_frame >= DUMMY_REST:
			_dummy_swung = frame
			return Pad.make(attack[0] * toward, attack[1], attack[2])
	if guarding:
		return Pad.make(0, 0, Pad.SHIELD_L)
	if training.get("crouch", false):
		return Pad.make(0, -1)
	return p


## Sets whether the dummy techs whatever it touches this frame, and which way it rolls.
func _plan_tech(dummy) -> void:
	var plan: String = training.get("tech", "none")
	if plan == "random":
		plan = ["none", "stay", "in", "out"][hash(frame * 7 + 3) % 4]
	var toward: int = 1 if fighters[0].x >= dummy.x else -1
	dummy.tech_sure = plan != "none"
	dummy.tech_plan = {"in": toward, "out": -toward}.get(plan, 0)


## What it does when it lies on the floor.
func _dummy_getup(dummy):
	var plan: String = training.getup
	if plan == "random":
		plan = ["stand", "in", "out", "attack"][hash(frame * 11 + 5) % 4]
	var toward: int = 1 if fighters[0].x >= dummy.x else -1
	match plan:
		"in":
			return Pad.make(toward, 0)
		"out":
			return Pad.make(-toward, 0)
		"attack":
			return Pad.make(0, 0, Pad.ATTACK)
	return Pad.make(0, 1)


## The stick during a hit freeze: SDI pushes first, and DI held on the last frame.
func _dummy_influence(dummy, p):
	if dummy.pending_launch.is_empty():
		return p
	var side: int = dummy.pending_launch.side
	var ways := {"in": Vector2(-side, 0), "out": Vector2(side, 0), "up": Vector2(0, 1), "down": Vector2(0, -1)}
	var push: String = training.get("sdi", "none")
	var di: String = training.get("di", "none")
	if dummy.hitlag > 1 and push != "none":
		var v: Vector2 = ways[push] if dummy.hitlag % DUMMY_SDI_EVERY < 2 else Vector2.ZERO
		return Pad.make(v.x, v.y)
	if di == "none":
		return Pad.make(0, -1) if training.get("crouch", false) else p
	var stick: Vector2 = ways.get(di, Vector2.ZERO)
	if di == "survive":
		stick = _best_di(dummy)
	elif di == "random":
		# Follows from the frame number, so a replay still comes out the same.
		stick = Vector2.from_angle(TAU * (hash(frame) % 360) / 360.0)
	return Pad.make(stick.x, stick.y)


## Straight across the launch, on the side that stays furthest from the blast lines.
func _best_di(dummy) -> Vector2:
	var heading: Vector2 = dummy.launch_velocity().normalized()
	var most: float = data.common.di_max_angle
	return heading.orthogonal() * (-1.0 if dummy.room_after_launch(most) >= dummy.room_after_launch(-most) else 1.0)


## Puts both fighters back to their set percents once a combo is over.
func _run_training() -> void:
	if training.is_empty() or fighters.size() < 2:
		return
	var dummy = fighters[1]
	dummy.weight_override = training.weight
	if training.reset and dummy.hit_age >= training.reset_frames and dummy.state != "shield_stun":
		dummy.shield_hp = clampf(training.get("shield_hp", data.common.shield_max), 1.0, data.common.shield_max)
	if training.reset and dummy.frames_free >= training.reset_frames:
		dummy.percent = training.percent
	if training.reset and fighters[0].frames_free >= training.reset_frames:
		fighters[0].percent = training.get("player_percent", 0.0)
	if training.get("place", "stage") == "ledge" and not ledges.is_empty() and dummy.ledge < 0 and dummy.free \
			and (dummy.frames_free >= DUMMY_REST or dummy.y < ledges[1].y - DUMMY_LOST):
		hang_dummy()
	var player = fighters[0]
	if training.get("attack", "none") == "wall" and not ledges.is_empty() and player.state in ["wait", "ledge_hang"] and player.state_frame >= DUMMY_REST:
		_throw_at_wall(player)


## Puts the dummy on the right ledge, unless someone else hangs there or there is none.
func hang_dummy() -> void:
	if not ledges.is_empty() and ledges[1].occupant < 0:
		fighters[1].put_on_ledge(1)


## A real hit, freeze and all, but with no damage and nobody behind it.
func _throw_at_wall(player) -> void:
	var l: Dictionary = ledges[1]
	player.let_go_of_ledge()
	player._leave_ground()
	player._set_state("fall", 0)
	player.x = l.x + DRILL_AT.x
	player.y = l.y + DRILL_AT.y
	player.prev_x = player.x
	player.prev_y = player.y
	player.take_hit(DRILL_KNOCKBACK, DRILL_ANGLE, -1, DRILL_FREEZE)
	_tell_hit({"attacker": fighters[1], "victim": player, "box": {"id": 0}, "move": "Thrown at the wall", "damage": 0.0,
		"spot": player.body_point("chest")}, DRILL_KNOCKBACK, DRILL_ANGLE, -1, DRILL_FREEZE, 999, false)


## Fingerprint of everything that affects the future, for determinism checks.
func state_hash() -> int:
	var all := [frame]
	for f in fighters:
		all.append(f.snapshot())
	for l in ledges:
		all.append(l.occupant)
	all.append(training)
	all.append(_dummy_swung)
	all.append(projectiles.list)
	if versus:
		all.append(versus.snapshot())
	if targets:
		all.append(targets.broken)
	return hash(var_to_bytes(all))
