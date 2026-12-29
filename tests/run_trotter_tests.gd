extends "res://tests/moveset_base.gd"
## Dr. Trotter's moves: the numbers he was ordered with, the string of three, the kicks and smashes that can be aimed,
## what is stronger late than early, his spike, his throws and his way back over the ledge. Run:
##   Godot --headless --path . --script res://tests/run_trotter_tests.gd [-- body | moves]


func _init() -> void:
	who = "trotter"
	# The stomp and what he asked for it.
	most_lag = 13
	# Short limbs, however far they stretch.
	clear_by = 5.5
	specials = ["nspecial", "sspecial", "uspecial", "dspecial", "jab_2", "jab_3", "ftilt_up", "ftilt_down", "fsmash_up", "fsmash_down", "ledge_attack_slow"]


# --- As ordered ---

func test_his_numbers() -> void:
	var a: Dictionary = f.character.flat
	var wanted := {"weight": 100.0, "walk_speed": 1.1, "dash_speed": 1.5, "run_speed": 1.5, "air_speed": 0.9, "fall_speed": 1.7, "fast_fall_speed": 2.3, "gravity": 0.095, "traction": 0.06, "jumpsquat_frames": 4.0}
	for key in wanted:
		check("%s is %s" % [key, wanted[key]], near(float(a.get(key, -1.0)), wanted[key]), a.get(key))
	check("he has no wall jump", not a.get("wall_jump", false))


func _highest(second: bool, held: int) -> float:
	fresh(-20.0)
	go(0, 0, J, held)
	var from := 0.0
	var top := 0.0
	if second:
		air(0, 60)
		from = f.y
		go(0, 0, J)
		from = f.y - f.vy
	for i in 60:
		top = maxf(top, f.y - from)
		go()
	return top


func test_jump_heights() -> void:
	for q in [["full hop", false, 20, 29.0], ["short hop", false, 1, 11.025], ["double jump", true, 1, 26.7]]:
		var got := _highest(q[1], q[2])
		check("%s takes him %.3f up" % [q[0], q[3]], absf(got - q[3]) < 0.1, got)


## Every damage that was asked for, in the order of the list.
func test_damage() -> void:
	var wanted := {"jab": [4], "jab_2": [3], "jab_3": [6], "ftilt": [8], "ftilt_up": [9], "ftilt_down": [7], "utilt": [10, 8], "dtilt": [9], "dash_attack": [9, 8], "fsmash": [19], "fsmash_up": [20], "fsmash_down": [18],
		"usmash": [16, 13], "dsmash": [18, 16, 15, 13], "nair": [10, 14], "fair": [17, 16], "bair": [8, 7], "uair": [10], "dair": [14.1], "getup_attack": [6], "ledge_attack": [8, 6], "ledge_attack_slow": [10]}
	for id in wanted:
		var got := []
		for h in f.character.moves[id].hitboxes:
			if not float(h.damage) in got:
				got.append(float(h.damage))
		check("%s does %s" % [id, wanted[id]], got == wanted[id].map(func(d): return float(d)), got)
	for t in {"fthrow": 9, "bthrow": 12, "uthrow": 8, "dthrow": 6}.keys():
		check("%s does what it should" % t, near(f.character.moves[t].throw.damage, {"fthrow": 9, "bthrow": 12, "uthrow": 8, "dthrow": 6}[t]), f.character.moves[t].throw)
	check("his headbutt in a hold does 3", near(f.character.moves.pummel.pummel.damage, 3.0))
	var d: Dictionary = f.character.moves.dair
	check("the stomp hits on frames 14 to 17 of 42 and costs 13 to land", d.hitboxes.all(func(h): return h.active == [14, 17] or h.active == [14.0, 17.0]) and d.frames == 42 and d.landing_lag == 13, d)


# --- On the ground ---

func test_jab_string() -> void:
	for target in CAST:
		versus(8.0, target)
		var got := []
		for press in 3:
			both(Pad.make(0, 0, A))
			for i in 14:
				if w.report.get("hits", 0) > got.size() or not w.report.is_empty() and got.is_empty():
					got.append([f.move_id, w.report.combo or got.is_empty()])
					break
				both()
			# Pressed again as the last one ends.
			for i in 22:
				if f.move.get("iasa", 0) == 0 or f.state_frame >= 6 and f.hitlag == 0:
					break
				both()
		check("left, right and a kick, all of them on %s" % target, got.map(func(q): return q[0]) == ["jab", "jab_2", "jab_3"], got)
		check("...and nobody gets out in between", got.all(func(q): return q[1]), got)
		check("...13 in all", near(g.percent, 13.0, 1.0), g.percent)
	versus(8.0)
	both(Pad.make(0, 0, A))
	both(null, null, 60)
	check("one press is one punch", near(g.percent, 4.0) and f.state == "wait", [g.percent, f.state])


## Up, straight and down, with the stick.
func test_aimed() -> void:
	for id in ["ftilt", "fsmash"]:
		var got := []
		for y in [0.45, 0.0, -0.45]:
			versus(11.0)
			if id == "ftilt":
				both(Pad.make(0.6, y, A))
			else:
				both(Pad.make(1.0, y, A))
			var move: String = f.move_id
			until_hit(40)
			got.append([move, w.report.get("damage", 0.0)])
		check("%s goes up, straight and down" % id, got.map(func(q): return q[0]) == [id + "_up", id, id + "_down"], got)
		check("...and hurts most aimed up, least aimed down", got[0][1] > got[1][1] and got[1][1] > got[2][1], got)
	var foot := ["ftilt_up", "ftilt", "ftilt_down"].map(func(id): return pose_at(id, 6, "toe.R").y)
	check("the foot really is higher and lower", foot[0] > foot[1] + 2.0 and foot[1] > foot[2] + 2.0, foot)
	var hand := ["fsmash_up", "fsmash", "fsmash_down"].map(func(id): return pose_at(id, 16, "hand.R").y)
	check("...and so is the palm", hand[0] > hand[1] + 2.0 and hand[1] > hand[2] + 1.5, hand)
	versus(11.0)
	for y in [0.0, 0.45]:
		versus_again()
		both(Pad.make(0.6, y, A))
		both(null, null, 60)
	check("aimed another way it is still the same move, and gets stale", f.move_id == "" and f.stale == ["ftilt", "ftilt"] and w.report.damage < 9.0, [f.stale, w.report])


## Both back in place, with everything they have learned.
func versus_again() -> void:
	for q in [f, g]:
		q.y = 0.0
		q.vx = 0.0
		q.vy = 0.0
		q._stand_on(0)
		q._set_state("wait", 0)
	f.x = -5.0
	g.x = 6.0
	f.facing = 1
	w.report = {}


func test_up_tilt_carries_on() -> void:
	var m: Dictionary = f.character.moves.utilt
	for h in m.hitboxes:
		check("the uppercut hurts most at the start", near(h.damage, 10.0) == (int(h.active[0]) == 4), h)
	var front := pose_at("utilt", 5, "hand.R")
	var back := pose_at("utilt", 9, "hand.R")
	check("his fist comes up in front of him and goes over to the other side", front.x > 5.0 and back.x < 0.0 and back.y > 15.0, [front, back])


## Whoever he sweeps ends up on his other side.
func test_down_tilt_sends_behind() -> void:
	for target in CAST:
		for gap in [6.0, 10.0]:
			versus(gap, target)
			both(GROUND.dtilt)
			if until_hit():
				check("the sweep sends %s back over him from %d" % [target, gap], g.launch_velocity().x < 0.0 and g.launch_velocity().y > 0.0, g.launch_velocity())


func test_dash_attack_fades() -> void:
	var got := []
	for gap in [26.0, 40.0]:
		versus(gap)
		both(Pad.make(1, 0), null, 8)
		both(Pad.make(1, 0, A))
		if until_hit():
			got.append(w.report.damage)
	check("the slide hits, and hardest at the start", got.size() == 2 and got[0] >= got[1] and got[0] <= 9.0, got)


func test_forward_smash_is_strong_all_along() -> void:
	var boxes: Array = f.character.moves.fsmash.hitboxes
	check("every part of the palm strike is as strong as the palm", boxes.all(func(h): return near(h.damage, 19.0) and h.get("electric", false)), boxes)
	versus(11.0)
	both(GROUND.fsmash)
	check("it stings", until_hit() and w.events.any(func(e): return e.type == "hit" and e.electric), w.report)


func test_head_first() -> void:
	versus(60.0)
	both(GROUND.usmash)
	var safe := []
	for i in 14:
		if f.state_frame >= 9 and f.state_frame <= 14:
			safe.append(f.hurtboxes.any(func(b): return b.state == "invincible"))
		both()
	check("nothing hurts his head while it hits", safe.size() >= 5 and not false in safe, safe)
	var front := pose_at("usmash", 9, "crown")
	var over := pose_at("usmash", 11, "crown")
	var back := pose_at("usmash", 14, "crown")
	check("it goes from the front over to the back", front.x > over.x and over.x > back.x and over.y > front.y and over.y > 15.0, [front, over, back])


func test_down_smash_goes_round() -> void:
	for gap in [11.0, -11.0]:
		for target in CAST:
			versus(gap, target)
			check("down smash hits %s at %d" % [target, gap], swing(GROUND.dsmash) > 0 and signf(g.launch_velocity().x) == signf(gap), w.report)
			check("...as hard as it should there", w.report.damage >= (16.0 if gap > 0.0 else 13.0), w.report.damage)


# --- In the air ---

## The one that gets better with age.
func test_neutral_air_grows() -> void:
	var got := []
	for wait in [0, 12]:
		hover("trotter", "nair", Vector2(60.0, 0.0))
		both(null, null, wait)
		g.x = f.x + 9.0
		g.y = f.y
		until_hit(40)
		got.append(w.report.get("damage", 0.0))
	check("neutral air hits harder late than early", got == [10.0, 14.0], got)


func test_forward_air_lifts() -> void:
	hover("flak", "fair", Vector2(11.0, 2.0))
	check("the fist does 17 and sends them up", until_hit() and near(w.report.damage, 17.0) and w.report.angle > 45.0, w.report)
	check("...with a knockout in it", f.character.moves.fair.hitboxes[0].kbg >= 80)


func test_stomp() -> void:
	for target in CAST:
		hover(target, "dair", Vector2(2.0, -17.0))
		check("both soles drive %s straight down" % target, until_hit() and near(w.report.damage, 14.1, 0.01) and g.launch_velocity().y < -1.0, [w.report, g.launch_velocity()])
	hover("flak", "dair", Vector2(0.0, 16.0))
	check("nobody above him is hit", not until_hit(45), w.report)
	hover("flak", "dair", Vector2(6.0, 4.0))
	check("beside his legs it is only a kick", until_hit() and near(w.report.damage, 14.1, 0.01) and g.launch_velocity().y > 0.0, [w.report, g.launch_velocity()])


func test_back_air_behind() -> void:
	for target in CAST:
		hover(target, "bair", Vector2(-12.0, 0.0))
		check("back air reaches %s behind him" % target, until_hit() and g.launch_velocity().x < 0.0, w.report)


func test_up_air_above() -> void:
	for target in CAST:
		for x in [-5.0, 0.0, 5.0]:
			hover(target, "uair", Vector2(x, 17.0))
			check("up air reaches %s over him at %d" % [target, x], until_hit() and g.launch_velocity().y > 0.0, w.report)


# --- Throws ---

## He goes round with them, and whoever stands too close is hit by somebody's boots.
func test_back_throw_hits_others() -> void:
	hold("flak")
	var other = w.add_fighter(GameData.load_character("yuzu"))
	other.x = f.x + 12.0
	other.y = 0.0
	other._stand_on(0)
	other._set_state("wait", 0)
	w.step([Pad.make(-1, 0), Pad.new(), Pad.new()])
	check("three times round", f.move_id == "bthrow", f.label())
	for i in 50:
		w.step([Pad.new(), Pad.new(), Pad.new()])
	check("the one in his hands takes 12", near(g.percent, 12.0), g.percent)
	check("the one next to them takes 8", near(other.percent, 8.0), other.percent)


func test_back_throw_is_the_strongest() -> void:
	var far := {}
	for t in THROWS:
		hold("flak", 120.0)
		both(Pad.make(t[1], t[2]))
		for i in 60:
			if w.report.get("kind", "") == "hit":
				break
			both()
		far[t[0]] = w.report.knockback
	check("his back throw knocks out before the others", far.bthrow > far.fthrow + 5.0 and far.bthrow > far.uthrow and far.bthrow > far.dthrow, far)


# --- Back on stage ---

func test_two_ways_up() -> void:
	for q in [[0.0, "ledge_attack", 8.0], [99.0, "ledge_attack", 8.0], [100.0, "ledge_attack_slow", 10.0]]:
		fresh()
		air(-79, -6)
		f.percent = q[0]
		until("ledge_hang", 40, 1)
		go(0, 0, 0, 10)
		go(0, 0, A)
		check("at %d%% he uses %s" % [q[0], q[1]], f.move_id == q[1], [f.label(), f.x, f.y])
		var most := 0.0
		for i in 62:
			for h in f.hitboxes:
				most = maxf(most, h.box.damage)
			go()
		check("...for %d" % q[2], near(most, q[2]), most)
		check("...and ends on the stage", f.grounded and f.x > -70.0 and f.y == 0.0, [f.state, f.x, f.y])


func test_no_steering_behind() -> void:
	# His sweep means to send them there.
	var sweep = GROUND.dtilt
	GROUND.erase("dtilt")
	super()
	GROUND.dtilt = sweep
