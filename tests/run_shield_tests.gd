extends "res://tests/combat_base.gd"
## Shield and grab tests. Run:
##   Godot --headless --path . --script res://tests/run_shield_tests.gd

const G := Pad.GRAB


## The target holds a full shield; f stands ready at its usual distance.
func guard(gap := 8.0, id := "flak", hp := 60.0) -> void:
	versus(gap, id)
	both(null, Pad.make(0, 0, S), 20)
	g.shield_hp = hp


## f attacks until the shield, or the body, is hit. The target keeps holding its shield.
func strike() -> void:
	both(Pad.make(0, 0, A), Pad.make(0, 0, S))
	while w.report.is_empty() and f.state == "attack":
		both(null, Pad.make(0, 0, S))


## f grabs the target and is holding it.
func hold(gap := 8.0, id := "flak", percent := 0.0) -> void:
	versus(gap, id)
	g.percent = percent
	both(Pad.make(0, 0, G))
	for i in 30:
		if f.state == "hold":
			return
		both()


## Runs until the throw lets go. Returns the frames it took, or -1.
func release(q = null) -> int:
	for i in 60:
		if w.report.get("kind", "") == "hit":
			return i
		both(null, q)
	return -1


# --- Shield ---

func test_given_shield_example() -> void:
	guard()
	test_move()
	both(Pad.make(0, 0, A), Pad.make(0, 0, S))
	var before: float = g.shield_hp
	both(null, Pad.make(0, 0, S))
	check("10 damage on shield: shieldstun 6", w.report.kind == "shield" and w.report.stun == 6, w.report)
	check("hitlag 6 for both", f.hitlag == 6 and g.hitlag == 6, [f.hitlag, g.hitlag])
	check("no percent, no launch", g.percent == 0.0 and g.pending_launch.is_empty() and g.grounded)
	check("the shield loses 0.7 of the damage", near(before - g.shield_hp, 7.0 + c.shield_drain), before - g.shield_hp)
	both(null, null, 6)
	check("the stun waits for the freeze", g.state == "shield_stun" and g.state_frame == 0, [g.state, g.state_frame])
	var n := 0
	while g.state == "shield_stun" and n < 60:
		# A jump pressed anew every other frame comes out as soon as it can.
		both(null, Pad.make(0, 0, S | (J if n % 2 == 0 else 0)))
		n += 1
	check("stunned for 6 frames, free on the 7th", n == 7, n)


func test_shieldstun_formula() -> void:
	var got := []
	for d in [3.0, 5.0, 10.0, 15.0, 18.0, 25.0]:
		got.append(Combat.shieldstun(d, c))
	check("shieldstun = floor((d + 4.45) / 2.235)", got == [3, 4, 6, 8, 10, 13], got)


func test_pushback() -> void:
	for side in [1, -1]:
		guard(8.0 * side)
		f.facing = side
		test_move()
		strike()
		var at: Array = [f.x, g.x]
		both(null, Pad.make(0, 0, S), 6)
		check("nobody slides during the freeze", f.x == at[0] and g.x == at[1])
		both(null, Pad.make(0, 0, S), 20)
		check("both are pushed apart, the blocker further", (g.x - at[1]) * side > 2.0 and (at[0] - f.x) * side > 0.5 and absf(g.x - at[1]) > absf(f.x - at[0]), [f.x - at[0], g.x - at[1]])
	guard()
	test_move({}, {"damage": 20.0})
	strike()
	both(null, Pad.make(0, 0, S), 40)
	var far: float = g.x
	guard()
	test_move({}, {"damage": 4.0})
	strike()
	both(null, Pad.make(0, 0, S), 40)
	check("stronger hits push further", far > g.x + 2.0, [far, g.x])


func test_shield_health() -> void:
	fresh()
	check("starts full", f.shield_hp == 60.0, f.shield_hp)
	var full: float = f.shield_radius()
	go(0, 0, S, 60)
	check("holding it drains it", near(f.shield_hp, 60.0 - 60 * c.shield_drain, 0.01), f.shield_hp)
	check("...and shrinks it", f.shield_radius() < full - 1.0, [full, f.shield_radius()])
	var low: float = f.shield_hp
	go(0, 0, 0, 100)
	check("it grows back while down", near(f.shield_hp, low + 100 * c.shield_regen, 0.01), f.shield_hp)
	go(0, 0, 0, 400)
	check("never past full", f.shield_hp == 60.0, f.shield_hp)


func test_shield_tilt() -> void:
	fresh()
	go(0, 0, S, 20)
	var middle: Vector2 = f.shield_at()
	go(0.5, 0.0, S, 20)
	check("half a push tilts half way", near(f.shield_at().x - middle.x, c.shield_tilt * 0.5, 0.15), f.shield_at() - middle)
	# Pushed up slowly, because a flick would jump.
	go(0.0, 0.0, S, 20)
	go(0.0, 0.4, S, 10)
	go(0.0, 1.0, S)
	check("the tilt takes a moment", f.shield_tilt.y < c.shield_tilt * 0.75, f.shield_tilt)
	go(0.0, 1.0, S, 20)
	check("then reaches its full distance", near(f.shield_at().y - middle.y, c.shield_tilt, 0.05), f.shield_at() - middle)
	go(0.0, 0.0, S, 20)
	check("letting go centres it", f.shield_tilt == Vector2.ZERO, f.shield_tilt)
	check("the fighter stays put meanwhile", f.x == 0.0 and f.state == "shield", [f.x, f.state])


## A full shield covers everyone against every grounded attack. A raised or worn one leaves the feet open.
func test_pokes() -> void:
	for id in ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]:
		var through := []
		for m in ["jab", "ftilt", "utilt", "dtilt", "fsmash", "usmash", "dsmash", "dash_attack", "shine"]:
			for gap in [6.0, 9.0, 12.0]:
				if _blocked(id, gap, 60.0, m) == "hit":
					through.append([m, gap])
		check("a full shield protects " + id, through.is_empty(), through)
		check("a down tilt gets under a raised shield", _blocked(id, 9.0, 45.0, "dtilt", Vector2(0, 1)) == "hit")
		check("...but not under a lowered one", _blocked(id, 9.0, 45.0, "dtilt", Vector2(0, -1)) == "shield")
		check("a down tilt pokes a worn shield", _blocked(id, 12.0, 14.0, "dtilt") == "hit")
	_blocked("flak", 9.0, 45.0, "dtilt", Vector2(0, 1))
	check("a poke is a hit like any other", g.percent > 0.0 and g.hitstun > 0 and g.state != "shield_stun", [g.percent, g.state])


func _blocked(id: String, gap: float, hp: float, move: String, stick := Vector2.ZERO) -> String:
	guard(gap, id, hp)
	var q = Pad.make(stick.x, stick.y, S)
	g.shield_lasts = true
	both(null, Pad.make(stick.x * 0.4, stick.y * 0.4, S), 8)
	both(null, q, 8)
	f._chosen_move = move
	f._chosen_facing = 1
	f.change_state("attack", 0)
	for i in 50:
		both(null, q)
		if not w.report.is_empty():
			return w.report.kind
	return "nothing"


func test_shield_break() -> void:
	guard(8.0, "flak", 3.0)
	test_move()
	strike()
	check("a hit it cannot take breaks it", g.state == "shield_break" and w.report.broke, [g.state, w.report])
	check("...without damage", g.percent == 0.0)
	both(null, null, 8)
	check("it throws the owner up, untouchable", g.y > 1.0 and g.hurtboxes.all(func(h): return h.state == "intangible"), g.y)
	var n := 0
	while g.state == "shield_break" and n < 200:
		both()
		n += 1
	check("then they come down dizzy", g.state == "dizzy" and g.grounded, [g.state, n])
	n = 0
	while g.state == "dizzy" and n < 600:
		both(null, Pad.make(0, 0, S))
		n += 1
	# 280, less the 6 that the one press takes off.
	check("for about 280 frames at 0%", absi(n - 274) <= 2, n)
	check("with half a shield back", g.shield_hp >= 30.0 and g.shield_hp < 55.0, g.shield_hp)

	fresh()
	f.shield_hp = 5.0
	check("holding it too long breaks it as well", until("shield_break", 60, 0, 0, S) > 0, f.state)
	until("dizzy")
	n = 0
	while f.state == "dizzy" and n < 600:
		go(0, 0, A if n % 4 < 2 else 0)
		n += 1
	check("mashing shakes it off sooner", n < 130, n)
	fresh()
	f.percent = 150.0
	f.shield_hp = 1.0
	until("shield_break", 60, 0, 0, S)
	until("dizzy")
	n = 0
	while f.state == "dizzy" and n < 600:
		go()
		n += 1
	check("shorter at high percent", absi(n - 130) <= 2, n)


func test_shield_drop() -> void:
	fresh()
	go(0, 0, S, 20)
	go()
	check("letting go lowers it", f.state == "shield_off", f.state)
	var n := until("wait")
	check("that takes 15 frames", n == 15, n)
	fresh()
	go(0, 0, S, 20)
	go()
	go(0, 0, J)
	check("a jump skips the drop", f.state == "jumpsquat", f.state)
	fresh()
	go(0, 0, S, 20)
	go()
	go(0, 0, G)
	check("a grab skips the drop", f.move_id == "grab" and f.state == "attack", f.state)
	fresh()
	go(0, 0, S, 20)
	go(0, 0, S | A)
	check("attack while shielding grabs", f.move_id == "grab" and f.state == "attack", [f.state, f.move_id])


func test_shield_carry() -> void:
	guard()
	test_move()
	strike()
	both(null, Pad.make(0, 0, S), 6)
	var n := 0
	while g.state == "shield_stun" and n < 60:
		both(null, Pad.make(0, 0, S | (G if n % 2 == 0 else 0)))
		n += 1
	check("a grab comes out right after the stun", g.move_id == "grab" and g.state == "attack", [g.state, g.move_id])


## Blocking near an edge: the push carries the shielding fighter over it, free to act.
func test_shield_slips_off_edges() -> void:
	for i in w.surfaces.size():
		for side in [1, -1]:
			var s: Dictionary = _block_at_edge(i, side, 0.5)
			var edge: float = s.right if side > 0 else s.left
			var n := 0
			while g.grounded and n < 60:
				both(null, Pad.make(0, 0, S))
				n += 1
			check("surface %d, side %d: slips off the edge" % [i, side], g.state == "fall" and (g.x - edge) * side > 0.0, [g.state, g.x, edge])
			check("...at the height of the edge, still drifting out", g.y <= s.y and g.y > s.y - 1.0 and g.kx * side > 0.0, [g.y, g.kx])
			check("...and unhurt", g.percent == 0.0 and g.hitstun == 0)
			both(null, Pad.make(0, 0, J))
			check("...free to jump at once", g.state == "air_jump", g.state)
	_block_at_edge(0, 1, 30.0)
	both(null, Pad.make(0, 0, S), 60)
	check("far from the edge nobody slips", g.grounded and g.state == "shield", g.state)
	# The attacker's own recoil and a run into the shield still stop at the edge.
	_block_at_edge(0, 1, 30.0)
	f.x = w.surfaces[0].left + 0.2
	both(null, Pad.make(0, 0, S), 40)
	check("the attacker's recoil stops at the edge", f.grounded, f.state)
	fresh(w.surfaces[0].right - 6.0)
	f._set_state("run", 0)
	f.vx = f.a.run_speed
	f.x = 0.0
	go(1, 0, 0, 14)
	f.x = w.surfaces[0].right - 6.0
	go(1, 0, S, 40)
	check("running into a shield still stops at the edge", f.state == "shield" and f.x == w.surfaces[0].right, [f.state, f.x])


## f hits a shield that stands this far from an edge. Returns the surface.
func _block_at_edge(i: int, side: int, room: float) -> Dictionary:
	guard()
	var s: Dictionary = w.surfaces[i]
	g._stand_on(i)
	f._stand_on(i)
	g.x = s.right - room if side > 0 else s.left + room
	f.x = g.x - 8.0 * side
	f.facing = side
	test_move()
	strike()
	return s


# --- Grabs ---

func test_grab_inputs() -> void:
	var from := {
		"standing": func(): pass,
		"walking": func(): go(0.4, 0, 0, 10),
		"crouching": func(): go(0, -1, 0, 20),
		"a dash": func(): go(1, 0, 0, 6),
		"a run": func(): go(1, 0, 0, 30),
		"a skid": func(): go(1, 0, 0, 30); go(0, 0, 0, 4),
		"a jump squat": func(): go(0, 0, J),
	}
	for name in from:
		fresh()
		from[name].call()
		go(f.pad.x, f.pad.y, G)
		check("grabs from " + name, f.state == "attack" and f.move_id == "grab", [f.state, f.move_id])
	air(0, 40)
	go(0, 0, G)
	check("no grab in the air", f.state == "fall", f.state)


func test_grab_frames() -> void:
	versus(8.0)
	both(Pad.make(0, 0, G))
	var n := 1
	while f.state == "attack" and n < 40:
		both()
		n += 1
	check("catches on frame 7", n == 7 and f.state == "catch" and g.state == "held", [n, f.state, g.state])
	check("they face each other", f.facing == 1 and g.facing == -1)
	check("no damage", g.percent == 0.0)
	both(null, null, 9)
	check("then holds", f.state == "hold" and f.holding == g.index and g.held_by == f.index, f.state)
	check("the victim hangs by the collar from the fist", g.collar().distance_to(f.grip()) < 0.01, [g.collar(), f.grip()])
	versus(40.0)
	both(Pad.make(0, 0, G))
	n = 1
	while f.state == "attack" and n < 60:
		both()
		n += 1
	check("a miss takes 30 frames", n == 31, n)


func test_grab_beats_shield() -> void:
	for id in ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]:
		guard(10.0, id)
		both(Pad.make(0, 0, G), Pad.make(0, 0, S))
		both(null, Pad.make(0, 0, S), 12)
		check("a grab goes through the shield of " + id, g.state == "held", g.state)


func test_who_can_be_caught() -> void:
	for s in ["knockdown", "down", "ledge_hang", "shield_break"]:
		check(s + " cannot be grabbed", w.data.states[s].get("no_grab", false))
	versus(8.0)
	both(Pad.make(0, 0, G), Pad.make(0, 0, G))
	both(null, null, 6)
	check("two grabs at once push both back", f.state == "grab_release" and g.state == "grab_release" and f.vx < 0.0 and g.vx > 0.0, [f.state, g.state])
	# A jab that lands on the same frame wins against the grab.
	versus(8.0)
	both(Pad.make(0, 0, G))
	both(null, null, 4)
	both(null, Pad.make(0, 0, A))
	both()
	check("an attack beats a grab on the same frame", f.percent > 0.0 and g.held_by < 0, [f.state, g.state])


func test_hold_runs_out() -> void:
	hold()
	var n := 0
	while f.state == "hold" and n < 400:
		both()
		n += 1
	check("lets go after about 75 frames at 0%", absi(n + 8 - 75) <= 1, n + 8)
	check("both stumble back", f.state == "grab_release" and g.state == "grab_release" and f.vx < 0.0 and g.vx > 0.0, [f.state, g.state])
	check("the victim is on their feet", g.grounded and g.y == 0.0, [g.grounded, g.y])
	n = 0
	while f.state == "grab_release" and n < 60:
		both()
		n += 1
	check("and act again after 30 frames, together", n == 31 and g.state == "wait", [n, g.state])

	hold(8.0, "flak", 100.0)
	n = 0
	while f.state == "hold" and n < 600:
		both()
		n += 1
	check("much longer at 100%", n > 170, n)

	hold(8.0, "flak", 100.0)
	n = 0
	while f.state == "hold" and n < 600:
		both(null, Pad.make(0, 0, A if n % 4 < 2 else 0))
		n += 1
	check("mashing gets out far sooner", n < 80, n)
	hold(8.0, "flak", 100.0)
	n = 0
	while f.state == "hold" and n < 600:
		both(null, Pad.make(1 if n % 8 < 4 else -1, 0))
		n += 1
	check("so does working the stick", n < 110, n)
	hold(8.0, "flak", 100.0)
	n = 0
	while f.state == "hold" and n < 600:
		both(null, Pad.make(1, 0, A | S))
		n += 1
	check("holding buttons down does not", n > 150, n)


func test_pummel() -> void:
	hold()
	both(Pad.make(0, 0, A))
	check("attack pummels", f.state == "pummel", f.state)
	both(null, null, 5)
	check("3 damage on frame 6", near(g.percent, 3.0) and g.state == "held_hit" and f.hitlag == 4, [g.percent, g.state, f.hitlag])
	both(null, null, 20)
	check("still holding", f.state == "hold" and g.held_by == f.index, f.state)
	both(Pad.make(0, 0, G))
	both(null, null, 10)
	check("the grab button pummels too, staled", g.percent > 5.0 and g.percent < 6.0, g.percent)
	# Alternating both buttons, as fast as they can.
	hold()
	var n := 0
	while g.held_by >= 0 and n < 400:
		both(Pad.make(0, 0, A if n % 2 == 0 else 0), Pad.make(0, 0, A if n % 8 < 4 else 0))
		n += 1
	check("a mashing victim escapes a pummeling attacker", n < 70 and g.percent < 12.0, [n, g.percent])


func test_throw_directions() -> void:
	for side in [1, -1]:
		for t in [["fthrow", 1, 0], ["bthrow", -1, 0], ["uthrow", 0, 1], ["dthrow", 0, -1]]:
			versus(8.0 * side)
			f.facing = side
			g.facing = -side
			both(Pad.make(0, 0, G))
			both(null, null, 16)
			both(Pad.make(t[1] * side, t[2]))
			check("%s facing %d" % [t[0], side], f.state == "throw" and f.move_id == t[0] and g.state == "thrown", [f.state, f.move_id, g.state])
			var rule: Dictionary = f.move.throw
			var n := release()
			check("...lets go on its frame with its damage", n + 1 == int(rule.frame) and near(g.percent, rule.damage), [n, g.percent])
			var way: int = -side if t[0] == "bthrow" else side
			check("...launches the right way", signf(g.launch_velocity().x) == way and g.launch_velocity().y > 0.0, g.launch_velocity())
			check("...from above the floor", g.y >= 0.0, g.y)
			both(null, null, 60)
			if t[0] in ["fthrow", "bthrow"]:
				check("...and that is where the victim goes", (g.x - f.x) * way > 15.0, g.x - f.x)
			check("...the thrower is free again", f.state == "wait", f.state)


## The stick may still be held from the run-up. Only a new push throws.
func test_held_stick_does_not_throw() -> void:
	versus(32.0)
	both(Pad.make(1, 0), null, 8)
	both(Pad.make(1, 0, G))
	for i in 40:
		both(Pad.make(1, 0))
		if f.state == "hold":
			break
	both(Pad.make(1, 0), null, 6)
	check("a stick held since before the grab does not throw", f.state == "hold", f.state)
	both()
	both(Pad.make(1, 0))
	check("a new push does", f.state == "throw" and f.move_id == "fthrow", [f.state, f.move_id])
	versus(8.0)
	both(Pad.make(0, 0, G))
	both(Pad.make(0, 1), null, 17)
	check("a push made during the grab throws right away", f.state == "throw" and f.move_id == "uthrow", [f.state, f.move_id])
	hold()
	var p = Pad.new()
	p.cy = -80
	both(p)
	check("the right stick throws too", f.state == "throw" and f.move_id == "dthrow", [f.state, f.move_id])


func test_throw_di() -> void:
	for t in [["fthrow", 1, 0], ["bthrow", -1, 0], ["uthrow", 0, 1], ["dthrow", 0, -1]]:
		var angles := []
		var starts := []
		var ends := []
		for stick in [Vector2.ZERO, null, null]:
			hold(8.0, "flak", 60.0)
			both(Pad.make(t[1], t[2]))
			release()
			var v: Vector2 = g.launch_velocity()
			var push := Vector2.ZERO
			if stick == null:
				push = v.normalized().orthogonal() * (1.0 if angles.size() == 1 else -1.0)
			var at := Vector2(g.x, g.y)
			while g.hitlag > 1:
				# Pushed anew every other frame, as for SDI.
				both(null, Pad.make(push.x, push.y) if g.hitlag % 2 == 0 else null)
			check(t[0] + ": SDI does not move a thrown fighter", Vector2(g.x, g.y) == at, Vector2(g.x, g.y) - at)
			both(null, Pad.make(push.x, push.y))
			both(null, Pad.make(push.x, push.y))
			angles.append(rad_to_deg(v.angle_to(Vector2(g.kx, g.ky))))
			starts.append(at)
			both(null, null, 25)
			ends.append((g.x - f.x) * signf(v.x))
		# Forward the whole 18 degrees. Back over the thrower only as far as straight up.
		var room: float = minf(18.0, 90.0 - f.character.moves[t[0]].throw.angle)
		var turns := [absf(angles[1]), absf(angles[2])]
		check(t[0] + ": DI turns it up to 18 degrees, but never past straight up", near(angles[0], 0.0, 0.01) and near(turns.min(), room, 1.1) and turns.max() > 16.9 and angles[1] * angles[2] < 0.0, angles)
		if t[0] in ["fthrow", "bthrow"]:
			check(t[0] + ": DI never brings the victim past the thrower", ends.min() > 0.0, ends)


func test_throws_use_the_formula() -> void:
	hold(8.0, "halvard", 50.0)
	both(Pad.make(1, 0))
	release()
	var t: Dictionary = f.character.moves.fthrow.throw
	var want := Combat.knockback(50.0 + t.damage, t.damage, g.weight(), t.kbg, t.bkb)
	check("a throw's knockback follows the formula", near(w.report.knockback, want), [w.report.knockback, want])
	check("...and goes stale", f.stale.size() == 1, f.stale)
	hold(8.0, "halvard", 50.0)
	both(Pad.make(1, 0))
	both(null, Pad.make(0, 0, A), 3)
	g.hold_left = 0
	both()
	check("a throw that has begun cannot be escaped", g.state == "thrown", g.state)


## Up and down throw start combos: Flak acts again before the victim can.
func test_throws_lead_to_combos() -> void:
	for t in [["uthrow", 1, 60.0, Pad.make(0, 1, A)], ["dthrow", -1, 40.0, Pad.make(0, 0, A)]]:
		var links := 0
		for wait in [0, 3, 6, 9, 12]:
			for drift in [0.0, 1.0]:
				hold(8.0, "halvard", t[2])
				both(Pad.make(0, t[1]))
				var n := 0
				while f.state == "throw" and f.state_frame < int(f.move.iasa) and n < 60:
					both()
					n += 1
				both(Pad.make(drift, 0, J), null, 5 + wait)
				both(t[3])
				both(null, null, 12)
				if w.report.hits >= 2 and w.report.combo:
					links += 1
		check(t[0] + " leads into an aerial without DI", links >= 2, links)


func test_hold_ends_cleanly() -> void:
	hold()
	var third = w.add_fighter(GameData.load_character("halvard"))
	third.x = -40.0
	third._stand_on(0)
	f.take_hit(60.0, 45.0, -1, 4)
	check("a hit makes the holder let go", f.holding < 0 and g.held_by < 0 and g.state == "grab_release", [f.state, g.state])
	hold()
	g.respawn()
	both()
	check("a respawned victim is free", f.holding < 0 and g.held_by < 0 and g.state != "held", [f.holding, g.state])
	hold()
	f.respawn()
	both()
	check("a respawned holder has let go", g.held_by < 0 and not g.state in ["held", "thrown"], g.state)
	hold()
	w.remove_last_fighter()
	both()
	check("taking the dummy away frees the holder", f.holding < 0 and f.state == "grab_release", f.state)
	# Over the edge of the stage the victim falls instead.
	fresh()
	g = w.add_fighter(GameData.load_character("flak"))
	f.x = w.surfaces[0].right - 1.0
	g.x = f.x + 1.0
	for q in [f, g]:
		q._stand_on(0)
		q._set_state("wait", 0)
	both(Pad.make(0, 0, G))
	var n := 0
	while f.state != "grab_release" and n < 200:
		both()
		n += 1
	check("released past the edge, the victim falls", g.state == "fall" and g.x > w.surfaces[0].right and g.y >= 0.0, [g.state, g.x, g.y])


## Bodies must not sink into the floor while held or thrown, whoever it is.
func test_held_bodies_stay_above_the_floor() -> void:
	for id in ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]:
		for t in [["fthrow", 1, 0], ["bthrow", -1, 0], ["uthrow", 0, 1], ["dthrow", 0, -1]]:
			hold(8.0, id)
			var low := INF
			both(Pad.make(t[1], t[2]))
			while g.held_by >= 0:
				low = minf(low, g.y + g.pose.lowest())
				both()
			check("%s of %s stays above the floor" % [t[0], id], low > 0.5, low)


# --- Readouts and the training dummy ---

func test_shield_report() -> void:
	guard()
	f._chosen_move = "jab"
	f._chosen_facing = 1
	f.change_state("attack", 0)
	for i in 60:
		both(null, Pad.make(0, 0, S))
	check("a blocked jab reads as blocked", w.report.kind == "shield" and w.report.move == "Jab", w.report.get("kind"))
	check("...with the advantage on shield", w.advantage() != null and w.advantage() < 0, w.advantage())
	hold()
	both(Pad.make(0, 0, A))
	both(null, null, 20)
	check("a hold counts its pummels", w.report.kind == "grab" and w.report.pummels == 1 and w.report.total > 0.0, w.report)
	both(Pad.make(1, 0))
	release()
	check("a throw reports like a hit", w.report.kind == "hit" and w.report.move == "Forward throw" and w.report.knockback > 0.0, w.report.get("move"))
	check("a grab out of nowhere is no combo", not w.report.combo, w.report.combo)


func _dummy(options: Dictionary) -> void:
	w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "reset_frames": 45, "player_percent": 0.0}
	w.training.merge(options, true)


func test_dummy_shields() -> void:
	versus(8.0)
	_dummy({"shield": "hold"})
	both(null, null, 200)
	check("the dummy holds its shield", g.state == "shield", g.state)
	check("...which does not wear out by itself", g.shield_hp == 60.0, g.shield_hp)
	both(Pad.make(0, 0, A))
	both(null, null, 40)
	check("...but does from hits", g.shield_hp < 60.0 and g.percent == 0.0, [g.shield_hp, g.percent])
	versus(8.0)
	_dummy({"shield": "after"})
	both(null, null, 30)
	check("told to shield after hits, it waits for one", g.state == "wait", g.state)
	both(Pad.make(0, 0, A))
	for i in 60:
		if g.state in ["shield_on", "shield"]:
			break
		both()
	check("...then shields as soon as it can", g.state in ["shield_on", "shield"], g.state)
	both(null, null, 160)
	check("...and lowers it again later", g.state == "wait", g.state)


func test_dummy_grabs_and_mashes() -> void:
	for t in ["fthrow", "bthrow", "uthrow", "dthrow"]:
		versus(8.0)
		_dummy({"attack": t})
		var n := 0
		while f.percent == 0.0 and n < 200:
			both()
			n += 1
		check("the dummy can " + t, w.report.get("move", "") == g.character.moves[t].name, [n, w.report.get("move")])
	versus(8.0)
	_dummy({"attack": "grab"})
	both(null, null, 130)
	check("or grab and pummel", f.percent > 2.0 and f.held_by >= 0, [f.percent, f.state])
	var times := []
	for mash in [false, true]:
		versus(8.0)
		_dummy({"mash": mash})
		both(Pad.make(0, 0, G))
		both(null, null, 7)
		var n := 0
		while g.held_by >= 0 and n < 400:
			both()
			n += 1
		times.append(n)
	check("a mashing dummy gets out sooner", times[1] < times[0] - 25, times)
