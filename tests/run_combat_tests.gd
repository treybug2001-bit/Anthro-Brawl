extends "res://tests/combat_base.gd"
## Combat tests. Run:
##   Godot --headless --path . --script res://tests/run_combat_tests.gd


# --- The hit sequence ---

func test_given_example() -> void:
	versus()
	float_target()
	test_move()
	g.percent = 40.0
	g.weight_override = 100.0
	check("test hit connects on frame 2", swing() == 2)
	check("victim is at 50% after the hit", near(g.percent, 50.0), g.percent)
	check("knockback 80", near(w.report.knockback, 80.0), w.report.knockback)
	check("hitstun 32", g.hitstun == 32, g.hitstun)
	check("hitlag 6 for both", g.hitlag == 6 and f.hitlag == 6, [f.hitlag, g.hitlag])
	check("launch speed 2.4", near(w.report.speed, 2.4), w.report.speed)
	check("knockback of exactly 80 tumbles", g.state == "launched", g.state)

	var at := Vector2(g.x, g.y)
	both(null, null, 6)
	check("frozen in place for 6 frames", Vector2(g.x, g.y) == at and f.state_frame == 2, [g.x, g.y, f.state_frame])
	both()
	var first := Vector2(g.x, g.y).distance_to(at + Vector2(0, -g.a.gravity))
	check("frame 7 moves at the full 2.4 (gravity separate)", absf(first - 2.4) < 0.001, first)
	check("attacker moves on at the same time", f.state_frame == 3, f.state_frame)
	both()
	check("launch speed fades by 0.051", absf(sqrt(g.kx * g.kx + g.ky * g.ky) - 2.349) < 0.0001)
	both(null, null, 30)
	check("still in hitstun on its 32nd frame", g.state == "launched" and not g.free, g.state)
	both()
	check("free on the 33rd", g.state == "tumble" and g.free, g.state)


func test_formulas() -> void:
	check("weaker knockback does not tumble", Combat.knockback(50, 10, 101, 100, 20) < 80.0)
	check("heavier characters are launched less", Combat.knockback(50, 10, 104, 100, 20) < Combat.knockback(50, 10, 75, 100, 20))
	check("hitlag: 5 damage 4, 18 damage 9", Combat.hitlag(5) == 4 and Combat.hitlag(18) == 9)
	check("361 on the ground: flat when weak, 44 when strong", Combat.launch_angle(361, 31.9, true, c) == 0.0 and Combat.launch_angle(361, 32.0, true, c) == 44.0)
	check("361 in the air is 45", Combat.launch_angle(361, 10, false, c) == 45.0)
	check("other angles are left alone", Combat.launch_angle(70, 10, true, c) == 70.0)
	var light := Combat.set_knockback(80, 75, 100, 0)
	var middle := Combat.set_knockback(80, 87, 100, 0)
	check("shine floors light characters only", light >= 80.0 and middle < 80.0, [light, middle])


func test_weak_hits() -> void:
	versus()
	test_move({}, {"damage": 3.0, "angle": 361.0, "bkb": 0.0})
	swing()
	check("weak 361 leaves a grounded victim standing", g.state == "hurt_ground" and w.report.angle == 0.0, [g.state, w.report.angle])
	both(null, null, g.hitlag + 1)
	check("...and slides them back", g.grounded and g.kx > 0.0 and g.ky == 0.0, [g.grounded, g.kx, g.ky])
	versus()
	test_move({}, {"damage": 6.0, "angle": 80.0, "bkb": 10.0})
	swing()
	check("weak upward hits lift without tumble", g.state == "hurt_air", g.state)
	var stun: int = g.hitstun
	var lag: int = g.hitlag
	var landed := false
	for i in lag + stun:
		both()
		landed = landed or g.state == "hurt_ground"
	check("landing does not shorten hitstun", landed and not g.free, [landed, g.free, g.state])
	both()
	check("free right after it", g.free, g.state)


func test_direction() -> void:
	versus(-4.0)
	test_move({}, {"pos": [0.0, 6.0], "radius": 6.0})
	swing()
	both(null, null, g.hitlag + 1)
	check("a hit behind the attacker sends backward", g.kx < 0.0, g.kx)
	check("the victim turns to face the attacker", g.facing == 1)


func test_knockdown() -> void:
	versus()
	test_move({}, {"bkb": 70.0, "angle": 60.0})
	swing()
	var seen := []
	for i in 400:
		both()
		if seen.is_empty() or seen[-1] != g.state:
			seen.append(g.state)
	check("tumbling into the floor: knocked down, get up, stand", seen == ["launched", "tumble", "knockdown", "down", "getup", "wait"] or seen == ["launched", "knockdown", "down", "getup", "wait"], seen)
	versus()
	float_target()
	test_move({}, {"bkb": 70.0, "angle": 60.0})
	swing()
	for i in 200:
		both()
		if g.state == "tumble":
			break
	both(null, Pad.make(1, 0))
	check("a flick left or right leaves tumble", g.state == "fall", g.state)


func test_hits_from_ledge() -> void:
	versus()
	test_move({"hitboxes": []})
	g.x = 73.0
	g.y = -8.0
	g._leave_ground()
	g._set_state("fall", 0)
	both(null, null, 60)
	check("target hangs on the ledge", g.state == "ledge_hang", g.state)
	f.x = 68.0
	test_move({}, {"pos": [5.0, -6.0]})
	swing()
	check("a hit knocks them off it", g.ledge < 0 and w.ledges[1].occupant < 0 and g.state in ["hurt_air", "launched"], [g.ledge, g.state])


func test_off_the_edge() -> void:
	versus()
	f.x = 60.0
	g.x = 66.0
	test_move({}, {"angle": 0.0, "bkb": 40.0, "damage": 5.0})
	swing()
	var seen := []
	for i in 40:
		both()
		if not g.state in seen:
			seen.append(g.state)
	check("sliding off the edge keeps the hitstun", "hurt_ground" in seen and "hurt_air" in seen, seen)


# --- Hitboxes and hurtboxes ---

func test_lowest_id_wins() -> void:
	versus()
	var m := test_move()
	var weak: Dictionary = m.hitboxes[0].duplicate()
	weak.id = 1
	weak.damage = 3.0
	m.hitboxes = [m.hitboxes[0], weak]
	swing()
	check("both hitboxes touch, the lower ID hits", near(w.report.damage, 10.0) and w.report.box == 0, w.report.damage)
	# Tipper: only the outer box reaches from far away.
	versus(13.0)
	m = test_move({}, {"pos": [3.0, 6.0]})
	weak = m.hitboxes[0].duplicate()
	weak.id = 1
	weak.damage = 3.0
	weak.pos = [9.0, 6.0]
	m.hitboxes = [m.hitboxes[0], weak]
	swing()
	check("at the tip only the other one hits", near(w.report.get("damage", 0.0), 3.0), w.report)


func test_hit_groups() -> void:
	versus()
	var m := test_move({}, {"active": [2, 12], "angle": 90.0, "bkb": 0.0, "kbg": 0.0})
	swing()
	var hits := 0
	for i in 40:
		both()
		hits += w.events.size()
	check("one group hits once", hits == 0, hits)
	versus()
	m = test_move({"refresh": [{"frame": 6, "group": 0}, {"frame": 10, "group": 0}]}, {"active": [2, 12], "angle": 90.0, "bkb": 15.0, "kbg": 0.0})
	swing()
	hits = 1
	for i in 60:
		both()
		hits += w.events.size()
	check("refreshing twice gives three hits", hits == 3, hits)
	check("...which is a true combo", w.report.hits == 3 and w.report.combo, w.report.hits)


func test_protected_bodies() -> void:
	versus()
	test_move()
	g.invincible = 60
	swing()
	check("attacks pass through an intangible target", g.percent == 0.0 and f.hitlag == 0)
	versus()
	test_move()
	g.character.moves.jab = {"name": "Guard", "clip": "idle", "frames": 30, "iasa": 30, "landing_lag": 0, "autocancel": [], "hitboxes": [],
		"hurtboxes": [{"active": [1, 30], "state": "invincible"}]}
	both(Pad.make(0, 0, A), Pad.make(0, 0, A))
	both()
	check("an invincible target takes nothing", g.percent == 0.0 and g.state == "attack", g.percent)
	check("...but the attacker still gets hitlag", f.hitlag == 6, f.hitlag)


func test_hurtboxes_follow_pose() -> void:
	versus(40.0)
	both()
	var standing: float = g.hurtboxes[0].from.y
	both(null, Pad.make(0, -1), 20)
	check("crouching lowers the head hurtbox", g.hurtboxes[0].from.y < standing - 2.0, [standing, g.hurtboxes[0].from.y])
	# A high hitbox that hits a standing target but not a crouching one.
	for crouch in [false, true]:
		versus()
		test_move({}, {"pos": [6.0, standing + 1.5], "radius": 1.0, "active": [2, 2]})
		both(null, Pad.make(0, -1) if crouch else null, 20)
		both(Pad.make(0, 0, A), Pad.make(0, -1) if crouch else null)
		both(null, Pad.make(0, -1) if crouch else null)
		check("a high hitbox %s" % ("misses a crouch" if crouch else "hits a standing head"), (g.percent == 0.0) == crouch, g.percent)


func test_swept_hitbox() -> void:
	versus(30.0)
	test_move({}, {"active": [2, 4], "radius": 1.0, "pos": [0.0, 6.0]})
	both(Pad.make(0, 0, A))
	both()
	f.x = 60.0
	both()
	check("a hitbox that jumps past a target in one frame still hits", g.percent > 0.0, g.percent)


# --- Staling and charge ---

func test_staling() -> void:
	versus()
	check("fresh move: full damage", near(Combat.stale_mult([], "jab", c), 1.0))
	check("newest slot costs 9%", near(Combat.stale_mult(["jab"], "jab", c), 0.91))
	check("oldest slot costs 1%", near(Combat.stale_mult(["a", "a", "a", "a", "a", "a", "a", "a", "jab"], "jab", c), 0.99))
	var full := []
	full.resize(9)
	full.fill("jab")
	check("all nine: 45% less", near(Combat.stale_mult(full, "jab", c), 0.55))
	test_move({}, {"kbg": 0.0, "bkb": 0.0})
	swing()
	both(null, null, 60)
	g.x = 6.0
	var before: float = g.percent
	swing()
	check("the second hit in a row deals 91%", near(g.percent - before, 9.1), g.percent - before)
	check("the queue holds what landed", f.stale == ["jab", "jab"], f.stale)


func test_charge() -> void:
	var deals := []
	var full: float = f.character.moves.fsmash.hitboxes[0].damage
	for held in [1, 30, 90]:
		versus(60.0)
		both(Pad.make(1, 0, A))
		var total := 1
		var charged := 0
		var damage := 0.0
		while f.state == "attack" and total < 300:
			charged = f.charge
			damage = f.damage_of(f.move.hitboxes[0])
			both(Pad.make(1, 0, A) if total < held else null)
			total += 1
		deals.append([total, charged, damage])
	check("a tapped smash is not charged", deals[0][1] == 0 and near(deals[0][2], full), deals)
	check("charging adds its frames to the move", deals[1][0] == deals[0][0] + 30 - int(f.character.moves.fsmash.charge_frame), deals)
	check("a full charge is 60 frames and 1.37 times damage", deals[2][0] == deals[0][0] + 60 and near(deals[2][2], full * 1.37), deals)
	check("charge multiplier tops out at 1.37", near(Combat.charge_mult(60, c), 1.37))


# --- Clash and trade ---

func test_clash() -> void:
	for case in [[10.0, 10.0, "clash", "clash"], [18.0, 9.0, "clash", "clash"], [18.5, 9.0, "attack", "clash"]]:
		versus(16.0)
		test_move({}, {"damage": case[0], "pos": [7.0, 6.0], "radius": 2.0})
		var m: Dictionary = f.character.moves.jab.duplicate(true)
		m.hitboxes[0].damage = case[1]
		g.character.moves.jab = m
		both(Pad.make(0, 0, A), Pad.make(0, 0, A))
		both()
		check("%s against %s damage: %s" % [case[0], case[1], "cancel out" if case[2] == "clash" else "stronger wins"],
			f.state == case[2] and g.state == case[3] and f.percent == 0.0, [f.state, g.state, f.percent])


func test_trade() -> void:
	# Aerial attacks do not clash. Both land.
	versus(8.0)
	for q in [f, g]:
		q._leave_ground()
		q.y = 40.0
		q._set_state("fall", 0)
	test_move({}, {"damage": 10.0, "pos": [7.0, 6.0], "radius": 3.0})
	g.character.moves.jab = f.character.moves.jab
	for q in [f, g]:
		q._chosen_move = "jab"
		q._chosen_facing = q.facing
		q.change_state("air_attack")
	both(null, null, 1)
	check("aerials trade", f.percent == 10.0 and g.percent == 10.0, [f.percent, g.percent])
	check("and the trade is even", f.hitstun == g.hitstun and f.hitlag == g.hitlag and near(f.x + g.x, 8.0))


# --- Flak's moves ---

func test_move_table() -> void:
	var m: Dictionary = f.character.moves
	var got := []
	for id in ["jab", "usmash", "shine"]:
		var h: Dictionary = m[id].hitboxes[0]
		got.append([id, h.active, h.damage, h.angle, h.bkb, h.kbg])
	check("jab and shine match the given table, up smash its frames and angle", got == [["jab", [2, 3], 4.0, 70.0, 0.0, 100.0], ["usmash", [7, 17], 16.0, 80.0, 32.0, 104.0], ["shine", [1, 1], 5.0, 0.0, 0.0, 100.0]], got)
	check("shine has set knockback", m.shine.hitboxes[0].has("set_knockback"))


func test_attack_inputs() -> void:
	var up = Pad.make(0, 1, A)
	var cases := {
		"jab": [Pad.make(0, 0, A)], "ftilt": [Pad.make(0.5, 0, A)], "utilt": [Pad.make(0, 0.5, A)], "dtilt": [Pad.make(0, -0.5, A)],
		"fsmash": [Pad.make(1, 0, A)], "usmash": [up], "dsmash": [Pad.make(0, -1, A)], "shine": [Pad.make(0, -1, B)],
	}
	for id in cases:
		fresh()
		both(cases[id][0])
		check("input for " + id, f.move_id == id and f.state_frame == 1, f.label())
	fresh()
	go(1)
	go(1, 0, 0, 3)
	go(1, 0, A)
	check("attack just after a dash starts is forward smash", f.move_id == "fsmash", f.label())
	fresh(-60)
	go(1, 0, 0, 9)
	go(1, 0, A)
	check("later in the dash it is dash attack", f.move_id == "dash_attack", f.label())
	fresh(-60)
	go(1, 0, 0, 20)
	go(1, 0, A)
	check("and from a run", f.move_id == "dash_attack", f.label())
	fresh(-60)
	go(1, 0, 0, 20)
	go(1, 0, J)
	go(0, 1, A)
	check("jump then up and attack: up smash out of a run, still sliding", f.move_id == "usmash" and f.grounded and f.vx > 1.0, [f.label(), f.vx])
	fresh()
	go(0, 1)
	go(0, 1, A)
	check("tapping up, then attack a frame later, is still up smash", f.move_id == "usmash", f.label())
	fresh()
	go(0, -1, 0, 20)
	go(0, -1, A)
	check("attack while crouching is down tilt", f.move_id == "dtilt", f.label())
	fresh()
	go(-0.5, 0, A)
	check("tilts can turn around", f.move_id == "ftilt" and f.facing == -1, f.facing)
	for dir in [[80, 0, "fsmash", 1], [-80, 0, "fsmash", -1], [0, 80, "usmash", 1], [0, -80, "dsmash", 1]]:
		fresh()
		var p = Pad.new()
		p.cx = dir[0]
		p.cy = dir[1]
		both(p)
		check("right stick %s %s" % [dir[2], "left" if dir[3] < 0 else ""], f.move_id == dir[2] and f.facing == dir[3], f.label())
	versus(60.0, "talon")
	g.character.moves.clear()
	both(null, Pad.make(0, 0, A), 5)
	check("a character without moves does nothing", g.state == "wait", g.state)


## Up and behind on the stick: the up tilt comes out facing the other way, on the same frame.
func test_up_tilt_turns_around() -> void:
	for face in [1, -1]:
		fresh()
		f.facing = face
		go(-0.4 * face, 0.6, A)
		check("up and behind, facing %d: up tilt the other way on frame 1" % face, f.move_id == "utilt" and f.state_frame == 1 and f.facing == -face, [f.label(), f.facing])
		var side := 0.0
		for i in 4:
			go()
		for h in f.hitboxes:
			side = maxf(side, (h.to.x - f.x) * -face)
		check("...and it hits on that side", side > 3.0, side)
		fresh()
		f.facing = face
		go(0.4 * face, 0.6, A)
		check("up and in front does not turn", f.move_id == "utilt" and f.facing == face, [f.label(), f.facing])
	fresh()
	go(0, 0.6, A)
	check("straight up does not turn", f.move_id == "utilt" and f.facing == 1, f.facing)
	fresh()
	go(-0.2, 0.6, A)
	check("a stick only slightly off does not turn", f.move_id == "utilt" and f.facing == 1, f.facing)
	fresh()
	for i in 6:
		go(-0.08 * i, 0.1 * i)
	go(-0.45, 0.45, A)
	check("an exact diagonal counts as up", f.move_id == "utilt" and f.facing == -1, [f.label(), f.facing])
	fresh()
	go(-0.6, 0.3, A)
	check("a flat diagonal is still forward tilt", f.move_id == "ftilt" and f.facing == -1, [f.label(), f.facing])
	fresh()
	go(-0.4, 0, 0, 3)
	go(-0.4, 0.6, A)
	check("it cuts a slow turn short", f.move_id == "utilt" and f.facing == -1, [f.label(), f.facing])
	fresh()
	go(-0.4, 0, 0, 30)
	go(0.4, 0.6, A)
	check("and works out of a walk", f.move_id == "utilt" and f.facing == 1, [f.label(), f.facing])
	versus(-8.0, "halvard")
	check("it hits someone standing behind", swing(Pad.make(-0.4, 0.6, A)) > 0 and f.move_id == "utilt", f.label())


## Runs, lets go, and waits this many frames into the skid.
func skid(frames := 4) -> void:
	fresh(-60)
	go(1, 0, 0, 20)
	go(0, 0, 0, frames)


func stick_c(x: int, y: int, lx := 0.0) -> void:
	var p = Pad.make(lx)
	p.cx = x * 80
	p.cy = y * 80
	both(p)


func test_smash_out_of_skid() -> void:
	var flicks := [["forward", 1, 0, "fsmash", 1], ["back", -1, 0, "fsmash", -1], ["up", 0, 1, "usmash", 1], ["down", 0, -1, "dsmash", 1]]
	for frame in [1, 6, int(a.skid_frames)]:
		for q in flicks:
			skid(frame)
			var was: String = f.state
			go(q[1], q[2], A)
			check("skid frame %d, flick %s" % [frame, q[0]], was == "skid" and f.move_id == q[3] and f.state_frame == 1 and f.facing == q[4], [was, f.label(), f.facing])
	for q in flicks:
		for late in [1, 4]:
			skid()
			# With tap jump on, a flick up is a jump by then.
			w.data.settings.tap_jump = late < 3
			go(q[1], q[2], 0, late)
			go(q[1], q[2], A)
			check("attack %d frames after flicking %s" % [late, q[0]], f.move_id == q[3] and f.facing == q[4], [f.label(), f.facing])
		skid()
		stick_c(q[1], q[2])
		check("right stick %s in a skid" % q[0], f.move_id == q[3] and f.facing == q[4], [f.label(), f.facing])
		fresh(-60)
		go(1, 0, 0, 20)
		go(q[1], q[2], A)
		if q[0] != "forward":
			check("flick %s straight out of a run" % q[0], f.move_id == q[3] and f.facing == q[4], [f.label(), f.facing])
	skid()
	var speed: float = f.vx
	go(1, 0, A)
	check("it keeps sliding", f.vx > speed - 0.3 and f.vx > 0.5, [speed, f.vx])
	skid()
	go(0, 0, A)
	check("a plain attack in a skid is a jab", f.move_id == "jab", f.label())
	for q in [[0.5, 0, "ftilt", 1], [-0.5, 0, "ftilt", -1], [0, 0.5, "utilt", 1], [-0.4, 0.6, "utilt", -1], [0, -0.5, "dtilt", 1]]:
		skid()
		go(q[0], q[1], A)
		check("skid, stick %s %s: %s" % [q[0], q[1], q[2]], f.move_id == q[2] and f.facing == q[3] and f.vx > 0.5, [f.label(), f.facing, f.vx])
		fresh(-60)
		go(1, 0, 0, 5)
		go(0, 0, 0, 5)
		go(q[0], q[1], A)
		check("...and while a dash slides out", f.move_id == q[2] and f.facing == q[3], [f.label(), f.facing])
	fresh(-60)
	go(1, 0, 0, 9)
	go(0.5, 0, A)
	check("easing off the stick as you press is still dash attack", f.move_id == "dash_attack", f.label())


## A short dash never becomes a run. Letting go slides out the rest of the dash.
func test_smash_while_a_dash_slides_out() -> void:
	for q in [["forward", 1, 0, "fsmash", 1], ["back", -1, 0, "fsmash", -1], ["up", 0, 1, "usmash", 1], ["down", 0, -1, "dsmash", 1]]:
		for late in [0, 3]:
			fresh(-60)
			w.data.settings.tap_jump = late < 3
			go(1, 0, 0, 5)
			go(0, 0, 0, 5)
			var was: String = f.state
			if late:
				go(q[1], q[2], 0, late)
			go(q[1], q[2], A)
			check("let go of a dash, flick %s, attack %d later" % [q[0], late], was == "dash" and f.move_id == q[3] and f.facing == q[4], [was, f.label(), f.facing])
		fresh(-60)
		go(1, 0, 0, 5)
		go(0, 0, 0, 5)
		stick_c(q[1], q[2])
		check("right stick %s there" % q[0], f.move_id == q[3] and f.facing == q[4], [f.label(), f.facing])
	fresh(-60)
	go(1, 0, 0, 5)
	go(0, 0, 0, 5)
	go(0, 0, A)
	check("a plain attack there is still dash attack", f.move_id == "dash_attack", f.label())
	fresh(-60)
	go(1, 0, 0, 20)
	stick_c(1, 0, 1.0)
	check("right stick while still running is still dash attack", f.move_id == "dash_attack", f.label())


# --- Jump and attack together ---

func top_after(frames := 40) -> float:
	var top := 0.0
	for i in frames:
		go()
		top = maxf(top, f.y)
	return top


func test_hop_attack() -> void:
	go(0, 0, J)
	var short := top_after()
	var full := 0.0
	fresh()
	go(0, 0, J, 9)
	full = top_after()
	for q in [[0, 0, "nair"], [1, 0, "fair"], [-1, 0, "bair"], [0, 0.6, "uair"], [0, -0.6, "dair"]]:
		fresh()
		go(q[0], q[1], J | A)
		check("jump + attack, stick %s %s: no ground attack" % [q[0], q[1]], f.state == "jumpsquat", f.label())
		go(q[0], q[1], J | A, 3)
		check("...%s on the first frame in the air" % q[2], f.move_id == q[2] and f.state_frame == 1 and not f.grounded and f.facing == 1, [f.label(), f.state_frame])
		f.a = f.a.duplicate()
		var top: float = f.y
		for i in 40:
			go(0, 0, J)
			top = maxf(top, f.y)
		check("...and a short hop, even with jump held", near(top, short), [top, short, full])
	for gap in [1, 2]:
		fresh()
		go(0, 0, J)
		go(0, 0, J, gap - 1)
		go(1, 0, J | A)
		go(1, 0, J, 3 - gap)
		go(1, 0, J)
		check("attack %d frames after jump works too" % gap, f.move_id == "fair" and f.short_hop, [f.label(), f.short_hop])
		fresh()
		go(0, 0, A)
		go(0, 0, A, gap - 1)
		go(0, 0, A | J)
		check("jump %d frames after attack cuts the jab short" % gap, f.state == "jumpsquat", f.label())
		go(0, 0, 0, 3)
		check("...into a neutral air", f.move_id == "nair", f.label())
	fresh()
	go(0, 0, A)
	go(0, 0, 0, 3)
	go(0, 0, J)
	check("a jump later than that does not cancel a jab", f.move_id == "jab", f.label())
	fresh()
	go(0, 0, J)
	go(0, 0, J, 3)
	go(0, 0, J | A)
	go(0, 0, J, 8)
	check("attack after takeoff still leaves the full hop to the button", f.move_id == "nair" and not f.short_hop, [f.label(), f.short_hop])
	fresh()
	go(0, 1, A)
	check("flicking up with attack, without a jump button, is still up smash", f.move_id == "usmash", f.label())
	fresh()
	go(0, 0, S, 12)
	go(0, 0, S | J | A)
	go(0, 0, 0, 3)
	check("it works out of shield", f.move_id == "nair", f.label())
	versus(6.0)
	both(Pad.make(0, 0, A))
	both()
	check("the jab hits on frame 2", f.hitlag > 0, f.label())
	both(Pad.make(0, 0, J))
	both(null, null, 8)
	check("a jab that has hit cannot be cut short", f.move_id == "jab", f.label())
	versus(60.0)
	both(Pad.make(0, 0, A))
	both()
	check("attacking does not count as free to act", not f.free, f.free)
	fresh()
	go(1, 0, J | A)
	go(0, 0, 0, 3)
	check("a tapped direction counts even when the stick is back on takeoff", f.move_id == "fair", f.label())


# --- Reverse aerial rush ---

## Runs right, then does what the caller asks, and returns the speed on takeoff.
func test_reverse_aerial_rush() -> void:
	fresh(-60)
	go(1, 0, 0, 20)
	go(1, 0, J)
	go(1, 0, 0, 3)
	var usual: float = f.vx
	check("a normal running jump goes right, facing right", f.state == "jump" and usual > 1.0 and f.facing == 1, [f.state, usual])
	# As long as the window is open. After it he is going the new way already, and so does the jump.
	fresh(-60)
	go(1, 0, 0, 20)
	go(-1, 0, 0, int(c.rush_run_frames) + 3)
	go(-1, 0, J)
	go(-1, 0, 0, 3)
	check("a jump later in the turn goes the new way", f.state == "jump" and f.vx < 0.0 and f.facing == -1, [f.state, f.vx, f.facing])
	for late in [1, 4, int(c.rush_run_frames) - 1]:
		for back in [1.0, 0.0, -1.0]:
			fresh(-60)
			go(1, 0, 0, 20)
			go(-1, 0, 0, late)
			go(back, 0, J)
			check("run, flick back, jump %d later: faces left at once" % late, f.state == "jumpsquat" and f.facing == -1, [f.state, f.facing])
			go(back, 0, 0, 3)
			check("...and takes off right at full running speed, stick %+d" % int(back), f.state == "jump" and near(f.vx, usual) and f.facing == -1, [f.state, f.vx, usual])
	for late in [1, 3]:
		fresh(-60)
		go(1, 0, 0, 5)
		var speed: float = f.vx
		go(-1, 0, 0, late)
		go(-1, 0, J)
		go(0, 0, 0, 3)
		check("dash, flick back, jump %d later: the same" % late, f.state == "jump" and f.vx > 1.0 and f.facing == -1, [f.state, f.vx, speed])
	fresh(-20)
	go(1, 0, 0, 5)
	go(-1, 0, 0, 5)
	go(-1, 0, J)
	go(-1, 0, 0, 3)
	check("a later jump out of a dash dance still goes back", f.state == "jump" and f.vx < -1.0 and f.facing == -1, [f.state, f.vx])
	fresh(-60)
	go(1, 0, 0, 20)
	go(-1, 0, J)
	go(-1, 0, 0, 3)
	check("flick and jump on the same frame does not turn", f.state == "jump" and f.facing == 1, [f.state, f.facing])
	fresh(-20)
	f.vx = 1.2
	go(-1)
	go(-1, 0, J)
	go(-1, 0, 0, 3)
	check("dashing back out of a standing slide is not a rush", f.vx < 0.0, f.vx)
	fresh(-60)
	go(1, 0, 0, 20)
	go(-1, 0, 0, 2)
	go(1, 0, J | A)
	go(1, 0, 0, 3)
	check("with attack: back air on takeoff, flying forward", f.move_id == "bair" and f.facing == -1 and near(f.vx, usual), [f.label(), f.vx])
	var ahead := false
	for i in 8:
		go(1)
		for h in f.hitboxes:
			ahead = ahead or h.to.x > f.x + 4.0
	check("...and it hits ahead", ahead)
	fresh(-60)
	go(1, 0, 0, 20)
	go(-1, 0, 0, 2)
	go(0, 0, J, 9)
	go(0, 0, 0, 30)
	check("held jump gives a full hop", f.x > -20.0, f.x)


func test_iasa() -> void:
	fresh()
	go(0, 0, A)
	var last := int(f.character.moves.jab.iasa)
	while f.state_frame < last - 2:
		go()
	go(0, 0, J)
	check("nothing interrupts before IASA", f.state == "attack" and f.state_frame == last - 1, [f.state, f.state_frame])
	fresh()
	go(0, 0, A)
	go(0, 0, 0, last - 2)
	go(0, 0, J)
	check("on the IASA frame a jump comes out", f.state == "jumpsquat", [f.state, f.state_frame])
	fresh()
	go(0, 0, A)
	var total := 1
	while f.state == "attack":
		go()
		total += 1
	check("left alone, the move lasts its total frames", total == int(f.character.moves.jab.frames) + 1, total)


func test_shine() -> void:
	versus(6.0, "halvard")
	check("shine hits on the frame it is pressed", swing(Pad.make(0, -1, B)) == 1 and g.percent == 5.0, g.percent)
	check("sends straight along the floor", g.state == "hurt_ground" and w.report.angle == 0.0, g.state)
	both(null, null, f.hitlag)
	both(null, null, 2)
	both(Pad.make(0, 0, J))
	check("jump cancels it on frame 4", f.state == "jumpsquat", [f.state, f.state_frame])
	versus(6.0)
	swing(Pad.make(0, -1, B))
	check("light characters fall over", g.state == "launched", g.state)
	air(0, 60, 0.5, -2.0)
	go(0, -1, B)
	check("in the air it stalls the fall", f.state == "air_attack" and f.vy == 0.0, [f.state, f.vy])
	go(0, 0, 0, 3)
	go(0, 0, J)
	check("...and a jump cancels it there too", f.state == "air_jump", f.state)
	air(0, 1.0, 0.0, -1.0)
	go(0, -1, B)
	go(0, 0, 0, 12)
	check("landing during a shine keeps shining", f.state == "attack" and f.move_id == "shine" and f.state_frame == 13 and f.grounded, [f.state, f.state_frame])


## Each attack, from a fair distance, hits a standing target of every size.
func test_moves_reach() -> void:
	var inputs := {"jab": Pad.make(0, 0, A), "ftilt": Pad.make(0.5, 0, A), "utilt": Pad.make(0, 0.5, A), "dtilt": Pad.make(0, -0.5, A),
		"fsmash": Pad.make(1, 0, A), "usmash": Pad.make(0, 1, A), "dsmash": Pad.make(0, -1, A), "shine": Pad.make(0, -1, B)}
	for id in inputs:
		var reach := []
		for target in ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]:
			var far := 0.0
			for gap in range(2, 26):
				versus(gap, target)
				if swing(inputs[id]) > 0:
					far = gap
			reach.append(far)
		print("        %s reaches %s" % [id, reach])
		check(id + " reaches a standing target", reach.min() >= 10.0 and reach.max() <= 22.0, reach)


## On every frame of every attack, the hit reaches well past the head and body,
## so landing an attack does not mean trading with one.
func test_attacks_clear_the_body() -> void:
	for id in f.character.moves:
		if f.character.moves[id].hitboxes.is_empty():
			continue
		hovering()
		f._chosen_move = id
		f._chosen_facing = 1
		f.change_state("air_attack")
		f.update_shapes()
		var least := INF
		for i in int(f.move.frames) - 1:
			var out := -INF
			for h in f.hitboxes:
				var gap := INF
				for b in f.hurtboxes.slice(0, 2):
					gap = minf(gap, h.to.distance_to(Geometry2D.get_closest_point_to_segment(h.to, b.from, b.to)) - b.radius)
				out = maxf(out, gap + h.box.radius)
			if not f.hitboxes.is_empty():
				least = minf(least, out)
			go()
		check(id + " hits well clear of the head and body", least >= 6.5 and least < INF, least)


## Up air: head toward the ground, both legs on top, the whole time it hits.
func test_up_air_is_upside_down() -> void:
	hovering()
	go(0, 1, A)
	for i in 40:
		if not f.hitboxes.is_empty():
			var skull: float = f.pose.point("skull").y
			var hips: float = f.pose.point("hips").y
			var toe: float = f.pose.point(f.hitboxes[0].box.at).y
			check("frame %d: head below, kicking leg above" % f.state_frame, skull < hips - 2.0 and toe > hips + 5.0, [skull, hips, toe])
		go()


# --- Aerials ---

## Active frames and hit values as given. Landing lag is short on purpose.
const FRAME_TABLE := {
	"nair": [[4, 31], 12.0, 361.0, 10.0, 100.0],
	"bair": [[4, 19], 15.0, 361.0, 10.0, 100.0],
}
const LANDING_LAG := {"nair": 6, "fair": 8, "bair": 8, "uair": 7, "dair": 8}


## In the air with room to spare, or height units above the floor.
func rising(height := 60.0, vy := 0.0) -> void:
	air(0, height, 0.0, vy)


## Hanging still, so a whole aerial plays out without landing.
func hovering() -> void:
	rising(100.0)
	f.a = f.a.duplicate()
	f.a.gravity = 0.0


func test_aerial_table() -> void:
	for id in FRAME_TABLE:
		var want: Array = FRAME_TABLE[id]
		var m: Dictionary = f.character.moves[id]
		var h: Dictionary = m.hitboxes[0]
		var frames := [999, 0]
		for box in m.hitboxes:
			frames = [mini(frames[0], box.active[0]), maxi(frames[1], box.active[1])]
		check(id + " matches the given table", [frames, h.damage, h.angle, h.bkb, h.kbg] == want, m)
	check("neutral air drops to 9 damage", f.character.moves.nair.hitboxes[-1].damage == 9.0)


func test_aerial_inputs() -> void:
	for face in [1, -1]:
		for case in [[0, 0, "nair"], [face, 0, "fair"], [-face, 0, "bair"], [0, 1, "uair"], [0, -1, "dair"], [0.6 * face, 0.4, "fair"], [0.4, 0.6, "uair"]]:
			rising()
			f.facing = face
			go(case[0], case[1], A)
			check("%s facing %d" % [case[2], face], f.move_id == case[2] and f.state == "air_attack" and f.facing == face, f.label())
		for case in [[80 * face, 0, "fair"], [-80 * face, 0, "bair"], [0, 80, "uair"], [0, -80, "dair"]]:
			rising()
			f.facing = face
			var p = Pad.make(0, 0)
			p.cx = case[0]
			p.cy = case[1]
			both(p)
			check("right stick %s facing %d" % [case[2], face], f.move_id == case[2], f.label())


## An aerial must not bend the jump: same path with and without one.
func test_aerials_keep_the_jump() -> void:
	for held in [2, 6, 12]:
		for start in [4, 5, 7, 15]:
			var paths := []
			for attack in [0, A]:
				fresh(-30.0)
				var path := []
				for i in range(1, 26):
					go(0.4, 0, (J if i <= held else 0) | (attack if i == start else 0))
					path.append([f.x, f.y])
				paths.append(path)
				if attack:
					check("jump held %d, attack on frame %d: aerial comes out" % [held, start], f.move_id == "fair" or f.history.any(func(h): return h[0] == "fair"), f.history)
			check("...and the jump is unchanged", paths[0] == paths[1])


func test_aerial_drift_and_fast_fall() -> void:
	rising(80.0)
	go(0, 0, A)
	go(1, 0, 0, 10)
	check("you can drift during an aerial", f.vx > 0.7, f.vx)
	go(0, 0)
	go(0, -1)
	check("and fast fall", f.fast_falling and f.vy == -a.fast_fall_speed and f.move_id == "nair", f.vy)
	hovering()
	var iasa := int(f.character.moves.nair.iasa)
	go(0, 0, A)
	go(0, 0, 0, iasa - 3)
	go(0, 0, J)
	check("no jump before IASA", f.move_id == "nair", f.label())
	go()
	go(0, 0, J)
	check("a jump from IASA on", f.state == "air_jump", f.label())
	hovering()
	go(0, 0, A)
	go(0, 0, 0, iasa - 1)
	go(0, 1, A)
	check("or another aerial", f.move_id == "uair" and f.state_frame <= 2, [f.label(), f.state_frame])


## Lands an aerial from a drop and returns the lag that was really served.
func land_aerial(id: String, button := 0) -> int:
	rising(20.0)
	f.character.moves[id].autocancel = []
	var stick: Array = {"nair": [0, 0], "bair": [-1, 0], "fair": [1, 0], "uair": [0, 1], "dair": [0, -0.6]}[id]
	go(stick[0], stick[1], A)
	var lag := 0
	var landed := false
	for i in 90:
		# A press every other frame, so some land right on the landing frame.
		go(0, 0, button if i % 2 == 0 and f.state == "air_attack" else 0)
		if landed:
			if f.state != "landing_attack":
				return lag
			lag += 1
		landed = f.state == "landing_attack"
	return -1


func test_landing_lag() -> void:
	for id in LANDING_LAG:
		var lag := land_aerial(id)
		check("%s lands in %d frames" % [id, LANDING_LAG[id]], lag == LANDING_LAG[id], lag)
		check("...and shield or grab changes nothing", land_aerial(id, S) == lag and land_aerial(id, Pad.GRAB) == lag)


func test_autocancel() -> void:
	var m: Dictionary = f.character.moves.nair
	for case in [[2, true], [3, true], [4, false], [32, false], [33, true], [44, true]]:
		hovering()
		go(0, 0, A)
		while f.state_frame < case[0] - 1:
			go()
		f.y = 0.5
		f.vy = -2.0
		go()
		check("landing on frame %d %s" % [case[0], "auto-cancels" if case[1] else "does not"], f.state == ("landing" if case[1] else "landing_attack"), f.state)
	check("auto-cancel windows are data", m.autocancel == [[1, 3], [33, 44]], m.autocancel)
	# Edge cancel: sliding off a platform ends the lag.
	rising(100.0)
	go(0, 0, A)
	go(0, 0, 0, 9)
	f.x = 67.0
	f.y = 0.5
	f.vy = -2.0
	f.vx = 1.5
	until("fall", 12)
	check("landing lag ends when you slide off an edge", f.state == "fall" or f.ledge >= 0, f.state)


func test_multi_hits() -> void:
	# Close above a standing target, held in place so every hit can land.
	for case in [["fair", 3, 18.0], ["uair", 2, 17.0], ["dair", 7, 0.0]]:
		versus(5.0, "halvard")
		g.a = g.a.duplicate()
		g.a.gravity = 0.0
		f.a = f.a.duplicate()
		f.a.gravity = 0.0
		f.character.moves[case[0]].hitboxes.map(func(h): h.radius = 14.0)
		f._leave_ground()
		f._set_state("fall", 0)
		f.y = 8.0
		f._chosen_move = case[0]
		f._chosen_facing = 1
		f.change_state("air_attack")
		var hits := 0
		for i in 140:
			both()
			g.x = 5.0
			hits += w.events.filter(func(e): return e.type == "hit").size()
		check("%s hits %d times" % [case[0], case[1]], hits == case[1], hits)
		if case[2] > 0.0:
			check("...for full damage each time", near(g.percent, case[2]), g.percent)
		check("...and takes one slot in the stale queue", f.stale == [case[0]], f.stale)
	versus()
	f.stale = ["nair"]
	f._chosen_move = "nair"
	f._leave_ground()
	f._set_state("fall", 0)
	f.y = 6.0
	f.change_state("air_attack")
	check("the next use is weaker", near(f.damage_of(f.move.hitboxes[0]), 12.0 * 0.91))


# --- Meteors and spikes ---

func meteor_hit(cancel: bool, box := {}, height := 50.0) -> void:
	versus(2.0, "halvard")
	for q in [f, g]:
		q._leave_ground()
		q._set_state("fall", 0)
		q.y = height
	var changes := {"angle": 270.0, "bkb": 40.0}
	changes.merge(box, true)
	test_move({"meteor_cancel": cancel}, changes)
	f._chosen_move = "jab"
	f._chosen_facing = 1
	f.change_state("air_attack")
	both()
	while g.hitlag > 0:
		both()


func test_meteor_cancel() -> void:
	meteor_hit(true)
	check("sent straight down", g.ky < 0.0 and near(g.kx, 0.0), [g.kx, g.ky])
	both(null, null, 7)
	both(null, Pad.make(0, 0, J))
	check("too soon on frame 8", g.state != "air_jump", [g.state, g.state_frame])
	both()
	both(null, Pad.make(0, 0, J))
	check("a jump then cancels a meteor", g.state == "air_jump" and g.ky == 0.0 and g.vy > 0.0 and g.hitstun == 0, [g.state, g.ky])
	meteor_hit(false)
	both(null, null, 9)
	both(null, Pad.make(0, 0, J))
	check("a spike cannot be cancelled", g.state != "air_jump" and g.hitstun > 0, g.state)
	meteor_hit(true)
	g.jumps_used = 2
	both(null, null, 9)
	both(null, Pad.make(0, 0, J))
	check("no jump left, no cancel", g.state != "air_jump", g.state)
	meteor_hit(true, {"angle": 45.0})
	both(null, null, 9)
	both(null, Pad.make(0, 0, J))
	check("only downward hits can be cancelled", g.state != "air_jump", g.state)
	meteor_hit(true)
	w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "reset_frames": 45, "meteor_cancel": true}
	for i in 12:
		both()
	check("the dummy can do it on the first frame allowed", g.state == "air_jump" and g.state_frame == 12 - int(c.meteor_cancel_frame) + 1, [g.state, g.state_frame])


func test_down_hits_on_the_ground() -> void:
	versus()
	test_move({"meteor_cancel": true}, {"angle": 290.0, "bkb": 10.0})
	swing()
	both(null, null, f.hitlag + 1)
	check("a weak downward hit keeps the target standing", g.grounded and g.state == "hurt_ground" and g.kx > 0.0, g.state)
	versus()
	test_move({"meteor_cancel": true}, {"angle": 270.0, "bkb": 90.0})
	swing()
	var down: float = w.report.speed
	both(null, null, f.hitlag)
	check("a strong one bounces it off the floor", not g.grounded and near(g.ky, down * c.ground_bounce_mult) and not g.meteor, [g.ky, down])


## The bread and butter: drill, land, shine before the target recovers.
func test_drill_shine() -> void:
	var best := {}
	for height in range(12, 34):
		versus(2.0, "halvard")
		f._leave_ground()
		f._set_state("fall", 0)
		f.y = height
		f.vy = -1.0
		both(Pad.make(0, -1, A))
		for i in 200:
			if f.state != "air_attack":
				break
			both()
		while f.state == "landing_attack":
			both()
		both(Pad.make(0, -1, B))
		if w.report.get("move") == "Shine" and w.report.combo:
			best = w.report.duplicate()
	check("drill into shine is a true combo", not best.is_empty(), w.report)


# --- Hitfalling ---

## Neutral air into a target that hangs in the air. down is the stick during the freeze.
func hitfall(down: Callable, rising_speed := 0.0) -> void:
	versus(5.0, "halvard")
	for q in [f, g]:
		q._leave_ground()
		q._set_state("fall", 0)
		q.y = 60.0
	f.vy = rising_speed
	both(Pad.make(0, 0, A))
	for i in 10:
		if f.hitlag > 0:
			break
		both()
	check("neutral air connects", f.hitlag > 0 and f.state == "air_attack", f.label())
	var n := 0
	while f.hitlag > 0:
		both(Pad.make(0, down.call(n)))
		n += 1


func test_hitfall() -> void:
	hitfall(func(_n): return 0.0)
	check("no input: no fast fall", not f.fast_falling, f.vy)
	hitfall(func(_n): return -1.0)
	check("down held through the freeze: fast fall the moment it ends", f.fast_falling and near(f.vy, -a.fast_fall_speed), f.vy)
	var y0: float = f.y
	both()
	check("...at full speed on the next frame", near(y0 - f.y, a.fast_fall_speed), y0 - f.y)
	hitfall(func(n): return -1.0 if n == 1 else 0.0)
	check("a tap during the freeze is enough", f.fast_falling)
	hitfall(func(_n): return -0.5)
	check("a slight tilt is not", not f.fast_falling)
	hitfall(func(_n): return -1.0, 2.5)
	check("it works on the way up too", f.fast_falling and f.vy < 0.0, f.vy)
	# Down air: the down that chose the move must be let go first.
	for again in [false, true]:
		versus(1.0, "halvard")
		f._leave_ground()
		f._set_state("fall", 0)
		f.y = 16.0
		f.vy = 1.0
		both(Pad.make(0, -1, A))
		check("down air comes out", f.move_id == "dair", f.label())
		while f.hitlag == 0 and f.state == "air_attack":
			both(Pad.make(0, -1))
		check("...and connects", f.hitlag > 0, f.label())
		if again:
			both()
		while f.hitlag > 0:
			both(Pad.make(0, -1))
		check("down %s" % ("let go and pressed again: fast fall" if again else "still held from the input: no fast fall"), f.fast_falling == again, f.fast_falling)
	versus(6.0)
	swing(Pad.make(0, -1, B))
	while f.hitlag > 0:
		both(Pad.make(0, -1))
	check("a grounded attack is not affected", f.grounded and not f.fast_falling)


# --- Knockouts ---

## The prediction must match what really happens to a target that does nothing.
func test_ko_prediction() -> void:
	var right := 0
	var wrong := []
	var kos := 0
	versus(5.0, "halvard")
	f.a = f.a.duplicate()
	f.a.gravity = 0.0
	for angle in [361.0, 0.0, 20.0, 45.0, 80.0, 90.0, 135.0, 180.0, 270.0, 290.0]:
		for spot in [[0.0, 0.0, 0], [60.0, 0.0, 0], [-40.0, 27.0, 1], [0.0, 30.0, -1], [95.0, 20.0, -1], [120.0, -30.0, -1], [-80.0, -10.0, -1]]:
			for pc in [0.0, 60.0, 110.0, 160.0, 230.0, 350.0]:
				f.respawn()
				g.respawn()
				test_move({"meteor_cancel": pc == 160.0}, {"angle": angle, "damage": 14.0, "bkb": 25.0, "kbg": 100.0})
				if spot[2] >= 0:
					g._stand_on(spot[2])
				else:
					g._leave_ground()
					g._set_state("fall", 0)
				f._leave_ground()
				f._set_state("fall", 0)
				g.x = spot[0]
				g.y = spot[1]
				f.x = g.x - 5.0
				f.y = g.y + 2.0  # just off the floor, or the attacker lands
				g.percent = pc
				f._chosen_move = "jab"
				f._chosen_facing = 1
				f.change_state("air_attack")
				both()
				var said := false
				for e in w.events:
					said = said or (e.type == "hit" and e.lethal)
				if g.hitlag == 0:
					wrong.append(["no hit", angle, spot, pc])
					continue
				var meteor_free: bool = g.can_meteor_cancel()
				var happened := false
				# The hitlag, then every frame of stun. On the next one it could act.
				for i in g.hitlag + g.hitstun:
					both()
					if w.events.any(func(e): return e.type == "ko"):
						happened = true
						break
					if g.hitlag == 0 and (g.free or g.state in ["tumble", "knockdown", "down", "wait", "fall", "hurt_ground"] or g.grounded):
						break
					if meteor_free and g.hitlag == 0 and g.state_frame + 1 >= int(c.meteor_cancel_frame):
						break
				kos += int(happened)
				if happened == said:
					right += 1
				else:
					wrong.append([angle, spot, pc, said, happened])
	print("        %d launches checked, %d of them KOs" % [right + wrong.size(), kos])
	check("KO prediction matches what happens", wrong.is_empty(), wrong.slice(0, 6))
	check("with plenty of both", kos > 60 and right - kos > 60, [kos, right])


# --- Crouch cancel, SDI, ASDI, DI ---

const SPEC_HIT := {"damage": 10.0, "bkb": 20.0, "kbg": 100.0, "angle": 45.0}


## The spec's hit: 10 damage to 50%, weight 100. Leaves both frozen on the frame it lands.
func spec_hit(box := {}, crouch := false, percent := 40.0) -> void:
	versus()
	var b := SPEC_HIT.duplicate()
	b.merge(box, true)
	test_move({}, b)
	g.percent = percent
	g.weight_override = 100.0
	g.a = g.a.duplicate()
	if crouch:
		both(null, Pad.make(0, -1), 12)
	both(Pad.make(0, 0, A), Pad.make(0, -1) if crouch else null)
	while w.events.is_empty() and frames_run() < 20:
		both(null, Pad.make(0, -1) if crouch else null)


func frames_run() -> int:
	return f.state_frame


## The rest of the freeze, with the target's stick held this way.
func freeze_out(q = null) -> void:
	while g.hitlag > 0:
		both(null, q)


func test_crouch_cancel_numbers() -> void:
	spec_hit()
	check("standing: 80 knockback, 32 hitstun, 6 hitlag, tumble", near(w.report.knockback, 80.0) and g.hitstun == 32 and g.hitlag == 6 and g.state == "launched", [w.report.knockback, g.hitstun, g.hitlag, g.state])
	freeze_out()
	check("...and 2.4 launch speed", near(Vector2(g.kx, g.ky).length(), 2.4, 0.001), Vector2(g.kx, g.ky).length())
	spec_hit({}, true)
	check("crouching: 53.6 knockback, 21 hitstun, no tumble", near(w.report.knockback, 53.6, 0.001) and g.hitstun == 21 and g.state == "hurt_air", [w.report.knockback, g.hitstun, g.state])
	check("...with the same 6 hitlag", g.hitlag == 6 and f.hitlag == 6, [g.hitlag, f.hitlag])
	check("...and the panel says so", w.report.crouched)
	versus()
	test_move({}, SPEC_HIT)
	g.percent = 40.0
	g.weight_override = 100.0
	both(Pad.make(0, 0, A))
	both(null, Pad.make(0, -1))
	check("the first frame of the crouch counts", near(w.report.knockback, 53.6, 0.001), w.report.knockback)
	spec_hit({"angle": 361.0, "bkb": 0.0}, false, 10.0)
	var standing: float = w.report.angle
	spec_hit({"angle": 361.0, "bkb": 0.0}, true, 10.0)
	check("angle 361 uses the reduced knockback", standing == 44.0 and w.report.angle == 0.0, [standing, w.report.angle, w.report.knockback])


func test_sdi() -> void:
	spec_hit()
	var at := Vector2(g.x, g.y)
	both(null, Pad.make(1, 0))
	check("a push in the freeze moves the target 1 unit", near(g.x - at.x, 1.0) and near(g.y, at.y), g.x - at.x)
	both(null, Pad.make(1, 0), 2)
	check("holding it does nothing more", near(g.x - at.x, 1.0), g.x - at.x)
	both()
	both(null, Pad.make(1, 0))
	check("letting go and pushing again does", near(g.x - at.x, 2.0) and g.sdi_count == 2, [g.x - at.x, g.sdi_count])
	check("the hurtboxes move along", absf(g.hurtboxes[0].from.x - g.x) < 8.0, [g.hurtboxes[0].from.x, g.x])
	spec_hit()
	at = Vector2(g.x, g.y)
	both(null, Pad.make(1, 0))
	both(null, Pad.make(0.707, 0.707))
	check("rolling to a diagonal counts as new", g.sdi_count == 2 and near(g.x - at.x, 1.707, 0.02) and near(g.y - at.y, 0.707, 0.02), [g.sdi_count, g.x - at.x, g.y - at.y])
	both(null, Pad.make(0.8, 0.6))
	check("a small wobble does not", g.sdi_count == 2, g.sdi_count)
	spec_hit()
	both(null, Pad.make(0.5, 0))
	check("a half tilt is too little", g.sdi_count == 0, g.sdi_count)
	versus()
	test_move({}, SPEC_HIT)
	both(Pad.make(0, 0, A), Pad.make(-0.6, 0))
	while w.events.is_empty():
		both(null, Pad.make(-1, 0))
	both(null, Pad.make(-1, 0), 3)
	check("a stick held since before the hit is not an input", g.sdi_count == 0, g.sdi_count)
	spec_hit()
	var fx: float = f.x
	both(Pad.make(1, 0))
	check("the attacker cannot do it", f.x == fx, f.x)
	spec_hit({"damage": 40.0})
	at = Vector2(g.x, g.y)
	while g.hitlag > 0:
		both(null, Pad.make(1, 0) if g.hitlag % 2 == 1 else null)
	check("mashing through a long freeze moves 3 units at most", g.sdi_count >= 6 and near(g.x - at.x, 3.0, 0.001), [g.sdi_count, g.x - at.x])


func test_sdi_bends_the_launch() -> void:
	for q in [[1, 4.0], [2, 8.0], [3, 12.0]]:
		spec_hit({"damage": 16.0, "angle": 45.0})
		for i in q[0]:
			both(null, Pad.make(-0.707, 0.707))
			both()
		freeze_out()
		check("%d pushes across the launch bend it by %d" % q, near(g.di_turn, q[1], 0.1), g.di_turn)
	spec_hit({"damage": 40.0})
	while g.hitlag > 0:
		both(null, Pad.make(-0.707, 0.707) if g.hitlag % 2 == 1 else null)
	check("SDI and DI together stop at 18", near(g.di_turn, 18.0, 0.01), g.di_turn)
	spec_hit()
	both(null, Pad.make(0.707, 0.707))
	freeze_out()
	check("a push along the launch does not bend it", near(g.di_turn, 0.0, 0.05), g.di_turn)


## Hit from the front, a target must stay in front, whatever it does with the stick.
func test_no_steering_behind() -> void:
	var toward := [Vector2(-1, 0), Vector2(-0.707, 0.707), Vector2(-0.707, -0.707)]
	for angle in [0.0, 30.0, 60.0, 80.0, 88.0, 90.0, 290.0, 361.0]:
		var wrong := []
		for side in [1, -1]:
			for stick in toward:
				for mash in [true, false]:
					for pc in [0.0, 90.0]:
						for lifted in [false, true]:
							versus(6.0 * side, "halvard")
							f.facing = side
							g.facing = -side
							if lifted:
								g._leave_ground()
								g.y = 3.0
								g._set_state("fall", 0)
							test_move({}, {"angle": angle, "bkb": 40.0})
							g.percent = pc
							swing()
							var at: float = g.x
							while g.hitlag > 0:
								both(null, Pad.make(stick.x * side, stick.y) if not mash or g.hitlag % 2 == 1 else null)
							var nearest := 99.0
							while g.state in ["hurt_air", "hurt_ground", "launched"]:
								nearest = minf(nearest, (g.x - at) * side)
								both()
							if nearest < -0.001:
								wrong.append([side, stick, mash, pc, lifted, nearest])
		check("hit at %d: no DI or SDI brings the target nearer" % angle, wrong.is_empty(), wrong.slice(0, 3))
	spec_hit({"angle": 135.0})
	freeze_out()
	check("a move made to launch behind still does", g.kx < -1.0, g.kx)


## The same with every one of Flak's attacks, which move him too. A dash attack slides under
## a weakly hit target by itself, so the rule is that steering never makes the difference.
func test_no_steering_behind_real_moves() -> void:
	var inputs := {"jab": Pad.make(0, 0, A), "ftilt": Pad.make(0.5, 0, A), "utilt": Pad.make(0, 0.5, A), "dtilt": Pad.make(0, -0.5, A), "fsmash": Pad.make(1, 0, A),
		"usmash": Pad.make(0, 1, A), "dsmash": Pad.make(0, -1, A), "shine": Pad.make(0, -1, B), "dash_attack": null, "nair": Vector2(0, 0), "fair": Vector2(1, 0), "dair": Vector2(0, -1)}
	for id in inputs:
		var in_front := 0
		var behind := []
		for gap in [4.0, 8.0]:
			for pc in [0.0, 50.0, 100.0, 130.0]:
				var plain := _front_gap(id, inputs[id], gap, pc, Vector2.ZERO)
				if is_nan(plain) or plain < 0.0:
					continue
				in_front += 1
				for stick in [Vector2(-1, 0), Vector2(-0.707, 0.707), Vector2(-0.707, -0.707)]:
					var steered := _front_gap(id, inputs[id], gap, pc, stick)
					if steered < 0.0:
						behind.append([gap, pc, stick, plain, steered])
		check("%s from the front: steering never puts the target behind" % id, in_front > 0 and behind.is_empty(), [in_front, behind.slice(0, 4)])




func test_sdi_stays_out_of_walls() -> void:
	spec_hit()
	both(null, Pad.make(0, -1))
	check("pushing down on the floor stays on it", g.y == 0.0 and g.grounded, g.y)
	both()
	both(null, Pad.make(0, 1))
	check("pushing up leaves it", near(g.y, 1.0) and not g.grounded, g.y)
	both()
	both(null, Pad.make(0, -1))
	check("...and back down lands on it", g.y == 0.0 and g.grounded, g.y)
	spec_hit({"angle": 0.0, "bkb": 0.0})
	both(null, Pad.make(0, 1))
	check("a hit that slides the target cannot be left upward", g.state == "hurt_ground" and g.y == 0.0, [g.state, g.y])
	both()
	both(null, Pad.make(1, 0))
	check("...but it can be moved along", near(g.x, 7.0, 0.01), g.x)
	for q in [[-1.0, 0.0, "the side of the stage"], [-0.707, 0.707, "its corner"]]:
		spec_hit()
		g._leave_ground()
		g.x = 76.0
		g.y = -16.0
		for i in 5:
			both(null, Pad.make(q[0], q[1]) if i % 2 == 0 else null)
		check("pushing into %s stops there" % q[2], g.x > 70.0, [g.x, g.y])
	spec_hit()
	g.x = 40.0
	g.y = 27.6
	g._leave_ground()
	both(null, Pad.make(0, -1))
	check("pushing down onto a platform stops on it", near(g.y, 27.0), g.y)


func test_asdi() -> void:
	spec_hit()
	var at: float = g.x
	both(null, Pad.make(0.6, 0))
	freeze_out(Pad.make(0.65, 0))
	check("no movement below the threshold", g.x == at, g.x)
	spec_hit()
	freeze_out(Pad.make(1, 0))
	check("a held stick adds 1 on the last frame", near(g.x, at + 2.0) and g.hitlag == 0, [g.x - at, g.hitlag])
	spec_hit()
	for i in 6:
		var p = Pad.make(-1, 0)
		p.cx = 80
		both(null, p)
	check("the right stick goes first", near(g.x, at + 1.0), g.x - at)
	check("...and leaves DI to the left one", absf(g.di_turn) > 5.0, g.di_turn)


func test_floor_hold() -> void:
	spec_hit({}, true)
	freeze_out(Pad.make(0, -1))
	check("crouching with down held: stays on the ground", g.grounded and g.state == "hurt_ground", g.state)
	both(null, Pad.make(0, -1), 10)
	check("...sliding, for the rest of the hitstun", g.grounded and g.x > 8.0 and g.state == "hurt_ground" and g.hitstun == 11, [g.x, g.state, g.hitstun])
	spec_hit({}, true)
	freeze_out()
	both()
	check("letting go of down: lifted off", not g.grounded, g.state)
	spec_hit()
	freeze_out(Pad.make(0, -1))
	both()
	check("a tumbling hit lifts off even with down held", not g.grounded and g.state == "launched", g.state)


func test_di() -> void:
	for side in [1, -1]:
		for q in [[45.0, 135.0, 18.0], [45.0, -45.0, -18.0], [45.0, 45.0, 0.0], [45.0, 225.0, 0.0], [45.0, 90.0, 11.0], [90.0, 0.0, -18.0], [90.0, 180.0, 0.0], [80.0, 180.0, 10.0], [80.0, 0.0, -18.0], [135.0, 45.0, -18.0]]:
			spec_hit({"angle": q[0]})
			if side < 0:
				versus()
				f.x = 6.0
				g.x = 0.0
				f.facing = -1
				test_move({}, {"damage": 10.0, "bkb": 20.0, "angle": q[0]})
				g.percent = 40.0
				g.weight_override = 100.0
				swing()
			var stick := Vector2.from_angle(deg_to_rad(q[1]))
			while g.hitlag > 1:
				both()
			both(null, Pad.make(stick.x * side, stick.y))
			var got := rad_to_deg(atan2(g.ky, g.kx * side))
			check("launch at %d going %s, stick at %d: turned %+.0f" % [q[0], "right" if side > 0 else "left", q[1], q[2]], near(got - q[0], q[2], 0.3) and near(Vector2(g.kx, g.ky).length(), 2.4, 0.001), [got, Vector2(g.kx, g.ky).length()])
	spec_hit({"angle": 5.0})
	freeze_out(Pad.make(0, -1))
	check("DI cannot aim a grounded target into the floor", near(g.ky, 0.0) and near(g.kx, 2.4, 0.001), [g.kx, g.ky])
	spec_hit({"angle": 5.0, "bkb": 0.0}, false, 0.0)
	var calm: bool = g.state != "launched"
	freeze_out(Pad.make(0, 1))
	check("DI works on hits that do not tumble", calm and g.ky > 0.3, [g.state, g.ky])


## Doomed must mean doomed, and the best DI must save whoever is not.
func test_ko_with_di() -> void:
	var doomed := 0
	var saved := 0
	var wrong := []
	for angle in [20.0, 45.0, 80.0, 135.0]:
		for pc in range(40, 340, 20):
			var fell := {}
			var said := false
			var likely := false
			for di in ["none", "survive", "in", "out", "up", "down"]:
				versus(5.0, "halvard")
				w.training = {"percent": pc, "weight": 0.0, "reset": false, "reset_frames": 45, "di": di}
				test_move({}, {"angle": angle, "damage": 14.0, "bkb": 25.0})
				g.percent = pc
				swing()
				said = g.is_doomed()
				likely = g.will_be_ko()
				var stun: int = g.hitlag + g.hitstun
				fell[di] = false
				for i in stun:
					both()
					fell[di] = fell[di] or w.events.any(func(e): return e.type == "ko")
					if fell[di] or not g.state in ["launched", "hurt_air"]:
						break
			doomed += int(said)
			saved += int(likely and not said and not fell.survive)
			if (said and not fell.values().all(func(x): return x)) or (likely != fell.none) or (not said and fell.survive):
				wrong.append([angle, pc, said, likely, fell])
	print("        %d hits nothing saves, %d that DI does" % [doomed, saved])
	check("doomed hits KO whatever the DI, and the best DI saves the rest", wrong.is_empty(), wrong.slice(0, 4))
	check("with plenty of both", doomed > 10 and saved > 4, [doomed, saved])


func test_dummy_options() -> void:
	versus(6.0, "halvard")
	w.training = {"percent": 0.0, "weight": 100.0, "reset": false, "reset_frames": 45, "crouch": true}
	both(null, null, 20)
	check("the dummy crouches when told to", g.state == "crouch", g.state)
	for q in [["in", 0.0, 1.0], ["out", 1.0, -1.0]]:
		versus()
		w.training = {"percent": 0.0, "weight": 100.0, "reset": false, "reset_frames": 45, "sdi": q[0]}
		test_move({}, SPEC_HIT)
		swing()
		freeze_out()
		check("dummy SDI %s: %s, and bends the launch that way" % [q[0], "moves out" if q[1] > 0.0 else "never moves in"], near(g.x - 6.0, q[1], 0.01) and g.di_turn * q[2] > 1.0, [g.x, g.di_turn, g.sdi_count])
	for id in ["jab", "ftilt", "utilt", "fsmash", "usmash", "dsmash", "shine", "nair"]:
		for side in [-1, 1]:
			versus(5.0)
			g.x = 5.0 * side
			g.facing = side
			f.facing = -side
			w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "reset_frames": 45, "attack": id}
			var hit := false
			for i in 120:
				both()
				if not w.events.is_empty():
					hit = f.percent > 0.0 and w.report.attacker == 1 and g.move_id == id
					break
			check("dummy turns and hits you with %s from the %s" % [id, "right" if side > 0 else "left"], hit, [g.label(), f.percent])
	versus()
	w.training = {"percent": 0.0, "weight": 0.0, "reset": true, "reset_frames": 45, "player_percent": 80.0}
	both(null, null, 60)
	check("your own percent is set too", f.percent == 80.0, f.percent)


# --- Training tools ---

func test_training() -> void:
	versus()
	w.training = {"percent": 60.0, "weight": 100.0, "reset": true, "reset_frames": 45}
	test_move({}, {"bkb": 0.0, "kbg": 50.0, "angle": 361.0})
	both(null, null, 1000)
	check("dummy takes the set percent", g.percent == 60.0, g.percent)
	swing()
	check("and the set weight", near(w.report.knockback, Combat.knockback(70, 10, 100, 50, 0)), w.report.knockback)
	var kept := true
	while g.hitlag > 0 or g.hitstun > 0:
		kept = kept and g.percent == 70.0
		both()
	check("percent stays up through hitlag and hitstun", kept, g.percent)
	both(null, null, 200)
	check("and resets after it", g.percent == 60.0, g.percent)


func test_report() -> void:
	versus()
	test_move({"iasa": 20}, {"bkb": 0.0, "angle": 0.0})
	g.percent = 40.0
	g.weight_override = 100.0
	swing()
	var stun: int = g.hitstun
	check("advantage is unknown until both can act", w.advantage() == null)
	both(null, null, 60)
	# Attacker: 18 more frames after the hit on frame 2. Victim: hitstun, then free.
	check("measured advantage", w.advantage() == stun + 1 - 18, [w.advantage(), stun])
	check("a first hit is not a combo", w.report.hits == 1 and not w.report.combo)
	g.x = f.x + 6.0
	swing()
	check("a later hit is not a combo", not w.report.combo and w.report.late > 0, w.report)
	versus()
	test_move({"frames": 8, "iasa": 5}, {"bkb": 0.0, "angle": 0.0, "kbg": 60.0})
	g.percent = 80.0
	swing()
	both(null, null, f.hitlag + 2)
	g.x = f.x + 6.0
	swing()
	check("a hit inside hitstun is a true combo", w.report.combo and w.report.hits == 2, w.report)
	check("combo damage adds up", near(w.report.total, 19.1), w.report.total)
	# So a second hit during hitlag counts as part of the combo.
	versus()
	test_move()
	both(null, null, 60)
	swing()
	check("a hit ends the free time at once", g.frames_free == 0, g.frames_free)


func test_ko() -> void:
	versus()
	g.percent = 90.0
	g.x = 189.5
	g._leave_ground()
	g._set_state("fall", 0)
	g.vx = 5.0
	f.stale = ["jab"]
	both()
	check("leaving the blast zone respawns at 0%", g.percent == 0.0 and g.x < 100.0, [g.percent, g.x])
