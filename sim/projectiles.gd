extends RefCounted
## What fighters let go of: needles and bullets in flight, and the blast of a vanishing act. They keep moving
## while their owner is frozen, and freeze nobody but whoever they hit.

const Combat := preload("res://sim/combat.gd")
## Things small enough to be swatted out of the air or sent back.
const SMALL := ["needle", "bullet", "pill"]

var world
## {id, kind, owner, move, x, y, px, py, vx, vy, age, life, box, stale, volley, hit}, and those that fall also have {gravity, fall_cap, bounce, bounce_most}
var list: Array = []
var _made := 0


func _init(w) -> void:
	world = w


## The number the next one will get, for whoever wants to know what is in a hand before it is thrown.
func next_id() -> int:
	return _made + 1


## `from` is where its first frame starts to count, so it cannot appear behind someone standing close.
func add(kind: String, owner, rule: Dictionary, from: Vector2, at: Vector2, speed: Vector2, volley: int) -> void:
	_made += 1
	list.append({"id": _made, "kind": kind, "owner": owner.index, "move": owner.move_id, "x": at.x, "y": at.y, "px": from.x, "py": from.y,
		"vx": speed.x, "vy": speed.y, "age": 0, "life": int(rule.life_frames), "box": rule.box, "stale": owner.stale_now(), "volley": volley, "hit": []})
	if rule.has("gravity"):
		for key in ["gravity", "fall_cap", "bounce", "bounce_most"]:
			list[-1][key] = rule[key]


func step() -> void:
	var left := []
	for p in list:
		p.age += 1
		p.px = p.x
		p.py = p.y
		if p.has("gravity"):
			p.vy = maxf(p.vy - p.gravity, -p.fall_cap)
		p.x += p.vx
		p.y += p.vy
		if p.has("bounce"):
			_bounce(p)
		if p.age >= p.life or world.is_out(p.x, p.y):
			if p.kind in SMALL:
				world.events.append({"type": p.kind + "_gone", "x": p.x, "y": p.y})
		elif not p.kind in SMALL or p.has("bounce") or not _sticks(p):
			left.append(p)
	list = left


## Hops along floors and platforms, a little lower every time, and comes back from walls and the underside of the stage.
func _bounce(p: Dictionary) -> void:
	var r: float = p.box.radius
	for s in world.surfaces:
		var from: float = p.py - r + s.dy
		var to: float = p.y - r
		if from >= s.y - 0.01 and to < s.y:
			var x: float = lerpf(p.px, p.x, (from - s.y) / maxf(from - to, 0.001))
			if x >= s.left and x <= s.right:
				p.x = x
				p.y = s.y + r
				p.vy = minf(absf(p.vy) * p.bounce, p.bounce_most)
				world.events.append({"type": p.kind + "_bounce", "x": p.x, "y": s.y})
				return
	for s in world.solids:
		if p.x + r > s.left and p.x - r < s.right and p.y - r < s.top - 0.01 and p.y + r > s.bottom:
			if p.px + r <= s.left or p.px - r >= s.right:
				p.vx = -p.vx
				p.x = s.left - r if p.px < s.left else s.right + r
			else:
				p.vy = -absf(p.vy)
				p.y = s.bottom - r
			world.events.append({"type": p.kind + "_bounce", "x": p.x, "y": p.y})
			return


## Needles and bullets stop in the first floor, platform or wall they meet.
func _sticks(p: Dictionary) -> bool:
	for s in world.surfaces:
		# As seen from the floor, which may be on the move.
		var from: float = p.py + s.dy
		if from >= s.y and p.y < s.y:
			var x: float = lerpf(p.px, p.x, (from - s.y) / (from - p.y))
			if x >= s.left and x <= s.right:
				_stuck(p, Vector2(x, s.y))
				return true
	for s in world.solids:
		if p.x > s.left and p.x < s.right and p.y < s.top and p.y > s.bottom:
			_stuck(p, Vector2(s.left if p.vx > 0.0 else s.right, p.y))
			return true
	return false


func _stuck(p: Dictionary, at: Vector2) -> void:
	world.events.append({"type": p.kind + "_stuck", "x": at.x, "y": at.y, "angle": atan2(p.vy, p.vx)})


## Whoever reflects takes over what was thrown at them and sends it back the way it came.
func _reflect() -> void:
	for p in list:
		if not p.kind in SMALL:
			continue
		for q in world.fighters:
			var r: Dictionary = q.move.get("reflect", {})
			if not world.can_hurt(p.owner, q.index) or r.is_empty() or q.state_frame < r.from_frame or q.state_frame > r.until_frame:
				continue
			var middle := Vector2(q.x + r.get("ahead", 0.0) * q.facing, q.y + r.height)
			if not _touches(p, middle, middle, r.radius):
				continue
			p.owner = q.index
			p.vx *= -r.speed_mult
			# What bounces goes back in a new arc.
			p.vy = absf(p.vy) if p.has("bounce") else p.vy * -r.speed_mult
			p.px = p.x
			p.py = p.y
			p.age = 0
			p.stale *= r.damage_mult
			# Not one of the reflecting fighter's own moves, so it makes none of them stale.
			p.volley = -1
			p.hit = []
			world.events.append({"type": "reflect", "x": p.x, "y": p.y})


## Any attack swats a needle or a bullet out of the air and carries on. Those from both sides cancel out.
func meet() -> void:
	_reflect()
	var gone := []
	for p in list:
		if not p.kind in SMALL:
			continue
		for q in world.fighters:
			if world.can_hurt(q.index, p.owner) and q.hitboxes.any(func(h): return not world.is_harmless(h.box) and _touches(p, h.from, h.to, h.box.radius)):
				gone.append(p.id)
		for q in list:
			if world.can_hurt(q.owner, p.owner) and _touches(p, Vector2(q.px, q.py), Vector2(q.x, q.y), q.box.radius):
				gone.append(p.id)
	for p in list:
		if p.id in gone:
			world.events.append({"type": "clash", "x": p.x, "y": p.y, "small": true})
	list = list.filter(func(p): return not p.id in gone)


func _touches(p: Dictionary, from: Vector2, to: Vector2, radius: float) -> bool:
	return Combat.touching(Vector2(p.px, p.py), Vector2(p.x, p.y), p.box.radius, from, to, radius)


## Lands whatever has reached somebody. A needle or bullet is spent on the first one it meets, a blast hits each once.
func resolve() -> void:
	var left := []
	for p in list:
		var spent := false
		for victim in world.fighters:
			if spent or not world.can_hurt(p.owner, victim.index) or victim.index in p.hit or victim.held_by >= 0:
				continue
			var hit := _contact(p, victim)
			if hit.is_empty():
				continue
			p.hit.append(victim.index)
			spent = p.kind in SMALL
			world.land_from_afar(hit)
			if not hit.blocked and p.volley >= 0:
				world.fighters[p.owner].special.note_volley(p.move, p.volley)
		if not spent:
			left.append(p)
	list = left


func _contact(p: Dictionary, victim) -> Dictionary:
	var at := Vector2(p.x, p.y)
	var hit := {"attacker": world.fighters[p.owner], "victim": victim, "box": p.box, "move": p.move, "damage": p.box.damage * p.stale, "blocked": true, "far": true,
		"side": signi(int(signf(p.vx))) if p.vx != 0.0 else (1 if victim.x >= p.x else -1)}
	if victim.info().get("shield", false):
		var middle: Vector2 = victim.shield_at()
		var r: float = victim.shield_radius()
		if Combat.reaches(Vector2(p.px, p.py), at, p.box.radius, middle, r):
			hit.merge({"shielded": true, "spot": middle + (at - middle).limit_length(r)})
			return hit
	var hard := {}
	for part in victim.hurtboxes:
		if part.state == "intangible" or not _touches(p, part.from, part.to, part.radius):
			continue
		hit.spot = Geometry2D.get_closest_point_to_segment(at, part.from, part.to)
		if part.state == "normal":
			hit.blocked = false
			return hit
		hard = hit
	return hard
