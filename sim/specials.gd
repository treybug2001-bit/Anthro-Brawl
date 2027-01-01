extends RefCounted
## What special moves do beyond hitting: a stock of needles, a chain that follows the stick, vanishing
## and coming back elsewhere, and a leap that ends in a kick and bounces off whoever it meets.
## Every number is in data/moves. A move takes part by having one of these records:
##   stock   gathers needles while special is held, and turns into the throw when it is let go
##   needles throws the stock, one by one
##   chain   a line of links the stick swings about while special is held. "pull" hooks whoever it has already hit
##           and reels them in, "reeling" is the move that does so
##   vanish  a blast on the spot, then a flight nobody sees
##   leap    jumps off on a set frame, with its own gravity
##   follow  another press, or time running out, starts the next move
##   bounce  after a hit, the next move starts from the freeze
##   shots   fires a bullet on a set frame, again and again while special is pressed or held
##   rush    winds up, then shoots off ahead or where the stick points
##   reflect sends anything thrown at him back, harder
##   wind    holds a blow back for as long as special is held, then turns into it
##   wound   the blow itself: what the waiting has added to it
##   counter stands ready for a while, and answers whatever hits him then with another move
##   answer  that move: it gives back what he was dealt, and more
##   hop     catches his fall in the air, once in a jump. "first" does it with a little lift
##   step    a step forward on a set frame, unless somebody is already as close as "keep"
##   strike  a rush that feels somebody with its "touch" boxes turns into this blow
##   snatch  a grab in the air, which goes straight on to this throw
##   haul    carries whoever he holds up with him until the throw lets go
##   about   the stick pulled back early on turns him around
##   plunge  leaps with whoever he holds, both of them steer, and the throw lets go once they hit the floor
##   whirl   on the floor the stick slides him along while he spins
##   mash    pressing special again and again in the air lifts him, once in a jump
## A rush can have an "air_angle" of its own, and a "land_move" for when it dives into the floor, as a leap can for when it comes down. A blow held back can
## be put away for later with shield: "keeps". A leap with "only_in_air" leaves him on the floor if that is where he is.
## A hitbox with a "draw" hauls whoever it hits to a spot next to him, for the next hit of the same move.
## Shots fly straight, or fall and bounce along the floor: {"kind", "gravity", "fall_cap", "bounce", "bounce_most"}.

## How far each needle of a throw strays, as a share of the most.
const FAN := [0.0, 1.0, -1.0, 0.5, -0.5, 0.0]

var f
## Needles in hand. They stay between throws, until he is hit while gathering them, or knocked out.
var needles := 0
## Moves already used since he last stood on something.
var used: Array = []
## Landing lag of the helpless fall he is in. 0 means the usual one after an air dodge.
var helpless_lag := 0
## Angle of each link of the chain in radians: 0 is ahead of him, a quarter turn is up.
var links: Array = []
## How much of the chain is out, 0 to 1.
var chain_out := 0.0
var _rest := 0
## How often the chain has hit each fighter since it came out: {fighter index: hits}, and whom it is hooked into, or -1.
var _caught := {}
var _hooked := -1
## Where a vanishing act is headed.
var way := Vector2.ZERO
## Needles still to come in this throw, and which throw it is, as one throw only stales once.
var _to_throw := 0
var volley := 0
var _volley_noted := 0
## Frames left of a rush, and how fast it goes.
var rushing := 0
var _rush_speed := 0.0
## Speed left in a leap that slows down on its way.
var rising := 0.0
## Frames a blow has been held back, and those of one he has put away for later.
var wound := 0
var kept := 0
## The damage of the hit he is answering.
var owed := 0.0
## Presses that still lift him in this move.
var lifts := 0
## Has the next part of the move been asked for, and was the stick up or down?
var _asked := false
var _asked_y := 0.0


func _init(fighter) -> void:
	f = fighter


func reset() -> void:
	needles = 0
	used.clear()
	helpless_lag = 0
	links = []
	chain_out = 0.0
	_caught.clear()
	_hooked = -1
	rising = 0.0
	wound = 0
	kept = 0
	owed = 0.0


## A new move begins.
func start() -> void:
	_rest = 0
	if not f.move.get("chain", {}).get("reeling", false):
		_caught.clear()
		_hooked = -1
		links = []
		chain_out = 0.0
	way = Vector2.ZERO
	rushing = 0
	rising = 0.0
	_asked = false
	_asked_y = 0.0
	if not f.move.has("wound"):
		wound = 0
	if f.move.get("wind", {}).get("keeps", false):
		wound = kept
		kept = 0
	if not f.move.has("answer"):
		owed = 0.0
	if f.move.has("hop") and not f.grounded:
		_hop(f.move.hop)
	lifts = int(f.move.mash.most) if f.move.has("mash") and not f.move_id + "_mash" in used else 0
	_to_throw = 0
	if f.move.has("needles"):
		_to_throw = needles
		volley += 1
	if f.move.has("chain") and links.is_empty():
		for i in int(f.move.chain.links):
			links.append(0.0)
	if f.move.has("rush") and not f.grounded:
		# Winding up catches his fall.
		f.vy = 0.0
		f.fast_falling = false
		f.hop_undecided = false
	if f.move.get("once_in_air", false) and not f.move_id in used:
		used.append(f.move_id)


func is_used_up(id: String) -> bool:
	return id in used and not f.grounded


## Feet on the ground, or hands on a ledge.
func touch_down() -> void:
	used.clear()


## Only the move that takes him off the ground counts as used up there.
func leave_ground() -> void:
	used.clear()
	if f.move.get("once_in_air", false):
		used.append(f.move_id)


## Hit or grabbed. Needles he was still gathering fall out of his hands. Those put away stay.
func hurt() -> void:
	used.clear()
	helpless_lag = 0
	rushing = 0
	rising = 0.0
	wound = 0
	if f.move.has("stock"):
		needles = 0


# --- Every frame ---

## Runs before anything else, also while he is frozen, so that a press during a hit is not lost.
func listen() -> void:
	if f.move.get("follow", {}).get("early", false) and mini(f.pad.attack_age, f.pad.special_age) == 0:
		_asked = true
		_asked_y = f.pad.y


## Moves that last for as long as special is held. Runs right after the frame count goes up.
func hold() -> void:
	if f.move.get("chain", {}).has("hold_frame") and f.state_frame == f.move.chain.hold_frame + 1 and f.pad.special_held():
		f.state_frame -= 1
	if f.move.has("stock") and f.state_frame >= f.move.frames:
		f.state_frame = f.move.stock.loop_frame
	if f.move.has("wind") and f.state_frame >= f.move.frames:
		f.state_frame = f.move.wind.loop_frame
	if f.move.has("plunge") and f.state_frame == f.move.plunge.hold_frame + 1 and not f.grounded:
		f.state_frame = f.move.plunge.loop_frame
	if f.move.get("shots", {}).has("again_frame") and f.state_frame == f.move.shots.again_frame + 1 and (f.pad.special_held() or f.pad.special_age <= f.move.shots.again_frame):
		f.pad.special_age = f.Reader.NEVER
		f.state_frame = f.move.shots.loop_frame


## Returns true when it started another state.
func run() -> bool:
	var m: Dictionary = f.move
	if m.has("chain"):
		_swing(m.chain)
	if m.has("leap") and f.state_frame == m.leap.leap_frame and not (f.grounded and m.leap.get("only_in_air", false)):
		_leap(m.leap)
	if m.has("plunge") and f.state_frame == m.plunge.leap_frame:
		_jump_with_load(m.plunge)
	if m.has("vanish"):
		_vanish(m.vanish)
	if m.has("rush"):
		_rush(m.rush)
	if m.has("mash"):
		_rise_by_mashing(m.mash)
	if m.has("roar") and f.state_frame == m.roar.from:
		f.world.events.append({"type": "roar", "x": f.x, "y": f.y, "fighter": f.index})
	if f.state_frame == m.get("quake_frame", -1) and f.grounded:
		f.world.events.append({"type": "quake", "x": f.x, "y": f.y, "fighter": f.index})
	if m.has("about") and not _asked and f.state_frame >= m.about.from_frame and f.state_frame <= m.about.until_frame and f.pad.x * f.facing <= -m.about.stick:
		# Once in a move.
		_asked = true
		f.facing = -f.facing
	if m.has("step") and f.grounded and f.state_frame == m.step.step_frame:
		# Walking on under somebody he has just lifted would put them behind him.
		f.vx = 0.0 if _is_close(m.step.get("keep", 0.0)) else f.facing * maxf(f.vx * f.facing, m.step.speed)
	if m.has("stock"):
		return _gather(m.stock)
	if m.has("wind"):
		return _wind(m.wind)
	if m.has("follow"):
		return _follow(m.follow)
	return false


## Speeds for moves that do not just fall and drift. Returns true when it set them.
func steer() -> bool:
	var m: Dictionary = f.move
	if m.has("vanish"):
		if flying():
			if f.grounded:
				way.y = 0.0
			f.vx = way.x * m.vanish.speed
			f.vy = 0.0 if f.grounded else way.y * m.vanish.speed
			return true
		if f.state_frame < m.vanish.gone_frame and not f.grounded:
			_hover(m.vanish)
			return true
		return false
	if m.has("rush"):
		if rushing > 0:
			if f.grounded:
				way = Vector2(signf(way.x) if way.x != 0.0 else float(f.facing), 0.0)
			f.vx = way.x * _rush_speed
			f.vy = way.y * _rush_speed
			_rush_speed = maxf(_rush_speed - m.rush.slow, 0.0)
			return true
		if f.state_frame < m.rush.go_frame and not f.grounded:
			_hover(m.rush)
			return true
		return false
	if f.grounded:
		if m.has("whirl") and f.state_frame >= m.whirl.from_frame and f.state_frame <= m.whirl.until_frame:
			f.vx = move_toward(f.vx, f.pad.x * m.whirl.speed, m.whirl.accel)
			return true
		return false
	if m.has("plunge") and f.holding >= 0:
		_plunge(m.plunge)
		return true
	if m.has("haul") and f.state_frame <= m.haul.until_frame:
		f.vx = move_toward(f.vx, 0.0, m.haul.brake)
		f.vy = m.haul.speed
		return true
	if m.has("leap") and m.leap.has("brake") and f.state_frame < m.leap.leap_frame:
		_hover(m.leap)
		return true
	if m.has("leap") and m.leap.has("speed"):
		if rising > 0.0:
			f.vx = way.x * rising
			f.vy = way.y * rising
			rising = maxf(rising - m.leap.slow, 0.0)
			return true
		return false
	if m.has("gravity"):
		f.vy = maxf(f.vy - m.gravity, -m.get("fall_cap", f.a.fall_speed))
		if absf(f.pad.x) > 0.0:
			f.vx = move_toward(f.vx, signf(f.pad.x) * m.drift_speed, absf(f.pad.x) * m.drift)
		return true
	if m.has("chain"):
		# The stick is busy with the chain.
		f.vx = move_toward(f.vx, 0.0, f.a.air_friction)
		f.vy = maxf(f.vy - f.a.gravity, -f.a.fall_speed)
		return true
	return false


## Winding up in the air: whatever speed he had dies down, and he sinks only slowly.
func _hover(r: Dictionary) -> void:
	f.vx = move_toward(f.vx, 0.0, r.brake)
	f.vy = maxf(move_toward(f.vy, 0.0, r.brake) if f.vy > 0.0 else f.vy - r.gravity, -f.a.fall_speed)


## Cuts made in the air catch his fall, each of them once in a jump, so nobody stays up there by cutting.
func _hop(r: Dictionary) -> void:
	var id: String = f.move_id + "_hop"
	if id in used:
		return
	used.append(id)
	f.vy = r.first if r.has("first") else maxf(f.vy, r.again)
	f.fast_falling = false
	f.hop_undecided = false


## Every press carries him up a little, as long as he has presses left. Those run out, and come back once he has landed.
func _rise_by_mashing(r: Dictionary) -> void:
	if f.grounded or lifts <= 0 or f.pad.special_age != 0 or f.state_frame < r.from_frame or f.state_frame > r.until_frame:
		return
	if not f.move_id + "_mash" in used:
		used.append(f.move_id + "_mash")
	lifts -= 1
	f.vy = minf(maxf(f.vy, 0.0) + r.lift, r.top)
	f.world.events.append({"type": "mash_lift", "x": f.x, "y": f.y, "fighter": f.index})


## Is somebody he could hit standing or floating right in front of him?
func _is_close(reach: float) -> bool:
	for q in f.world.fighters:
		var gap: float = (q.x - f.x) * f.facing
		if f.world.can_hurt(f.index, q.index) and gap >= 0.0 and gap < reach and absf(q.y - f.y) < f.a.ecb_height * 1.5:
			return true
	return false


# --- A blow held back ---

func _wind(r: Dictionary) -> bool:
	if f.state_frame < r.first_frame:
		return false
	var full: int = r.every_frames * r.most
	if r.get("keeps", false):
		if wound >= full:
			# He came with a full one.
			_go_on(r.move)
			return true
		if f.pad.shield_age == 0 or (f.grounded and f.pad.shield_held()):
			f.pad.shield_age = f.Reader.NEVER
			_put_away("shield_on" if f.grounded else "fall")
			return true
	if f.pad.special_held():
		wound += 1
		if wound % r.every_frames == 0:
			var at: Vector2 = f.body_point(r.at)
			f.world.events.append({"type": "wound", "x": at.x, "y": at.y, "fighter": f.index, "level": wound / r.every_frames, "full": wound >= full})
		if wound < full:
			return false
		if r.get("keeps", false):
			_put_away("wait" if f.grounded else "fall")
			return true
	_go_on(r.move)
	return true


## Saves what he has wound up so far. It survives hits, but not a KO.
func _put_away(next: String) -> void:
	kept = wound
	wound = 0
	f.change_state(next)


## Is there a blow put away that cannot get any stronger?
func fully_wound() -> bool:
	var r: Dictionary = f.character.moves.get("nspecial", {}).get("wind", {})
	return r.get("keeps", false) and kept >= int(r.every_frames * r.most)


## What the waiting has added to a blow: "damage", "shield_damage" or "kbg". Heavy blows grow so much
## through their damage alone that kbg has to give some of it back.
func extra(key: String) -> float:
	if not f.move.has("wound"):
		return 0.0
	var r: Dictionary = f.move.wound
	if not r.has(key):
		return 0.0
	return r[key][mini(wound / r.every_frames, r[key].size() - 1)]


## The damage of a hitbox with everything special about the move counted in.
func strength(damage: float) -> float:
	if f.move.has("answer"):
		return clampf(owed * f.move.answer.mult, damage, f.move.answer.most)
	return damage + extra("damage")


# --- Answering a blow ---

func stands_ready() -> bool:
	return f.move.has("counter") and f.state_frame >= f.move.counter.from_frame and f.state_frame <= f.move.counter.until_frame


## The hit does nothing to him. Both freeze, then he turns to whoever it was and gives it back.
func answer(damage: float, from_x: float) -> void:
	var r: Dictionary = f.move.counter
	owed = damage
	f.hitlag = maxi(f.hitlag, r.freeze_frames)
	f._choose(r.move, f.facing if from_x == f.x else (1 if from_x > f.x else -1))
	f.change_state(f.state, 0)


# --- Needles ---

func _gather(s: Dictionary) -> bool:
	var n: int = f.state_frame - s.first_frame
	# Whoever has some put away can throw just those with a tap.
	if n >= 0 and n % s.every_frames == 0 and needles < int(s.most) and (n > 0 or needles == 0):
		needles += 1
		var hand: Vector2 = f.body_point(s.at)
		f.world.events.append({"type": "needle_ready", "x": hand.x, "y": hand.y, "fighter": f.index, "full": needles == int(s.most)})
	if f.pad.shield_age == 0 or (f.grounded and f.pad.shield_held()):
		# Puts them away for later.
		f.pad.shield_age = f.Reader.NEVER
		f.change_state("shield_on" if f.grounded else "fall")
		return true
	if n >= 0 and not f.pad.special_held():
		_go_on(s.move if f.grounded else s.air_move)
		return true
	return false


## Runs once the body is in place, so that what he throws comes out of his hand.
func let_fly() -> void:
	var m: Dictionary = f.move
	if m.has("needles") and _to_throw > 0:
		var r: Dictionary = m.needles
		var n: int = f.state_frame - r.throw_frame
		if n >= 0 and n % r.every_frames == 0:
			# Each one leaves a little higher or lower than the one before.
			var fan: float = r.spread * FAN[(n / r.every_frames) % FAN.size()]
			var angle: float = deg_to_rad(r.angle + fan)
			var speed: Vector2 = Vector2(cos(angle) * f.facing, sin(angle)) * r.speed
			f.world.projectiles.add("needle", f, r, f.body_point("chest"), f.body_point(r.at), speed, volley)
			_to_throw -= 1
			needles -= 1
	if m.has("shots") and f.state_frame == m.shots.fire_frame:
		var r: Dictionary = m.shots
		var angle: float = deg_to_rad(r.angle)
		var muzzle: Vector2 = f.body_point(r.at)
		f.renew_stale()
		volley += 1
		var kind: String = r.get("kind", "bullet")
		f.world.projectiles.add(kind, f, r, f.body_point("chest"), muzzle, Vector2(cos(angle) * f.facing, sin(angle)) * r.speed, volley)
		f.world.events.append({"type": "shot" if kind == "bullet" else kind + "_thrown", "x": muzzle.x, "y": muzzle.y, "side": f.facing, "fighter": f.index})
	if m.has("vanish") and f.state_frame == m.vanish.gone_frame - 1:
		volley += 1
		var at := Vector2(f.x, f.y + f.a.ecb_height * 0.5)
		f.world.projectiles.add("blast", f, m.vanish.blast, at, at, Vector2.ZERO, volley)
		f.world.events.append({"type": "vanish_out", "x": at.x, "y": at.y, "radius": m.vanish.blast.box.radius})


## Needles still to leave the hand in this throw.
func to_throw() -> int:
	return _to_throw


## Only the first hit of a throw goes into the staling queue.
func note_volley(id: String, number: int) -> void:
	if number == _volley_noted:
		return
	_volley_noted = number
	f.push_stale(id)


# --- Chain ---

## The first link turns toward the stick, and each of the others follows the one before it a little
## late, so the far end is always the last to arrive, and the fastest: a whip.
func _swing(r: Dictionary) -> void:
	if r.get("reeling", false):
		_reel(r)
		return
	var n: int = f.state_frame
	if n < r.out_frame:
		return
	chain_out = minf(chain_out + 1.0 / r.grow_frames, 1.0) if n <= r.hold_frame else maxf(chain_out - 1.0 / r.pull_frames, 0.0)
	var stick := Vector2(f.pad.x * f.facing, f.pad.y)
	var most := deg_to_rad(r.turn)
	if n >= r.steer_frame and stick.length() >= r.stick:
		links[0] = wrapf(links[0] + clampf(angle_difference(links[0], stick.angle()), -most, most), -PI, PI)
	elif n >= r.hold_frame:
		# Left alone it sinks down in front of him.
		links[0] = wrapf(links[0] + clampf(angle_difference(links[0], deg_to_rad(r.sag)), -most * 0.2, most * 0.2), -PI, PI)
	for i in range(1, links.size()):
		links[i] = wrapf(links[i] + angle_difference(links[i], links[i - 1]) * r.follow, -PI, PI)
	if not f.hit_targets.is_empty():
		_rest += 1
		if _rest >= int(r.again_frames):
			_rest = 0
			f.hit_targets.clear()


## The chain comes back in, always straight at whoever hangs on it and no longer than it takes to reach them.
func _reel(r: Dictionary) -> void:
	if f.state_frame > r.reel_frames:
		chain_out = maxf(chain_out - 1.0 / r.pull_frames, 0.0)
		return
	var to := _to_caught(r)
	if to != Vector2.ZERO:
		chain_out = minf(to.length() / r.length, 1.0)
		links.fill(Vector2(to.x * f.facing, to.y).angle())


## From his hand to the chest of whoever the chain has hooked.
func _to_caught(r: Dictionary) -> Vector2:
	if _hooked < 0 or _hooked >= f.world.fighters.size():
		return Vector2.ZERO
	return f.world.fighters[_hooked].body_point("chest") - f.body_point(r.at)


## The chain has hit this fighter. Returns how it pulls them in, or nothing if it only stings.
func hook(victim) -> Dictionary:
	if not f.move.get("chain", {}).has("pull"):
		return {}
	if victim.chained > 0:
		victim.chained = 2
		return {}
	_caught[victim.index] = _caught.get(victim.index, 0) + 1
	if _caught[victim.index] < f.move.chain.pull.hit:
		return {}
	_hooked = victim.index
	return f.move.chain.pull


## Where a hit with a "draw" hauls this fighter: next to where he will be by then, on the side they are on.
## In the air anybody shorter than "tall" is hauled up by what he lacks, or the next hit would pass over his head.
func draw_to(victim, draw: Dictionary) -> Dictionary:
	var n: float = draw.frames
	var falling: float = f.move.gravity * n * (n + 1.0) * 0.5 if not f.grounded and f.move.has("gravity") else 0.0
	var side: float = signf(victim.x - f.x) if absf(victim.x - f.x) > 0.5 else float(f.facing)
	var to := Vector2(f.x + f.vx * n + side * draw.to[0], f.y + (0.0 if f.grounded else f.vy * n - falling) + draw.to[1])
	if not f.grounded:
		to.y += maxf(draw.get("tall", 0.0) - victim.a.ecb_height, 0.0)
	return {"to": to, "frames": int(n), "steer": draw.steer, "hop": draw.hop, "drawn": true}


## Where a pull ends: this far from him, on the side they are on, or straight ahead if they are right above him.
func pull_to(victim, pull: Dictionary) -> Vector2:
	var side: float = signf(victim.x - f.x) if absf(victim.x - f.x) > 0.5 else float(f.facing)
	return Vector2(f.x + side * pull.to[0], f.y + pull.to[1])


## Where the links are now, from the hand outward. Empty while the chain is put away.
func chain_points() -> Array:
	if not f.move.has("chain") or chain_out <= 0.0:
		return []
	var r: Dictionary = f.move.chain
	var out: Array = [f.body_point(r.at)]
	if r.get("reeling", false) and f.state_frame <= r.reel_frames and _to_caught(r) != Vector2.ZERO:
		# Pulled tight.
		for i in links.size():
			out.append(out[0] + _to_caught(r) * float(i + 1) / links.size())
		return out
	var step: float = r.length * chain_out / links.size()
	for a in links:
		var p: Vector2 = out[-1] + Vector2(cos(a) * f.facing, sin(a)) * step
		for s in f.world.surfaces:
			# It lies on a floor instead of going through it. Platforms let it pass.
			if not s.platform and p.x > s.left and p.x < s.right and p.y < s.y + r.thickness and out[-1].y >= s.y:
				p.y = s.y + r.thickness
		out.append(p)
	return out


## The chain's hitboxes. A link only hits while it moves: the box for the end first, then the one for the rest.
func chain_boxes(trail: Dictionary, before: Dictionary) -> Array:
	var out := []
	var points := chain_points()
	var r: Dictionary = f.move.chain
	var carried := Vector2(f.x - f.prev_x, f.y - f.prev_y)
	for i in range(points.size() - 1, 1, -1):
		var at: Vector2 = points[i]
		var from: Vector2 = before.get("link%d" % i, points[0])
		trail["link%d" % i] = at
		# Once it has hit somebody it catches on them, however slow it is.
		if _caught.is_empty() and (at - from - carried).length() < r.least_speed:
			continue
		for box in f.move.hitboxes:
			if box.link == ("end" if i == points.size() - 1 else "rest") and f.state_frame >= box.active[0] and f.state_frame <= box.active[1]:
				out.append({"box": box, "from": from, "to": at})
	return out


## Which way the chain is being swung, or he is flying, in degrees, or NAN while neither is so. His body follows.
func aim() -> float:
	if f.move.has("chain") and f.state_frame == f.move.chain.get("hold_frame", -1):
		return rad_to_deg(links[0])
	if rushing > 0 and f.move.has("rush") and f.move.rush.has("aim_clip"):
		return rad_to_deg(atan2(way.y, way.x * f.facing))
	return NAN


## The animation that holds a pose for every way he can aim.
func aim_clip() -> String:
	var r: Dictionary = f.move.chain if f.move.has("chain") else f.move.rush
	return r.aim_clip if f.grounded or not r.has("air_aim_clip") else r.air_aim_clip


# --- Vanishing ---

func _vanish(v: Dictionary) -> void:
	if f.state_frame == v.gone_frame:
		var stick := Vector2(f.pad.x, f.pad.y)
		# Without a direction he goes straight up.
		way = stick.normalized() if stick.length() >= v.stick else Vector2(0.0, 1.0)
		f.hop_undecided = false
		f.fast_falling = false
		f.kx = 0.0
		f.ky = 0.0
		if absf(way.x) >= v.stick:
			f.facing = signi(int(signf(way.x)))
		if f.grounded:
			if way.y > v.lift:
				f.take_off()
			else:
				# Along the ground. Straight down stays where he is.
				way = Vector2(signf(way.x), 0.0) if absf(way.x) >= v.stick else Vector2.ZERO
	elif f.state_frame == v.back_frame:
		f.vx = way.x * v.carry
		f.vy = 0.0 if f.grounded else maxf(way.y, 0.0) * v.carry
		f.world.events.append({"type": "vanish_in", "x": f.x, "y": f.y + f.a.ecb_height * 0.5})


## Between the blast and the moment he is back.
func flying() -> bool:
	return f.move.has("vanish") and f.state_frame >= f.move.vanish.gone_frame and f.state_frame < f.move.vanish.back_frame


# --- Rushing ---

func _rush(r: Dictionary) -> void:
	if f.state_frame == r.go_frame:
		way = Vector2(f.facing, 0.0)
		if r.has("air_angle") and not f.grounded:
			var down := deg_to_rad(r.air_angle)
			way = Vector2(cos(down) * f.facing, sin(down))
		if r.has("stick"):
			var stick := Vector2(f.pad.x, f.pad.y)
			# Without a direction he goes straight up.
			way = stick.normalized() if stick.length() >= r.stick else Vector2(0.0, 1.0)
			if absf(way.x) >= r.turn:
				f.facing = signi(int(signf(way.x)))
			if f.grounded and way.y > r.lift:
				f.take_off()
		f.hop_undecided = false
		f.fast_falling = false
		f.kx = 0.0
		f.ky = 0.0
		rushing = r.rush_frames
		_rush_speed = r.speed if f.grounded else r.get("air_speed", r.speed)
		f.world.events.append({"type": "rush", "x": f.x, "y": f.y + f.a.ecb_height * 0.5, "fighter": f.index})
	elif rushing > 0:
		rushing -= 1
		if r.get("cuts", false) and f.pad.special_age == 0 and rushing > 0:
			# Pressed again: he pulls out early.
			f.pad.special_age = f.Reader.NEVER
			rushing = 0
			f.state_frame = r.go_frame + r.rush_frames
		if rushing == 0:
			f.vx = way.x * r.carry
			f.vy = 0.0 if f.grounded else way.y * r.carry


## Feels somebody: the charge becomes the blow it was meant for, and keeps some of its speed.
func strike() -> void:
	var r: Dictionary = f.move.strike
	f.vx = f.facing * (r.carry if f.grounded else r.air_carry)
	f.vy = 0.0
	_go_on(r.move if f.grounded else r.air_move, 0)


## Has somebody. The throw starts at once.
func snatch() -> void:
	f._choose(f.move.snatch.move)
	f.change_state("throw" if f.grounded else "air_throw", 0)


## Off the floor with somebody in his arms, and in the air once more upward. The stick gives the way.
func _jump_with_load(r: Dictionary) -> void:
	if f.grounded:
		f._leave_ground()
		f._set_state("air_throw", f.state_frame)
	f.hop_undecided = false
	f.fast_falling = false
	f.vx = f.facing * r.x
	f.vy = r.y
	f.world.events.append({"type": "leap", "x": f.x, "y": f.y, "fighter": f.index})


## Up and down again with whoever he holds. Whoever hangs there leans against it as hard as they can, which is not as hard.
func _plunge(r: Dictionary) -> void:
	if f.state_frame < r.leap_frame:
		_hover(r)
		return
	if f.state_frame == r.leap_frame:
		return
	var stick: float = clampf(f.pad.x + f.world.fighters[f.holding].pad.x * r.struggle, -1.0, 1.0)
	f.vx = move_toward(f.vx, stick * r.drift_speed, r.drift)
	f.vy = maxf(f.vy - r.gravity, -r.fall_cap)


## Comes down on the floor with somebody. Returns true if so: the throw goes on from there, and lets go.
func crash() -> bool:
	if not f.move.has("plunge") or f.holding < 0:
		return false
	f.vx = 0.0
	# Whoever stands around gets shaken. The one under him gets the throw.
	f.hit_targets[0] = [f.holding]
	f._set_state("throw", f.move.plunge.land_frame)
	f.world.events.append({"type": "quake", "x": f.x, "y": f.y, "fighter": f.index})
	return true


## Dives into the floor. Returns true when that is a blow of its own.
func slam() -> bool:
	var r: Dictionary = f.move.get("rush", f.move.get("leap", {}))
	if not r.has("land_move") or f.state_frame < r.get("go_frame", r.get("leap_frame", 0)):
		return false
	f.vx *= r.land_carry
	var quakes: bool = r.get("quake", false)
	var struck: Dictionary = f.hit_targets
	f._choose(r.land_move)
	f.change_state("attack", 0)
	if quakes:
		# Whoever he has already hit on the way down does not get the shock of it as well.
		f.hit_targets = struck
		f.world.events.append({"type": "quake", "x": f.x, "y": f.y, "fighter": f.index})
	return true


## How far a rush took him this frame. Its first hitbox starts from where he stood, so it skips nobody close to him.
func carried() -> Vector2:
	return Vector2(f.x - f.prev_x, f.y - f.prev_y) if rushing > 0 else Vector2.ZERO


## Moves that carry on when they touch the ground. A vanishing act does until he is back, a leap until he jumps,
## and a rush until it is over, unless it dives straight at the floor.
func lands_running() -> bool:
	if f.move.has("rush"):
		return absf(way.x) >= f.move.rush.slide if rushing > 0 else f.state_frame < f.move.rush.go_frame
	return f.move.get("keeps_on_landing", false) or (f.move.has("vanish") and f.state_frame < f.move.vanish.back_frame) \
		or (f.move.has("leap") and f.state_frame < f.move.leap.leap_frame)


## Can this move catch a ledge now? "way" also catches it on the way up, like an air dodge.
func ledge_reach() -> String:
	if f.move.has("vanish") and f.state_frame >= f.move.vanish.gone_frame:
		return "way" if f.state_frame <= f.move.vanish.back_frame + 1 else "fall"
	if f.move.has("rush") and f.state_frame >= f.move.rush.go_frame:
		return "way" if f.state_frame <= f.move.rush.go_frame + f.move.rush.rush_frames + 1 else "fall"
	if f.move.has("ledge_frame") and f.state_frame >= f.move.ledge_frame:
		return "fall"
	return ""


# --- Leaping ---

func _leap(r: Dictionary) -> void:
	if f.grounded:
		f.take_off()
	f.hop_undecided = false
	f.fast_falling = false
	if r.has("speed"):
		# The stick leans it to either side, and turns him around if it is pulled back.
		if f.pad.x * f.facing <= -r.turn:
			f.facing = -f.facing
		var angle: float = deg_to_rad(r.angle - r.lean * f.pad.x * f.facing)
		way = Vector2(cos(angle) * f.facing, sin(angle))
		rising = r.speed
		f.world.events.append({"type": "leap", "x": f.x, "y": f.y, "fighter": f.index})
		return
	f.vx = f.pad.x * r.stick_x if r.has("stick_x") else f.facing * r.x
	f.vy = r.y


func _follow(r: Dictionary) -> bool:
	var n: int = f.state_frame
	if n < r.from_frame or n > r.until_frame:
		return false
	var pressed: bool = _asked or mini(f.pad.attack_age, f.pad.special_age) <= f._buffer()
	if not pressed and not (r.get("by_itself", false) and n == r.until_frame):
		return false
	_go_on(_way_on(r), int(r.get("start_frame", 1)))
	return true


## The stick picks between ways to go on, where there are any. Where it is now counts, and if that is
## neither up nor down, where it was at the press. Diagonals count as up and down.
func _way_on(r: Dictionary) -> String:
	var y: float = f.pad.y
	if absf(y) < f.c.follow_y or absf(y) < absf(f.pad.x) * tan(deg_to_rad(f.c.up_attack_angle)):
		y = _asked_y if absf(f.pad.x) < f.c.follow_y else 0.0
	if y >= f.c.follow_y and r.has("up"):
		return r.up
	if y <= -f.c.follow_y and r.has("down"):
		return r.down
	return r.move


## The freeze of a hit is over: push off whoever was hit, or haul them in.
func bounce_off() -> bool:
	if _hooked >= 0 and f.move.get("chain", {}).has("pull"):
		_go_on(f.move.chain.pull.move, 0)
		return true
	if not f.move.has("bounce") or f.hit_targets.is_empty() or f.grounded:
		return false
	_go_on(f.move.bounce.move, 0)
	return true


func _go_on(id: String, start_frame := 1) -> void:
	f._choose(id)
	f.change_state(f.state, start_frame)


func snapshot() -> Array:
	return [needles, used, helpless_lag, links, chain_out, _rest, _caught, _hooked, way, _to_throw, volley, _volley_noted, rushing, _rush_speed, rising, wound, kept, owed, lifts, _asked, _asked_y]
