extends RefCounted
## The combat rules: plain arithmetic and shape tests, no state of its own.
## Constants marked "common" come from the Hits group in data/common.json.

const EPS := 0.000001


static func whole_frames(v: float) -> int:
	return floori(v + EPS)


## percent is after the hit. weight is the victim's.
static func knockback(percent: float, damage: float, weight: float, kbg: float, bkb: float) -> float:
	return ((percent / 10.0 + percent * damage / 20.0) * 200.0 / (weight + 100.0) * 1.4 + 18.0) * kbg / 100.0 + bkb


## Set knockback ignores percent and damage. As in Melee, it runs the same
## formula with 10 percent and the set value as damage, so weight still counts.
static func set_knockback(value: float, weight: float, kbg: float, bkb: float) -> float:
	return knockback(10.0, value, weight, kbg, bkb)


static func hitstun(kb: float, c: Dictionary) -> int:
	return whole_frames(kb * c.hitstun_mult)


static func hitlag(damage: float) -> int:
	return whole_frames(damage / 3.0 + 3.0)


## Turns the special angle 361 into a real one, in degrees.
static func launch_angle(angle: float, kb: float, grounded: bool, c: Dictionary) -> float:
	if angle != 361.0:
		return angle
	if not grounded:
		return c.sakurai_air_angle
	return 0.0 if kb < c.sakurai_low_knockback else c.sakurai_ground_angle


## queue holds the last 9 hits, newest first.
static func stale_mult(queue: Array, move: String, c: Dictionary) -> float:
	var lost := 0.0
	for i in queue.size():
		if queue[i] == move:
			lost += c.stale_newest - c.stale_step * i
	return 1.0 - lost


static func charge_mult(frames: int, c: Dictionary) -> float:
	return 1.0 + (c.charge_max_mult - 1.0) * frames / c.charge_max_frames


## Do two capsules touch? Each is a segment with a radius.
static func touching(a0: Vector2, a1: Vector2, ra: float, b0: Vector2, b1: Vector2, rb: float) -> bool:
	var r := ra + rb
	if Geometry2D.segment_intersects_segment(a0, a1, b0, b1) != null:
		return true
	var closest := INF
	for pair in [[a0, b0, b1], [a1, b0, b1], [b0, a0, a1], [b1, a0, a1]]:
		closest = minf(closest, pair[0].distance_squared_to(Geometry2D.get_closest_point_to_segment(pair[0], pair[1], pair[2])))
	return closest <= r * r


static func points_down(angle: float) -> bool:
	return sin(deg_to_rad(angle)) < -EPS


## How long a blocked hit locks the shield, in frames.
static func shieldstun(damage: float, c: Dictionary) -> int:
	return whole_frames((damage + c.shieldstun_add) / c.shieldstun_divide)


## Does a circle hit reach a shield? Both are round.
static func reaches(a0: Vector2, a1: Vector2, ra: float, at: Vector2, r: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, a0, a1).distance_to(at) <= ra + r
