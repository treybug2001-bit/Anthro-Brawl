extends "res://tests/combat_base.gd"
## Techs, bounces and getting up. Run:
##   Godot --headless --path . --script res://tests/run_tech_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
## High above the end of the stage, where no platform is in the way.
const CLEAR := Vector2(65, 160)


## The target in mid launch at this spot, with a fighter standing out of the way.
func fly(id := "flak", at := Vector2(0, 40), launch := Vector2.ZERO, state := "launched") -> void:
	versus(6.0, id)
	f.x = -60.0
	g._leave_ground()
	g._set_state(state, 0)
	g.x = at.x
	g.y = at.y
	g.kx = launch.x
	g.ky = launch.y
	g.hitstun = 200 if state == "launched" else 0


## Steps until the target leaves its state. Returns the number of steps, the last one included.
func leave(q = null, limit := 400) -> int:
	var was: String = g.state
	for i in limit:
		both(null, q)
		if g.state != was:
			return i + 1
	return -1


## Falls from a height and presses shield so many frames before the floor. Below zero is after it.
func fall_and_press(before: Array, state := "launched", stick := Vector2.ZERO, id := "flak") -> void:
	fly(id, CLEAR, Vector2.ZERO, state)
	var lands := leave()
	fly(id, CLEAR, Vector2.ZERO, state)
	for i in range(1, lands + 6):
		var pressed: bool = (lands - i) in before
		both(null, Pad.make(stick.x, stick.y, S if pressed else 0))
		if i == lands and before.min() >= 0:
			return


# --- On the floor ---

func test_window() -> void:
	for state in ["launched", "tumble"]:
		for k in [0, 1, 10, 19]:
			fall_and_press([k], state)
			check("%s: shield %d frames before the floor techs" % [state, k], g.state == "tech" and g.tech_note.before == k, [g.state, g.tech_note])
		for k in [20, 30]:
			fall_and_press([k], state)
			check("%s: %d frames before is too early" % [state, k], g.state == "knockdown" and g.tech_note.before == k, [g.state, g.tech_note])
		fall_and_press([-3], state)
		check(state + ": pressing after the landing is too late", g.state == "knockdown" and g.tech_note.late == 3, [g.state, g.tech_note])
	fall_and_press([99])
	check("without a press there is no tech", g.state == "knockdown" and g.tech_note.before < 0 and g.tech_note.late < 0, g.tech_note)


func test_lockout() -> void:
	fall_and_press([25, 5])
	check("a second press within 40 frames does not count", g.state == "knockdown" and g.tech_note.locked, [g.state, g.tech_note])
	fly("flak", CLEAR)
	var lands := leave()
	check("(a fall long enough to press twice)", lands > 50, lands)
	fly("flak", CLEAR)
	for i in lands:
		both(null, Pad.make(0, 0, S if lands - i - 1 in [45, 5] else 0))
	check("40 frames later it counts again", g.state == "tech", [g.state, g.tech_note])


func test_press_during_the_freeze() -> void:
	# Straight along the floor at tumble strength: the landing comes on the very first frame.
	versus()
	test_move({}, {"angle": 0.0, "bkb": 90.0, "damage": 24.0})
	swing()
	var freeze: int = g.hitlag
	both(null, Pad.make(0, 0, S))
	both(null, null, freeze - 1)
	check("(still frozen the frame before)", g.hitlag == 0 and g.state == "launched", [g.hitlag, g.state])
	check("the window stands still during the freeze", g.tech_left == int(c.tech_window_frames), g.tech_left)
	both()
	check("a press during the freeze techs the landing after it", g.state == "tech", g.state)
	versus()
	test_move({}, {"angle": 0.0, "bkb": 90.0})
	both(Pad.make(0, 0, A), Pad.make(0, 0, S))
	for i in 40:
		both(null, Pad.make(0, 0, S))
		if g.state == "knockdown":
			break
	check("a shield button held since before the hit does not", g.state in ["shield_stun", "shield", "knockdown"], g.state)
	versus()
	test_move({}, {"angle": 280.0, "bkb": 90.0})
	swing()
	both(null, Pad.make(0, 0, S))
	both(null, null, 8)
	check("driven into the floor, a press during the freeze techs instead of bouncing", g.state == "tech" and g.grounded, [g.state, g.y])
	versus()
	test_move({}, {"angle": 280.0, "bkb": 90.0})
	swing()
	both(null, null, 9)
	check("...and without one it bounces", g.state == "launched" and g.y > 0.0, [g.state, g.y])


func test_weak_hits_cannot_be_teched() -> void:
	fly("flak", Vector2(0, 10), Vector2.ZERO, "hurt_air")
	g.hitstun = 60
	both(null, Pad.make(0, 0, S))
	leave()
	check("no tumble, no tech", g.state == "hurt_ground" and g.tech_note.is_empty(), [g.state, g.tech_note])


func test_tech_in_place() -> void:
	fly("flak", Vector2(0, 20), Vector2(1.5, 0))
	both(null, Pad.make(0, 0, S))
	leave()
	var at: float = g.x
	check("the hitstun is over", g.hitstun == 0 and g.grounded, g.hitstun)
	var safe := 0
	var n := 0
	while g.state == "tech":
		safe += int(g.is_intangible())
		both()
		n += 1
	check("a tech stops the slide", g.x == at, [g.x, at])
	check("it takes 26 frames, then the fighter can act", n == 27 and g.free, [n, g.free])
	check("nothing can hit it up to frame 20", safe == 21, safe)


func test_rolls() -> void:
	for id in CAST:
		for face in [1, -1]:
			for way in [1, -1]:
				fly(id, Vector2(0, 12))
				g.facing = face
				both(null, Pad.make(way, 0, S))
				leave(Pad.make(way, 0, S))
				var want := "tech_forward" if way == face else "tech_back"
				check("%s facing %d techs %s" % [id, face, "right" if way > 0 else "left"], g.state == want, g.state)
				var from: float = g.x
				var n := 0
				var safe := 0
				while g.state == want:
					safe += int(g.is_intangible())
					both()
					n += 1
				check("...rolling its full distance in 40 frames", near((g.x - from) * way, g.a.tech_roll_x, 0.01) and n == 41 and g.facing == face, [g.x - from, n])
				check("...safe for the first 20", safe == 21, safe)
	fly("flak", Vector2(60, 12))
	g.facing = -1
	both(null, Pad.make(1, 0, S))
	leave(Pad.make(1, 0, S))
	leave()
	check("a roll stops at the edge", g.grounded and g.x == w.surfaces[0].right, [g.state, g.x])


func test_stick_after_the_press() -> void:
	fly("flak", Vector2(0, 40), Vector2.ZERO, "tumble")
	both(null, Pad.make(0, 0, S))
	both(null, Pad.make(1, 0), 2)
	check("after the press a flick picks the roll and does not leave the tumble", g.state == "tumble", g.state)
	leave(Pad.make(1, 0))
	check("...and it rolls that way", g.state == "tech_back" and g.facing == -1, [g.state, g.facing])
	fly("flak", Vector2(0, 40), Vector2.ZERO, "tumble")
	both(null, Pad.make(1, 0), 2)
	check("without the press a flick still leaves it", g.state == "fall", g.state)


# --- Walls and ceilings ---

func test_walls() -> void:
	for id in CAST:
		for side in [-1, 1]:
			# side is where the wall is, seen from the target.
			# Below the reach of the ledge.
			var from := Vector2(-side * 78.0, -23.0)
			var name := "%s, wall on the %s" % [id, "right" if side > 0 else "left"]
			fly(id, from, Vector2(side * 2.0, 0))
			both(null, Pad.make(0, 0, S))
			leave()
			check(name + ": teched", g.state == "wall_tech" and g.facing == -side and g.tech_note.where == "wall", [g.state, g.facing])
			var at := Vector2(g.x, g.y)
			both(null, null, int(c.wall_tech_hold_frames))
			check("...clings to it for 14 frames", Vector2(g.x, g.y) == at and g.is_intangible(), [at, g.x, g.y])
			both()
			check("...then drops, no longer safe", g.y < at.y and not g.is_intangible(), g.y)
			var n: int = g.state_frame
			while g.state == "wall_tech":
				both()
				n += 1
			check("...and can act after 20", g.state == "fall" and n == 21, [g.state, n])
			for how in [Pad.make(0, 1, 0), Pad.make(0, 0, J)]:
				fly(id, from, Vector2(side * 2.0, 0))
				var held = Pad.make(how.sx / 80.0, how.sy / 80.0, how.buttons | S)
				both(null, held)
				leave(held)
				check("...%s leaps off" % ("up" if how.sy else "jump"), g.state == "wall_tech_jump", g.state)
				at = Vector2(g.x, g.y)
				both(null, held, 12)
				check("...up and away, still safe, midair jump kept", g.state == "jump" and (g.x - at.x) * -side > 5.0 and g.y > at.y + 10.0 and g.is_intangible() and g.jumps_used < 2, [g.state, g.x, g.y, g.jumps_used])
			fly(id, from, Vector2(side * 2.0, 0))
			while g.kx * side > 0.0:
				both()
			check("...missed, it bounces off at four fifths of the speed", g.state == "launched" and near(absf(g.kx), 0.8 * (2.0 - 0.051 * (g.state_frame)), 0.06), [g.state, g.kx, g.state_frame])
			fly(id, from, Vector2(side * 2.0, 0), "tumble")
			for i in 8:
				both()
			check("...out of hitstun it only stops there", g.state == "tumble" and g.kx == 0.0, [g.state, g.kx])


func test_ceilings() -> void:
	for id in CAST:
		fly(id, Vector2(0, -50), Vector2(0, 3))
		both(null, Pad.make(0, 0, S))
		leave()
		var at := Vector2(g.x, g.y)
		check(id + " techs the underside of the stage", g.state == "ceiling_tech" and near(at.y + g.a.ecb_height, -26.0), [g.state, at.y])
		both(null, null, 14)
		check("...and hangs there a moment", near(g.y, at.y), g.y)
		leave()
		check("...before falling free", g.state == "fall", g.state)
		fly(id, Vector2(0, -50), Vector2(0, 3))
		while g.ky > 0.0:
			both()
		check("...missed, it bounces down", g.state == "launched" and g.ky < -1.0, [g.state, g.ky])


## The forecast behind the KO effects has to follow the bounces too.
func test_forecast_off_walls() -> void:
	var wrong := []
	var bounced := 0
	var kos := 0
	for id in ["flak", "talon", "yuzu"]:
		for x in [-78.0, 78.0, 0.0, 40.0]:
			for y in [-12.0, -45.0]:
				if y > -26.0 and absf(x) < 70.0:
					continue
				for angle in [20.0, 60.0, 90.0, 200.0]:
					for side in [1, -1]:
						for power in [120.0, 220.0]:
							versus(6.0, id)
							g._leave_ground()
							g.x = x
							g.y = y
							f.x = 0.0
							g.take_hit(power, angle, side, 4)
							var said: bool = g.will_be_ko()
							var doomed: bool = g.is_doomed()
							var fell := false
							var hit_wall := false
							for i in 4 + g.hitstun:
								both()
								hit_wall = hit_wall or w.events.any(func(e): return e.type == "bounce")
								fell = fell or w.events.any(func(e): return e.type == "ko")
								if fell or g.state != "launched":
									break
							bounced += int(hit_wall)
							kos += int(fell)
							if said != fell or (doomed and hit_wall):
								wrong.append([id, x, y, angle, side, power, said, fell, doomed])
	print("        %d bounces, %d KOs" % [bounced, kos])
	check("the KO forecast is right for launches that bounce", wrong.is_empty(), wrong.slice(0, 4))
	check("with plenty of both", bounced > 20 and kos > 20, [bounced, kos])


# --- Getting up ---

func lie_down(id := "flak", px := 0.0) -> void:
	versus(6.0, id)
	f.x = -60.0
	g.x = px
	g._set_state("knockdown", 0)
	both(null, null, int(c.knockdown_frames))
	assert(g.state == "knockdown")
	both()


func test_getting_up() -> void:
	for id in CAST:
		lie_down(id)
		check(id + " lies on the floor after 26 frames", g.state == "down" and g.free, g.state)
		for how in [["up", Pad.make(0, 1)], ["jump", Pad.make(0, 0, J)], ["shield", Pad.make(0, 0, S)]]:
			lie_down(id)
			both(null, null, 5)
			both(null, how[1])
			check("...%s stands up" % how[0], g.state == "getup", g.state)
		for face in [1, -1]:
			for way in [1, -1]:
				lie_down(id)
				g.facing = face
				both(null, Pad.make(way, 0))
				var want := "getup_forward" if way == face else "getup_back"
				check("...a side rolls that way", g.state == want, g.state)
				var from: float = g.x - g.vx
				leave()
				check("...the full distance", near((g.x - from) * way, g.a.getup_roll_x, 0.01), g.x - from)
		lie_down(id)
		both(null, Pad.make(0, -1), 60)
		check("...down keeps lying", g.state == "down", g.state)
		leave(Pad.make(0, -1))
		check("...but not for ever", g.state == "getup", g.state)
	versus()
	g._set_state("knockdown", 0)
	both(null, Pad.make(1, 0), int(c.knockdown_frames) + 1)
	check("a side held since the landing rolls at the first chance", g.state == "getup_back", g.state)
	lie_down("talon")
	g.character.moves.erase("getup_attack")
	both(null, Pad.make(0, 0, A))
	check("without a getup attack, attack stands up", g.state == "getup", g.state)


func test_getup_attack() -> void:
	for side in [1, -1]:
		lie_down()
		f.x = g.x + 11.0 * side
		f.facing = -side
		g.facing = -1
		both(null, Pad.make(0, 0, A))
		check("attack gets up swinging", g.state == "getup_attack" and g.move_id == "getup_attack", g.state)
		var safe := 0
		var hits := 0
		var when := -1
		for i in 70:
			if g.state != "getup_attack":
				break
			safe += int(g.is_intangible() and g.hitlag == 0)
			both()
			for e in w.events:
				if e.type == "hit":
					hits += 1
					when = g.state_frame
		check("...it hits %s, once" % ("behind" if side > 0 else "in front"), hits == 1 and f.percent == 6.0, [hits, f.percent])
		check("...%s first" % ("second, the front" if side > 0 else "the front"), when >= (22 if side > 0 else 16) and when <= (24 if side > 0 else 18), when)
		check("...sending them away", (f.x - g.x) * side > 11.0, f.x - g.x)
		check("...safe for its first 20 frames", safe == 20, safe)


func test_catching_a_roll() -> void:
	versus(8.0)
	g._set_state("tech_back", 0)
	both(Pad.make(0, 0, Pad.GRAB))
	both(null, null, 8)
	check("a roll cannot be grabbed while it is safe", g.held_by < 0, g.state)
	versus(8.0)
	g._set_state("tech", 14)
	both(Pad.make(0, 0, Pad.GRAB))
	both(null, null, 8)
	check("...but its end can be", g.held_by == 0 and w.report.chased, [g.state, w.report])
	lie_down()
	f.x = g.x - 8.0
	both(Pad.make(0, 0, Pad.GRAB))
	both(null, null, 8)
	check("someone lying down cannot be grabbed", g.held_by < 0, g.state)


# --- Training ---

func dummy(options: Dictionary) -> void:
	w.training = {"percent": 0.0, "weight": 0.0, "reset": false, "reset_frames": 45}
	w.training.merge(options, true)


func test_dummy_techs() -> void:
	for side in [1, -1]:
		for q in [["none", 9], ["stay", 0], ["in", -side], ["out", side]]:
			fly("flak", Vector2(0, 20))
			f.x = -30.0 * side
			g.facing = -side
			dummy({"tech": q[0]})
			leave()
			var want: String = "knockdown" if q[1] == 9 else "tech" if q[1] == 0 else "tech_forward" if q[1] == g.facing else "tech_back"
			check("dummy set to '%s' gives %s" % [q[0], want], g.state == want, g.state)
	var seen := {}
	for i in 60:
		fly("flak", Vector2(0, 20 + i * 0.7))
		dummy({"tech": "random"})
		leave()
		seen[g.state] = seen.get(g.state, 0) + 1
	check("random mixes all four", seen.size() == 4 and seen.values().min() >= 5, seen)
	fly("flak", Vector2(-80, -14), Vector2(2, 0))
	dummy({"tech": "stay"})
	leave()
	check("the dummy techs walls as well", g.state == "wall_tech", g.state)
	for guard in ["hold", "after"]:
		fly("flak", Vector2(0, 40))
		g.hit_age = 0
		dummy({"shield": guard})
		leave()
		check("holding shield does not tech by accident (%s)" % guard, g.state == "knockdown", g.state)
		leave()
		both(null, null, 30)
		check("...nor stand up", g.state == "down", g.state)


func test_dummy_getups() -> void:
	for q in [["none", "down"], ["stand", "getup"], ["in", "getup_forward"], ["out", "getup_back"], ["attack", "getup_attack"]]:
		lie_down()
		g.facing = -1
		dummy({"getup": q[0]})
		both(null, null, 2)
		check("on the floor, '%s' gives %s" % q, g.state == q[1], g.state)
	var seen := {}
	for i in 60:
		lie_down()
		w.frame += i
		dummy({"getup": "random"})
		both(null, null, 2)
		seen[g.state] = seen.get(g.state, 0) + 1
	check("random mixes all four", seen.size() == 4 and seen.values().min() >= 5, seen)


func test_dummy_on_ledge() -> void:
	for id in CAST:
		versus(6.0, id)
		f.x = -30.0
		dummy({"place": "ledge", "tech": "stay"})
		g.percent = 60.0
		w.hang_dummy()
		both(null, null, 60)
		check(id + " waits on the ledge", g.ledge == 1 and g.state == "ledge_hang" and g.invincible == 0, [g.state, g.invincible])
		var l: Dictionary = w.ledges[1]
		f._leave_ground()
		f._set_state("fall", 0)
		f.facing = 1
		f.x = l.x + 8.0
		f.y = l.y - 8.0
		both(Pad.make(-1, 0, A))
		for i in 60:
			both()
			if g.state != "ledge_hang" and g.state != "launched":
				break
		check("a back air sends it into the wall, and it techs", w.report.get("move") == f.character.moves.bair.name and g.state == "wall_tech", [w.report.get("move"), g.state])
		f.respawn()
		for i in 200:
			both()
			if g.state == "ledge_hang":
				break
		check("...then goes back to the ledge", g.state == "ledge_hang" and w.ledges[1].occupant == 1, [g.state, g.x, g.y])
	for held in [{"shield": "hold"}, {"crouch": true}, {"attack": "jab"}]:
		versus(6.0)
		f.x = -30.0
		dummy(held.merged({"place": "ledge"}))
		w.hang_dummy()
		both(null, null, 90)
		check("it keeps hanging with %s" % held, g.state == "ledge_hang", g.state)
	versus(6.0)
	f.put_on_ledge(1)
	dummy({"place": "ledge"})
	both(null, null, 30)
	check("it does not take a ledge from the player", f.ledge == 1 and g.ledge < 0 and w.ledges[1].occupant == 0, [f.state, g.state])


func test_wall_drill() -> void:
	for id in CAST:
		for stick in [Vector2.ZERO, Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]:
			for press in [true, false]:
				versus(20.0)
				f.character = GameData.load_character(id)
				f.a = f.character.flat
				dummy({"attack": "wall"})
				both(null, null, 60)
				check(id + " is launched after standing still", f.state == "launched" and w.report.get("tumble", false) and f.x > w.ledges[1].x, [f.state, f.x])
				var p = Pad.make(stick.x, stick.y, S if press else 0)
				for i in 80:
					both(p)
					if f.tech_note.has("where"):
						break
				var want := "none" if not press else "wall_tech_jump" if stick.y > 0.0 else "wall_tech"
				check("%s, stick %s, shield %s: meets the wall" % [id, stick, press], f.tech_note.get("where") == "wall" and f.tech_note.ok == press, f.tech_note)
				check("...and gives the right state", f.state == (want if press else "launched"), f.state)
	check("the readout names it", w.report.move == "Thrown at the wall" and not w.report.tech.ok, w.report)
	versus(20.0)
	dummy({"attack": "wall"})
	for i in 120:
		both(Pad.make(0.5 if i % 40 < 20 else -0.5, 0))
	check("moving about keeps you on the stage", f.grounded, f.state)


func test_readout() -> void:
	for q in [["stay", true], ["none", false]]:
		versus()
		dummy({"tech": q[0]})
		test_move({}, {"bkb": 80.0, "angle": 60.0})
		swing()
		check("no word on the tech before the landing", w.report.tumble and w.report.tech.is_empty(), w.report)
		for i in 200:
			both()
			if g.state in ["tech", "knockdown"]:
				break
		check("the report tells how it went", w.report.tech.get("where", "") == "floor" and w.report.tech.ok == q[1], w.report.tech)
	# The follow-up on someone who missed a tech is no true combo: they had a way out.
	g.x = f.x + 6.0
	both(null, null, 4)
	swing()
	check("a hit on a floored fighter is a tech chase, not a true combo", g.percent > 15.0 and not w.report.combo and w.report.chased and w.report.hits == 1, [g.percent, w.report])
	versus()
	test_move({}, {"bkb": 82.0, "angle": 90.0, "kbg": 0.0})
	swing()
	both(null, null, g.hitlag + 3)
	g.x = 6.0
	g.y = 4.0
	g.vy = 0.0
	g.kx = 0.0
	g.ky = 0.3
	f._set_state("wait", 0)
	swing()
	check("a hit before the landing still is", w.report.combo and not w.report.chased and w.report.hits == 2, w.report)
