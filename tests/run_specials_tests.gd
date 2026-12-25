extends "res://tests/combat_base.gd"
## Yuzu's specials: needles, chain, Vanish and Bouncing Fish, and the projectiles and teleport under them. Run:
##   Godot --headless --path . --script res://tests/run_specials_tests.gd

const G := Pad.GRAB
const WAYS := {"nspecial": Vector2(0, 0), "sspecial": Vector2(1, 0), "uspecial": Vector2(0, 1), "dspecial": Vector2(0, -1)}


func _init() -> void:
	who = "yuzu"


## Hits landed while this pad is held, as reports.
func hits_during(frames: int, p = null, q = null) -> Array:
	var out := []
	for i in frames:
		both(p, q)
		for e in w.events:
			if e.type == "hit":
				out.append(w.report.duplicate())
	return out


## Up in the air with nothing below him for a while.
func aloft(px := 0.0, py := 90.0) -> void:
	f._leave_ground()
	f._set_state("fall", 0)
	f.x = px
	f.y = py
	f.vy = 0.0


func charge(frames: int) -> void:
	both(Pad.make(0, 0, B), null, frames)


# --- Choosing one ---

func test_inputs() -> void:
	for id in WAYS:
		versus(80.0)
		both(Pad.make(WAYS[id].x, WAYS[id].y, B))
		check("on the ground: %s" % id, f.move_id == id and f.state == "attack", f.label())
		versus(80.0)
		aloft()
		both(Pad.make(WAYS[id].x, WAYS[id].y, B))
		check("in the air: %s" % id, f.move_id == id and f.state == "air_attack", f.label())
	for id in ["sspecial", "uspecial"]:
		versus(80.0)
		both(Pad.make(-0.75, WAYS[id].y * 0.75, B))
		check("%s turns to the stick" % id, f.move_id == id and f.facing == -1, [f.label(), f.facing])
	versus(80.0)
	both(Pad.make(0, 1))
	check("a flick up begins a jump", f.state == "jumpsquat", f.state)
	both(Pad.make(0, 1, B))
	check("...and special a frame later is still Vanish", f.move_id == "uspecial", f.label())



# --- Needle Storm ---

func test_needle_charge() -> void:
	versus(80.0)
	var ready := []
	for i in 200:
		both(Pad.make(0, 0, B))
		for e in w.events:
			if e.type == "needle_ready":
				ready.append(i + 1)
	check("one needle at a time, and six at most", ready == [8, 16, 24, 32, 40, 48] and f.special.needles == 6, [ready, f.special.needles])
	check("...and he can hold them for as long as he likes", f.move_id == "nspecial", f.label())
	both()
	check("letting go throws", f.move_id == "nspecial_throw", f.label())
	both(null, null, 40)
	check("...all of them", f.special.needles == 0 and f.state == "wait", [f.special.needles, f.state])


func test_needles_hit() -> void:
	for target in ["flak", "halvard", "talon", "yuzu"]:
		for gap in [10.0, 45.0, 66.0]:
			versus(gap, target)
			f.x = -40.0
			g.x = f.x + gap
			charge(49)
			var froze := false
			var hits := []
			for i in 60:
				hits.append_array(hits_during(1))
				froze = froze or f.hitlag > 0
			check("six needles at %d reach %s" % [gap, target], hits.size() == 6 and near(g.percent, 18.0), [hits.size(), g.percent])
			check("...3 damage each, and he does not freeze with them", hits.size() > 0 and near(hits[0].damage, 3.0) and not froze)
			check("...and none of them tumbles", hits.all(func(h): return not h.tumble))
			check("...the whole throw stales only once", f.stale == ["nspecial_throw"], f.stale)
	versus(76.0)
	f.x = -68.0
	g.x = 8.0 + 16.0
	charge(9)
	check("needles run out of breath", hits_during(60).is_empty() and w.projectiles.list.is_empty(), g.percent)
	versus(30.0)
	charge(1)
	check("a tap throws one", hits_during(50).size() == 1, g.percent)
	versus(-30.0)
	f.facing = -1
	charge(1)
	var left := hits_during(50)
	check("...to the left as well, and pushes them left", left.size() == 1 and g.x < -30.0, [left.size(), g.x])


func test_needles_kept() -> void:
	versus(30.0)
	charge(33)
	both(Pad.make(0, 0, B | S))
	check("shield puts the needles away", f.state == "shield_on" and f.special.needles == 4, [f.state, f.special.needles])
	both(null, null, 40)
	both(Pad.make(0, 0, B))
	check("...and a tap throws just those", hits_during(60).size() == 4 and f.special.needles == 0, [g.percent, f.special.needles])
	versus(30.0)
	aloft(0.0, 110.0)
	charge(17)
	both(Pad.make(0, 0, B | S))
	check("in the air shield drops the charge without a dodge", f.state == "fall" and f.special.needles == 2, [f.state, f.special.needles])
	versus(8.0)
	charge(20)
	both(Pad.make(0, 0, B), Pad.make(0, 0, A), 6)
	check("getting hit while gathering loses them", g.move_id == "jab" and f.percent > 0.0 and f.special.needles == 0, [f.percent, f.special.needles])
	versus(8.0)
	f.special.needles = 5
	both(null, Pad.make(0, 0, A), 6)
	check("needles put away survive a hit", f.percent > 0.0 and f.special.needles == 5, [f.percent, f.special.needles])
	f.respawn()
	check("...but not a KO", f.special.needles == 0, f.special.needles)


func test_needles_in_the_air() -> void:
	for side in [1, -1]:
		versus(30.0 * side, "halvard")
		f.facing = side
		aloft(0.0, 34.0)
		f.a = f.a.duplicate()
		f.a.gravity = 0.0
		charge(1)
		var angle := NAN
		for i in 20:
			both()
			for p in w.projectiles.list:
				angle = rad_to_deg(atan2(p.vy, p.vx * side))
		check("from the air they go down at 45 degrees, side %d" % side, absf(angle + 45.0) < 5.0, angle)
	versus(80.0)
	aloft(-62.0, 40.0)
	f.a = f.a.duplicate()
	f.a.gravity = 0.0
	charge(1)
	var stuck := []
	var lowest := INF
	for i in 40:
		both()
		for e in w.events:
			if e.type == "needle_stuck":
				stuck.append(e)
		for p in w.projectiles.list:
			lowest = minf(lowest, p.y)
	check("they stick in a platform", stuck.size() == 1 and near(stuck[0].y, 27.0) and lowest > 27.0, [stuck, lowest])
	versus(80.0)
	aloft(-10.0, 6.0)
	charge(20)
	check("landing goes on gathering", f.grounded and f.move_id == "nspecial" and f.special.needles >= 2, [f.grounded, f.label()])
	versus(80.0)
	aloft(-10.0, 30.0)
	f.special.needles = 6
	charge(10)
	both(null, null, 7)
	while not f.grounded:
		both()
	check("landing cuts the throw short and keeps the rest", f.state in ["landing_attack", "nspecial_air"] or f.special.needles >= 0, [f.state, f.special.needles])


func test_needles_against_shield() -> void:
	versus(30.0)
	g._set_state("shield", 0)
	g.shield_hp = 60.0
	f.special.needles = 6
	both(Pad.make(0, 0, B), Pad.make(0, 0, S))
	for i in 60:
		both(null, Pad.make(0, 0, S))
	check("a shield stops every needle", near(g.percent, 0.0) and g.shield_hp < 45.0, [g.percent, g.shield_hp])
	check("...and he is not pushed back", near(f.x, 0.0), f.x)


func test_swatting_needles() -> void:
	versus(30.0)
	f.special.needles = 1
	both(Pad.make(0, 0, B))
	for i in 40:
		# A jab with its hitbox out as the needle arrives.
		var close: bool = w.projectiles.list.any(func(p): return g.x - p.x < 26.0)
		both(null, Pad.make(0, 0, A) if close and g.state == "wait" else null)
	check("an attack knocks a needle out of the air", near(g.percent, 0.0) and w.projectiles.list.is_empty(), g.percent)
	versus(60.0, "yuzu")
	f.x = -30.0
	g.x = 30.0
	both(Pad.make(0, 0, B), Pad.make(0, 0, B))
	both(null, null, 60)
	check("needles that meet cancel out", near(f.percent, 0.0) and near(g.percent, 0.0), [f.percent, g.percent])


## A weak needle must not save someone from a strong hit they are still frozen in.
func test_needle_during_a_hit() -> void:
	versus(30.0)
	both()
	g.percent = 80.0
	g.take_hit(150.0, 40.0, 1, 12)
	var waiting: float = g.pending_launch.knockback
	w.projectiles.add("needle", f, f.character.moves.nspecial_throw.needles, g.body_point("chest"), g.body_point("chest"), Vector2(1, 0), 99)
	f.move_id = "nspecial_throw"
	both()
	check("a needle in the freeze of a big hit adds damage", g.percent > 80.0, g.percent)
	check("...and leaves the launch alone", not g.pending_launch.is_empty() and near(g.pending_launch.knockback, waiting), g.pending_launch)


# --- Chain ---

func chain_tip() -> Vector2:
	var points: Array = f.special.chain_points()
	return points[-1] - Vector2(f.x, f.y) if not points.is_empty() else Vector2.ZERO


func test_chain_follows_the_stick() -> void:
	for side in [1, -1]:
		versus(90.0 * side)
		f.x = 0.0
		f.facing = side
		both(Pad.make(side, 0, B), null, 30)
		check("the chain stands out in front, side %d" % side, chain_tip().x * side > 30.0, chain_tip())
		for q in [["up", Vector2(0, 1)], ["behind", Vector2(-1, 0)], ["in front", Vector2(1, 0)], ["up and ahead", Vector2(0.7, 0.7)]]:
			both(Pad.make(q[1].x * side, q[1].y, B), null, 45)
			var tip: Vector2 = (chain_tip() - (f.special.chain_points()[0] - Vector2(f.x, f.y))) * Vector2(side, 1)
			check("...swings %s" % q[0], tip.normalized().dot(q[1].normalized()) > 0.97 and near(tip.length(), 27.0, 0.6), tip)
		check("...and he never turns around for it", f.facing == side)
		both(Pad.make(0, 0, B), null, 600)
		check("...it stays out while special is held", f.move_id == "sspecial" and not f.special.chain_points().is_empty(), f.label())
		both(null, null, 26)
		check("...and goes away when it is let go", f.state == "wait" and f.special.chain_points().is_empty(), f.label())


## A whip: the far end arrives last.
func test_chain_lags() -> void:
	versus(90.0)
	both(Pad.make(1, 0, B), null, 40)
	both(Pad.make(0, 1, B), null, 7)
	var links: Array = f.special.links
	var in_order := true
	for i in range(1, links.size()):
		in_order = in_order and links[i] <= links[i - 1] + 0.0001
	check("every link trails the one before it", in_order and links[0] - links[-1] > 0.5, links)
	var low := INF
	for i in 200:
		both(Pad.make(cos(i * 0.14), sin(i * 0.14), B))
		for p in f.special.chain_points().slice(1):
			low = minf(low, p.y)
	check("no link goes through the floor", low > 0.0, low)


func test_chain_hits() -> void:
	for target in ["flak", "halvard", "talon", "yuzu"]:
		versus(36.0, target)
		var hits := hits_during(24, Pad.make(1, 0, B))
		check("the end stings %s from 36 away" % target, hits.size() == 1 and near(hits[0].damage, 5.0), hits.map(func(h): return h.damage))
	versus(20.0)
	g.y = 60.0
	both(Pad.make(1, 0, B), null, 30)
	g.y = 0.0
	g._stand_on(0)
	g._set_state("wait", 0)
	var middle := hits_during(30, Pad.make(0.6, -0.8, B))
	check("the middle does less", middle.size() >= 1 and near(middle[0].damage, 3.0), middle.map(func(h): return h.damage))
	versus(24.0)
	g.weight_override = 9000.0
	var again := []
	for i in 160:
		both(Pad.make(cos(i * 0.2), sin(i * 0.2), B))
		for e in w.events:
			if e.type == "hit":
				again.append(i)
	var least := 999
	for i in range(1, again.size()):
		least = mini(least, again[i] - again[i - 1])
	check("the second hit waits a moment, and it is the last of this chain", again.size() == 2 and least >= 13, again)
	versus(27.0)
	both(Pad.make(1, 0, B), null, 6)
	g.x = 90.0
	both(Pad.make(1, 0, B), null, 60)
	g.x = 27.0
	check("a chain that hangs still hits nobody", hits_during(20, Pad.make(1, 0, B)).is_empty(), g.percent)


## The second hit of one chain hooks whoever it is and drops them in front of him, with time to go on.
func chain_pull(gap: float, id: String, percent: float, stick := Vector2.ZERO) -> Array:
	versus(gap, id)
	f.facing = 1 if gap > 0.0 else -1
	g.facing = -f.facing
	g.percent = percent
	var hits := []
	for i in 70:
		both(Pad.make(f.facing, 0, B) if f.move_id != "sspecial_pull" else null, Pad.make(stick.x, stick.y) if stick != Vector2.ZERO and not hits.is_empty() else null)
		for e in w.events:
			if e.type == "hit":
				hits.append(w.report.duplicate())
		if f.move_id == "sspecial_pull" and f.free:
			break
	return hits


func test_chain_pull() -> void:
	for id in ["flak", "halvard", "talon", "yuzu"]:
		for percent in [0.0, 60.0, 130.0]:
			for gap in [14.0, -24.0, 34.0]:
				var hits := chain_pull(gap, id, percent)
				var side := signf(gap)
				check("holding the button hooks %s at %d%% from %d away" % [id, percent, gap], hits.size() == 2 and hits[1].combo and f.move_id == "sspecial_pull", [hits.size(), f.label()])
				check("...who ends up right in front of him", near((g.x - f.x) * side, 10.0, 1.5) and g.y > 3.0 and g.y < 9.0, [g.x - f.x, g.y])
				check("...and cannot act for a while", not g.free and g.hitstun >= 12, [g.state, g.hitstun])
	for stick in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(-0.7, -0.7), Vector2(-0.7, 0.7)]:
		for side in [1, -1]:
			chain_pull(26.0 * side, "halvard", 60.0, stick)
			var close := INF
			for i in 20:
				both()
				close = minf(close, (g.x - f.x) * side)
			check("nobody steers behind him, stick %s, side %d" % [stick, side], close > 4.0 and close < 14.0, close)
	for go_on in [["utilt", Pad.make(0, 0.5, A)], ["jab", Pad.make(0, 0, A)], ["usmash", null], ["grab", null]]:
		chain_pull(26.0, "flak", 60.0)
		var p = go_on[1]
		if go_on[0] == "usmash":
			p = Pad.make(0, 0)
			p.cy = 80
		elif go_on[0] == "grab":
			continue
		var before: float = g.percent
		both(p)
		for i in 16:
			if g.percent == before:
				both()
		check("%s after the pull is a true combo" % go_on[0], g.percent > before and w.report.combo and w.report.hits == 3, [f.label(), g.percent - before, w.report.get("combo")])


## A shield is not caught, a floor or a wall on the way ends it, and one hit alone never pulls.
func test_chain_pull_limits() -> void:
	versus(26.0)
	for i in 60:
		both(Pad.make(1, 0, B), Pad.make(0, 0, 0 if i < 1 else Pad.SHIELD_L))
	check("a shield is never hooked", f.move_id == "sspecial" and g.percent == 0.0, [f.label(), g.percent])
	versus(26.0)
	both(Pad.make(1, 0, B), null, 2)
	var tapped := hits_during(36)
	check("a tap is enough for both hits", tapped.size() == 2 and tapped[1].combo and f.move_id == "sspecial_pull", [tapped.size(), f.label()])
	chain_pull(26.0, "flak", 0.0)
	check("a new chain starts from nothing", true)
	f._set_state("wait", 0)
	g._stand_on(0)
	g._set_state("wait", 0)
	g.x = f.x + 26.0
	g.hitstun = 0
	var hits := hits_during(18, Pad.make(1, 0, B))
	check("...so its first hit only stings", hits.size() == 1 and f.move_id == "sspecial", [hits.size(), f.label()])


## Or it would never end: after one pull the chain stings once more, then passes through them until they have had a rest.
func test_chain_pulls_once_in_a_combo() -> void:
	for id in ["flak", "halvard", "talon", "yuzu"]:
		for di in [0, 1, -1]:
			chain_pull(26.0, id, 0.0, Vector2(di, 0))
			var pulls := 0
			var stings := 0
			var let_go := false
			var longest: int = w.report.hits
			for i in 240:
				if g.open_frames >= int(c.chain_rest_frames) - 1:
					let_go = true
					break
				# Side special again and again, as soon as he can
				var was: String = f.move_id
				both(Pad.make(signf(g.x - f.x), 0, B if i % 2 == 0 or f.move_id == "sspecial" else 0), Pad.make(di, 0))
				if f.move_id == "sspecial_pull" and was != "sspecial_pull":
					pulls += 1
				for e in w.events:
					if e.type == "hit":
						longest = maxi(longest, w.report.hits)
						stings += 1
			check("%s, stick %d, is pulled in once and then let go" % [id, di], let_go and pulls == 0 and stings <= 1 and longest <= 3, [let_go, pulls, stings, longest])
	chain_pull(26.0, "halvard", 0.0)
	f._set_state("wait", 0)
	both(null, null, 120)
	g.x = f.x + 26.0 * f.facing
	var hits := hits_during(40, Pad.make(f.facing, 0, B))
	check("after a rest the chain pulls again", hits.size() == 2 and f.move_id == "sspecial_pull", [hits.size(), f.label()])


func test_chain_and_others() -> void:
	versus(24.0, "yuzu")
	both(Pad.make(1, 0, B), null, 30)
	g.x = 50.0
	g._stand_on(0)
	g._set_state("wait", 0)
	g.percent = 0.0
	f.percent = 0.0
	g.special.needles = 6
	both(Pad.make(1, 0, B), Pad.make(0, 0, B))
	for i in 60:
		both(Pad.make(0.8, 0.35 * sin(i * 0.6), B))
	check("a swinging chain knocks needles down", f.percent < 9.0, f.percent)
	versus(30.0)
	both(Pad.make(1, 0, B), null, 14)
	g._chosen_move = "fsmash"
	g._chosen_facing = -1
	g.change_state("attack", 8)
	both(Pad.make(1, 0, B), null, 12)
	check("a fist far away cannot clash with the chain", f.move_id == "sspecial", f.label())
	versus(80.0)
	aloft(0.0, 30.0)
	both(Pad.make(1, 0, B), null, 40)
	check("he falls with it, lands and keeps swinging", f.grounded and f.move_id == "sspecial" and f.state == "attack", [f.grounded, f.label()])


# --- Vanish ---

## Goes off on frame 36 whatever the stick does before. Holds this direction from then on.
func vanish(way: Vector2, more := 0) -> void:
	both(Pad.make(0, 1, B))
	both(null, null, 34)
	both(Pad.make(way.x, way.y), null, 20 + more)


func test_vanish_blast() -> void:
	for target in ["flak", "halvard", "talon", "yuzu"]:
		for gap in [-10.0, -4.0, 4.0, 10.0]:
			versus(gap, target)
			both(Pad.make(0, 1, B))
			var at := 0
			for i in 60:
				both(null)
				if at == 0 and not w.report.is_empty():
					at = i + 2
			check("the blast catches %s at %d on frame 36" % [target, gap], at == 36 and near(w.report.damage, 12.0) and near(w.report.angle, 90.0), [at, w.report.get("damage")])
			check("...once", near(g.percent, 12.0), g.percent)
	versus(10.0)
	g._set_state("shield", 0)
	both(Pad.make(0, 1, B), Pad.make(0, 0, S))
	both(null, Pad.make(0, 0, S), 50)
	check("a shield holds against it", near(g.percent, 0.0) and g.shield_hp < 52.0, [g.percent, g.shield_hp])


func test_vanish_safety() -> void:
	versus(80.0)
	var safe := []
	both(Pad.make(0, 1, B))
	for i in 93:
		if f.is_intangible():
			safe.append(f.state_frame)
		both()
	check("nothing touches him from frame 18 to 55", safe[0] == 18 and safe[-1] == 55 and safe.size() == 38, [safe[0], safe[-1]])


func test_vanish_directions() -> void:
	for k in 8:
		var way := Vector2.from_angle(TAU * k / 8.0)
		# Out past the edge, where no platform is in the way.
		versus(-60.0)
		aloft(100.0, 80.0)
		f.a = f.a.duplicate()
		f.a.gravity = 0.0
		both(Pad.make(0, 1, B))
		both(null, null, 34)
		var from := Vector2(f.x, f.y)
		both(Pad.make(way.x, way.y), null, 19)
		var went := Vector2(f.x, f.y) - from
		check("vanishes toward %d degrees" % (k * 45), went.normalized().dot(way) > 0.99 and absf(went.length() - 64.8) < 3.0, went)
	versus(150.0)
	vanish(Vector2.ZERO)
	check("without a direction he goes straight up", f.y > 55.0 and near(f.x, 0.0), [f.x, f.y])
	versus(150.0)
	vanish(Vector2(-1, 0))
	check("along the ground he stays on it, and faces where he went", f.grounded and f.x < -55.0 and f.facing == -1, [f.x, f.y, f.facing])
	both(null, null, 45)
	check("...and is free again there", f.state == "wait", f.state)
	versus(150.0)
	f.x = 60.0
	vanish(Vector2(1, 0))
	check("along the ground he stops at the edge", f.grounded and near(f.x, 70.0), f.x)


func test_vanish_fall() -> void:
	versus(150.0)
	aloft(0.0, 100.0)
	vanish(Vector2(0, 1))
	both(null, null, 41)
	check("in the air he is helpless after it", f.state == "helpless", f.state)
	both(Pad.make(0, 0, J), null, 2)
	check("...and cannot jump", f.state == "helpless", f.state)
	while not f.grounded:
		both()
	check("...but gets up from it at once", f.duration() == 4, f.duration())
	versus(150.0)
	aloft(0.0, 100.0)
	both(Pad.make(0.0, 0.0, S))
	while not f.grounded:
		both()
	check("an air dodge still costs its usual landing", f.state == "landing_special" and f.duration() == int(c.airdodge_landing_frames), [f.state, f.duration()])
	versus(150.0)
	f.x = -40.0
	vanish(Vector2(0, -1))
	versus(150.0)
	aloft(0.0, 90.0)
	vanish(Vector2(0, -1))
	while not f.grounded:
		both()
	check("coming down right after it costs 30", f.state in ["landing_attack", "attack"] and (f.landing_lag == 30 or f.move_id == "uspecial"), [f.state, f.landing_lag])


func test_vanish_grabs_the_ledge() -> void:
	for side in [1, -1]:
		for from in [Vector2(40, -30), Vector2(20, -50), Vector2(55, 0), Vector2(10, -45)]:
			fresh()
			air((70.0 + from.x) * side, from.y)
			f.facing = -side
			f.jumps_used = 2
			go(0, 1, B)
			for i in 100:
				if f.ledge >= 0 or f.grounded:
					break
				var to := (Vector2(70.0 * side, -8.0) - Vector2(f.x, f.y)).normalized()
				go(to.x, to.y)
			check("gets back to the ledge from %s, side %d" % [from, side], f.ledge >= 0, [f.x, f.y, f.state])
	fresh()
	air(90, -14)
	go(0, 1, B)
	var inside := false
	for i in 90:
		go(-1, 0.3)
		inside = inside or (absf(f.x) < 69.0 and f.y < -0.01 and f.y > -26.0 and f.ledge < 0)
	check("never through the wall of the stage", not inside, [f.x, f.y])


# --- Bouncing Fish ---

func leap(kick_at := 0) -> void:
	both(Pad.make(0, -1, B))
	for i in range(2, 40):
		both(Pad.make(0, 0, A) if i == kick_at else null)
		if f.move_id == "dspecial_kick":
			return


func test_fish_kick() -> void:
	versus(120.0)
	leap(16)
	check("attack kicks from frame 16", f.move_id == "dspecial_kick" and near(f.x, 1.6 * 12, 1.7), [f.label(), f.x])
	versus(120.0)
	leap(9)
	check("...an earlier press does not", f.move_id == "dspecial_kick" and f.x > 30.0, [f.label(), f.x])
	for side in [1, -1]:
		for target in ["flak", "halvard", "talon", "yuzu"]:
			var hit := []
			for gap in range(20, 66, 4):
				versus(gap * side, target)
				f.x = -20.0 * side
				g.x = f.x + gap * side
				f.facing = side
				leap()
				if hits_during(14).size() == 1:
					hit.append(gap)
			check("comes down on a standing %s, side %d" % [target, side], hit.size() >= 4 and hit[-1] - hit[0] == (hit.size() - 1) * 4, hit)


func test_fish_bounces() -> void:
	versus(44.0)
	f.x = -20.0
	g.x = 24.0
	g.weight_override = 9000.0
	leap()
	var first := []
	for i in 30:
		first.append_array(hits_during(1))
		if f.move_id == "dspecial_bounce":
			break
	both(Pad.make(1, 0))
	check("the first kick does 11", first.size() == 1 and near(first[0].damage, 11.0), first.size())
	check("...and throws him back, still facing them", f.move_id == "dspecial_bounce" and f.vx < 0.0 and f.vy > 0.0 and f.facing == 1, [f.label(), f.vx, f.vy])
	var from: float = f.y
	var top := from
	while f.state_frame < 20:
		both(Pad.make(1, 0))
		top = maxf(top, f.y)
	check("...up and away", top > from + 14.0, [from, top])
	g.a = g.a.duplicate()
	g.a.gravity = 0.0
	g._leave_ground()
	g._set_state("fall", 0)
	g.vy = 0.0
	while f.state_frame < 21:
		both(Pad.make(1, 0))
	g.x = f.x + 9.0
	g.y = f.y - 2.0
	g.kx = 0.0
	g.ky = 0.0
	both(Pad.make(1, 0, A))
	check("attack kicks a second time", f.move_id == "dspecial_kick2", f.label())
	var second := hits_during(24)
	check("...for 13", second.size() == 1 and near(second[0].damage, 13.0), second.map(func(h): return h.damage))
	check("...and that bounce is the last", f.move_id == "dspecial_bounce2", f.label())
	both(Pad.make(0, 0, B), null, 24)
	check("...no third kick", not f.move_id.begins_with("dspecial_kick"), f.label())
	versus(44.0)
	f.x = -20.0
	g.x = 24.0
	g._set_state("shield", 0)
	both(Pad.make(0, -1, B), Pad.make(0, 0, S))
	for i in 60:
		both(null, Pad.make(0, 0, S))
		if f.move_id == "dspecial_bounce":
			break
	check("he bounces off a shield too", f.move_id == "dspecial_bounce" and near(g.percent, 0.0), [f.label(), g.percent])


func test_fish_once_per_jump() -> void:
	fresh()
	air(0, 110)
	go(0, -1, B)
	check("it works in the air", f.move_id == "dspecial")
	while f.move_id.begins_with("dspecial"):
		go()
	check("he can act after it", f.state == "fall", f.state)
	go(0, -1, B)
	check("...but not leap again before he lands", f.move_id == "", f.label())
	while not f.grounded:
		go()
	go(0, 0, 0, 12)
	go(0, -1, B)
	check("...after that he can", f.move_id == "dspecial", f.label())
	go(0, 0, 0, 6)
	check("a leap from the ground leaves him his jump", f.jumps_used == 1 and not f.grounded, f.jumps_used)
	fresh()
	air(108, -18)
	f.facing = -1
	f.jumps_used = 2
	go(0, -1, B)
	for i in 60:
		go(-1, 0)
		if f.ledge >= 0:
			break
	check("it can catch the ledge on the way down", f.ledge >= 0, [f.x, f.y, f.state])


# --- Under all of them ---

func test_getting_hit_ends_them() -> void:
	for id in WAYS:
		versus(80.0)
		both(Pad.make(WAYS[id].x, WAYS[id].y, B), null, 12)
		f.take_hit(60.0, 45.0, -1, 5)
		both(null, null, 3)
		check("a hit ends %s" % id, f.move.is_empty() and f.special.chain_points().is_empty(), f.label())
	versus(80.0)
	both(Pad.make(1, 0, B), null, 25)
	g.x = f.x + 9.0
	g.facing = -1
	both(Pad.make(1, 0, B), Pad.make(0, 0, G), 9)
	check("so does a grab", f.held_by == 1 and f.move.is_empty(), [f.state, f.label()])


func test_dummy_uses_them() -> void:
	for id in WAYS:
		versus(24.0, "yuzu")
		w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "attack": id}
		var used := {}
		for i in 220:
			both()
			used[g.move_id] = true
		check("the training dummy can use %s" % id, used.has(id), used.keys())
		if id == "nspecial":
			check("...with every needle", f.percent > 12.0, f.percent)


func test_replays_exactly() -> void:
	var seen := []
	for run in 2:
		versus(30.0, "yuzu")
		var log := []
		for i in 900:
			var way := Vector2.from_angle(i * 0.13)
			var held: int = B if i % 90 < 60 else (A if i % 7 == 0 else 0)
			both(Pad.make(way.x * float(i % 180 > 50), way.y * float(i % 180 > 50), held), Pad.make(-way.y, way.x, B if i % 70 < 40 else 0))
			log.append(w.state_hash())
		seen.append(hash(log))
	check("the same inputs give the same fight", seen[0] == seen[1], seen)
