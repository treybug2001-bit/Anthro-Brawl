extends "res://tests/base.gd"
## Movement tests. Run:
##   Godot --headless --path . --script res://tests/run_tests.gd


# --- Input ---

func test_tilt_versus_smash() -> void:
	go(1)
	check("full stick from neutral dashes", f.state == "dash", f.state)
	fresh()
	go(0.5)
	go(1)
	check("one frame of stick travel still dashes", f.state == "dash", f.state)
	fresh()
	for v in [0.3, 0.4, 0.5, 0.7, 1.0]:
		go(v)
	check("slow push to full walks", f.state == "walk", f.state)
	fresh()
	go(0.5, 0, 0, 60)
	check("half tilt walks at half speed", near(f.vx, a.walk_speed * 0.5), f.vx)


func test_input_buffer() -> void:
	air(0, 10.0)
	until("landing")
	go(0, 0, J)
	go(0, 0, J, 10)
	check("no buffer: early jump during landing is ignored", f.state == "wait", f.state)
	air(0, 10.0)
	w.data.settings.input_buffer_frames = 5
	until("landing")
	go(0, 0, J)
	go(0, 0, J, 4)
	check("buffer 5: same input jumps", f.state == "jumpsquat", f.state)


# --- Ground ---

func test_dash_dance() -> void:
	go(1, 0, 0, 5)
	for i in 6:
		var dir := -1.0 if i % 2 == 0 else 1.0
		go(dir)
		check("reversal %d is an instant new dash" % i, f.state == "dash" and f.state_frame == 1 and f.facing == int(dir) and near(f.vx, dir * a.dash_speed), [f.state, f.state_frame, f.vx])
		go(dir, 0, 0, 5)


func test_dash_run_skid() -> void:
	go(1, 0, 0, 11)
	check("still initial dash on frame 11", f.state == "dash" and f.state_frame == 11, [f.state, f.state_frame])
	go(1)
	check("run begins on frame 12", f.state == "run", f.state)
	go(1, 0, 0, 5)
	check("run reaches 2.2", near(f.vx, 2.2), f.vx)
	go(0)
	check("release run skids", f.state == "skid", f.state)
	go(0, 0, 0, a.skid_frames - 1)
	check("skid lasts 12 frames", f.state == "skid" and f.state_frame == 12, [f.state, f.state_frame])
	go()
	check("then he stands", f.state == "wait" and near(f.vx, 0.0, 0.3), [f.state, f.vx])
	fresh()
	go(1, 0, 0, 14)
	go(-1)
	check("reversing a run is a skid turn, not a dash", f.state == "skid_turn", f.state)
	go(-1, 0, 0, a.skid_turn_frames)
	check("skid turn leads into a run the other way", f.state == "run" and f.facing == -1, [f.state, f.facing])
	fresh()
	go(1, 0, 0, 14)
	go(0, -1)
	check("crouch cancels a run", f.state == "squat", f.state)


func test_foxtrot() -> void:
	go(1, 0, 0, 3)
	go(0, 0, 0, 10)
	go(1)
	check("re-smash late in a dash starts a new dash", f.state == "dash" and f.state_frame == 1, [f.state, f.state_frame])


func test_moonwalk() -> void:
	go(1)
	go(1)
	for p in [[0.7, -0.7], [0.0, -1.0], [-0.4, -0.9], [-0.6, -0.8], [-0.75, -0.6]]:
		go(p[0], p[1])
	var from: float = f.x
	var ahead := true
	while f.state == "dash":
		ahead = ahead and f.facing == 1
		go(-1)
	check("moonwalk moves backward while facing forward", f.x < from - 5.0 and ahead, [from, f.x, ahead])


func test_turn() -> void:
	go(-0.4)
	check("tilt back turns, and he faces the other way at once", f.state == "turn" and f.facing == -1, [f.state, f.facing])
	go(-0.4, 0, 0, 2)
	check("turn leads to walk from frame 3", f.state == "walk", f.state)
	fresh()
	go(-0.4)
	go(0, 0, 0, 8)
	check("a tap only turns him", f.state == "wait" and f.facing == -1, [f.state, f.facing])


func test_edges() -> void:
	fresh(69.0)
	f.vx = 1.5
	go()
	check("standing slide stops at the edge", f.grounded and near(f.x, 70.0), [f.x, f.state])
	fresh(68.5)
	go(1)
	check("dash runs off the edge", not f.grounded and f.state == "fall", f.state)
	check("walking off uses up the ground jump", f.jumps_used == 1, f.jumps_used)


# --- Jumping ---

func apex_after(held_frames: int) -> float:
	fresh()
	go(0, 0, J, held_frames)
	var top := 0.0
	for i in 40:
		go()
		top = maxf(top, f.y)
	return top


func test_jumpsquat() -> void:
	go(0, 0, J, 3)
	check("grounded through 3 frames of jumpsquat", f.state == "jumpsquat" and f.grounded, f.state)
	go(0, 0, J)
	check("airborne on frame 4", f.state == "jump" and not f.grounded, f.state)


func test_short_hop_window() -> void:
	var short: float = apex_after(1)
	check("a one frame tap is a short hop", near(short, f._rise_from(a.short_hop_speed)), short)
	var same := true
	for held in range(1, 8):
		same = same and near(apex_after(held), short)
	check("letting go on any of the first 8 frames gives the same short hop", same)
	var full: float = apex_after(8)
	check("holding through frame 8 is a full hop of the usual height", near(full, f._rise_from(a.full_hop_speed)), full)
	check("full hop reaches a side platform", full > 27.0, full)
	print("        short hop %.1f units, full hop %.1f units" % [short, full])


func test_strict_short_hop() -> void:
	a.short_hop_window_frames = 3
	go(0, 0, J, 4)
	check("window 3 is the strict rule: full speed on frame 4", near(f.vy, a.full_hop_speed), f.vy)
	fresh()
	a.short_hop_window_frames = 3
	go(0, 0, J, 3)
	go()
	check("  ...even when released on frame 4", near(f.vy, a.full_hop_speed), f.vy)
	fresh()
	a.short_hop_window_frames = 3
	go(0, 0, J, 2)
	go(0, 0, 0, 2)
	check("  ...and a release during jumpsquat short hops", near(f.vy, a.short_hop_speed), f.vy)


func test_leaving_the_window_early() -> void:
	go(0, 0, J, 5)
	go(0, 0, J | Pad.JUMP_Y)
	check("air jump inside the window is not overwritten", f.state == "air_jump", f.state)
	go(0, 0, J | Pad.JUMP_Y, 4)
	check("  ...speed is the air jump alone", near(f.vy, a.air_jump_speed - 4 * a.gravity), f.vy)


func test_tap_jump() -> void:
	go(0, 1, 0, 12)
	check("stick flick jumps once, no accidental double jump", f.state == "jump" and f.jumps_used == 1, [f.state, f.jumps_used])
	fresh()
	go(0, 1)
	go(0, 0, 0, 3)
	check("stick released early short hops", near(f.vy, a.short_hop_speed), f.vy)
	fresh()
	w.data.settings.tap_jump = false
	go(0, 1, 0, 4)
	check("tap jump can be turned off", f.state == "wait", f.state)


func test_jump_momentum() -> void:
	go(1, 0, 0, 16)
	go(1, 0, J, 3)
	go(1, 0, J)
	check("run speed carries into the jump, over the air speed cap", f.vx > a.air_speed + 0.5, f.vx)
	var v: float = f.vx
	go(1, 0, J, 3)
	check("extra speed fades by air friction only", near(f.vx, v - 3 * a.air_friction), f.vx)


func test_double_jump() -> void:
	go(0, 0, J, 10)
	go()
	go(-1, 0, J)
	check("air jump sets speed and can reverse drift", f.state == "air_jump" and near(f.vy, a.air_jump_speed) and f.vx < 0, [f.state, f.vx, f.vy])
	go()
	go(0, 0, J)
	check("no third jump", near(f.vy, a.air_jump_speed - 2 * a.gravity), f.vy)


# --- Falling ---

func test_fast_fall() -> void:
	go(0, 0, J, 8)
	go(0, -1, J)
	check("down while rising does not fast fall", f.vy > 0.0 and not f.fast_falling, f.vy)
	while f.vy > -0.5:
		go(0, -1, J)
	check("holding down past the apex does not fast fall", not f.fast_falling, f.vy)
	go()
	go(0, -1)
	check("fresh flick after apex sets 3.4 at once", near(f.vy, -3.4), f.vy)
	air(0, 150.0)
	go(0, 0, 0, 25)
	check("normal fall speed caps at 2.8", near(f.vy, -2.8), f.vy)
	air(0, 150.0)
	go(0, -0.3, 0, 6)
	for v in [-0.4, -0.5, -0.8]:
		go(0, v)
	check("slow tilt down does not fast fall", not f.fast_falling, f.vy)


# --- Air dodge ---

func test_air_dodge_curve() -> void:
	air(0, 120.0)
	go(1, 0, S)
	check("launches at 3.1", near(f.vx, 3.1), f.vx)
	for i in 5:
		go()
	check("times 0.9 per frame", near(f.vx, 3.1 * pow(0.9, 5)), f.vx)
	air(0, 120.0)
	go(1, 1, S)
	check("diagonal is also 3.1 total", absf(sqrt(f.vx * f.vx + f.vy * f.vy) - 3.1) < 0.001, [f.vx, f.vy])
	air(0, 120.0, 0.5, -1.0)
	go(0, 0, S)
	check("neutral air dodge stops in place", near(f.vx, 0.0) and near(f.vy, 0.0), [f.vx, f.vy])
	until("helpless")
	check("then helpless", f.state == "helpless", f.state)
	f.y = 100.0
	go(0, 0, J)
	go()
	go(0, 0, S)
	check("helpless cannot jump or dodge", f.state == "helpless", f.state)
	until("landing_special")
	check("helpless lands with special lag", f.state == "landing_special", f.state)


func test_wavedash() -> void:
	go(0, 0, J, 3)
	var from: float = f.x
	go(0.9539, -0.3, J | S)
	check("frame-perfect wavedash lands on the 4th frame", f.state == "landing_special" and f.grounded, f.state)
	var v: float = f.vx
	check("horizontal speed kept on landing", v > 2.9, v)
	go()
	check("slides on traction", near(f.vx, v - a.traction * c.over_walk_traction_mult), f.vx)
	go(0, 0, 0, 9)
	check("still locked on lag frame 10", f.state == "landing_special" and f.state_frame == 10, [f.state, f.state_frame])
	go(0, 0, J)
	check("free on the next frame", f.state == "jumpsquat", f.state)
	fresh()
	go(0, 0, J, 3)
	go(0.9539, -0.3, J | S)
	go(0, 0, 0, 50)
	print("        wavedash distance: %.1f units" % (f.x - from))
	check("wavedash travels a useful distance", f.x - from > 20.0, f.x - from)
	fresh()
	go(0, 0, J, 3)
	go(0, 0, J, 2)
	go(0.9539, -0.3, J | S)
	check("a late wavedash spends time in the air first", f.state == "air_dodge", f.state)


func test_waveland() -> void:
	air(40, 28.0, 0.0, -0.5)
	go(-1, 0, S)
	check("dodge just above a platform is still airborne", f.state == "air_dodge", f.state)
	air(40, 28.0, 0.0, -0.5)
	go(-0.8, -0.6, S)
	check("waveland onto a platform keeps speed", f.state == "landing_special" and f.surface == 2, [f.state, f.surface])
	check("  ...sliding left", f.vx < -2.0, f.vx)
	air(23.5, 28.0, 0.0, -0.5)
	go(-0.8, -0.6, S)
	go()
	go()
	check("sliding off the platform cancels the lag", f.state == "fall" and not f.grounded, f.state)


# --- Platforms ---

func test_platform_drop() -> void:
	fresh(40, 2)
	check("standing on a side platform", near(f.y, 27.0), f.y)
	go(0, -1)
	check("first a crouch", f.state == "squat", f.state)
	go(0, -1, 0, 3)
	check("flick down drops through on crouch frame 4", f.state == "platform_drop" and f.y < 27.0, [f.state, f.y])
	fresh(40, 2)
	for v in [-0.3, -0.35, -0.4, -0.45, -0.5, -0.65, -1.0]:
		go(0, v)
	go(0, -1, 0, 20)
	check("slow tilt down only crouches", f.state == "crouch" and near(f.y, 27.0), [f.state, f.y])
	fresh()
	go(0, -1, 0, 20)
	check("no drop through the solid floor", f.state == "crouch", f.state)


func test_shield_drop() -> void:
	fresh(40, 2)
	go(0, 0, S, 12)
	check("shield held", f.state == "shield", f.state)
	go(0, -1, S)
	check("shield drop is instant", f.state == "platform_drop" and f.y < 27.0, [f.state, f.y])
	go(0, 0, J)
	check("can act right out of it", f.state == "air_jump", f.state)


func test_platform_landing() -> void:
	air(40, 40.0)
	go(0, 0, 0, 40)
	check("lands on platform", f.surface == 2, f.surface)
	air(40, 40.0)
	go(0, -1, 0, 40)
	check("holding down falls through it", f.surface == 0, f.surface)
	fresh(40)
	go(0, 0, J, 8)
	var under: bool = f.y < 27.0
	go(0, 0, J, 8)
	check("jumps up through a platform", under and f.y > 27.0, f.y)
	air(40, 150.0)
	f.fast_falling = true
	f.vy = -3.4
	go(0, 0, 0, 60)
	check("fast fall never tunnels", f.surface == 2, f.surface)


# --- Shield ---

func test_shield() -> void:
	go(0, 0, S)
	check("shield starts", f.state == "shield_on", f.state)
	go(0, 0, S | J)
	check("jump out of shield", f.state == "jumpsquat", f.state)
	fresh()
	go(0, 0, S, 12)
	go()
	check("release plays shield drop lag", f.state == "shield_off", f.state)
	go(0, 0, J)
	check("which can be jump cancelled", f.state == "jumpsquat", f.state)
	fresh()
	go(1)
	go(1, 0, S)
	check("no shield during initial dash", f.state == "dash", f.state)
	fresh()
	go(1, 0, 0, 14)
	go(1, 0, S)
	check("shield out of run", f.state == "shield_on", f.state)


# --- Ledge ---

func hang() -> void:
	air(74, 0.0)
	f.facing = -1
	until("ledge_catch")


func test_ledge() -> void:
	hang()
	check("falling past the ledge grabs it", f.state == "ledge_catch", f.state)
	check("invincible on grab", f.is_intangible(), f.invincible)
	go(0, 0, 0, 37)
	check("invincibility runs out", not f.is_intangible(), f.invincible)
	check("still hanging", f.state == "ledge_hang", f.state)
	go(-1, 0, 0, 1)
	check("toward the stage climbs", f.state == "ledge_climb", f.state)
	until("wait")
	check("climb ends standing on stage", f.grounded and near(f.y, 0.0) and f.x < 70.0 and w.ledges[1].occupant == -1, [f.x, f.y])
	hang()
	go(0, 0, 0, 10)
	go(0, 0, J)
	until("jump")
	go(0, 0, 0, 80)
	check("ledge jump lands on stage", f.grounded and f.surface == 0, [f.x, f.y])
	hang()
	go(0, 0, 0, 10)
	go(0, 0, S)
	check("shield rolls", f.state == "ledge_roll", f.state)
	until("wait")
	check("roll goes further in than climb", f.x < 45.0, f.x)
	for side in [-1, 1]:
		for look in [-1, 1]:
			air(74.0 * side, 0.0)
			f.facing = look
			until("ledge_catch", 30)
			check("grabs the %s ledge facing %s, and turns to the stage" % ["right" if side > 0 else "left", "right" if look > 0 else "left"], f.state == "ledge_catch" and f.facing == -side, [f.state, f.facing])
	air(74, 0.0)
	go(0, -1, 0, 20)
	check("holding down refuses the ledge", f.ledge < 0, f.state)
	air(66, 3.0)
	f._stand_on(0)
	f.facing = 1
	f._set_state("wait", 0)
	go(1, 0, 0, 40)
	check("dashing off and holding away does not snap to the ledge", f.ledge < 0, f.state)


func test_ledge_dash() -> void:
	hang()
	go(0, 0, 0, 10)
	go(1)
	check("away lets go", f.state == "fall" and w.ledges[1].occupant == -1, f.state)
	go(0)
	go(-1, 0, J)
	check("ledge drop keeps the air jump", f.state == "air_jump", f.state)
	for i in 30:
		if f.y > 2.0:
			break
		go(-1, 0)
	go(-0.8, -0.6, S)
	for i in 3:
		go()
	check("ledgedash slides onto stage still invincible", f.state == "landing_special" and f.is_intangible(), [f.state, f.x, f.y, f.invincible])


## Puts the fighter in the air beside a ledge, then air dodges. side is 1 for the right ledge.
func dodge_from(out: float, height: float, dx: float, dy: float, side := 1, hold := 40) -> void:
	air((70.0 + out) * side, height)
	f._set_state("helpless", 0)   # nothing else may grab first
	f._set_state("fall", 0)
	go(dx * side, dy, S)
	for i in hold:
		if f.ledge >= 0 or f.grounded:
			return
		go(dx * side, dy)


func test_air_dodge_to_ledge() -> void:
	for side in [-1, 1]:
		for q in [[25.0, -12.0, -1.0, 0.0, "straight in"], [22.0, -30.0, -0.7, 0.7, "up and in"], [20.0, 4.0, -0.8, -0.6, "down and in, stick held"],
				[5.0, -36.0, 0.0, 1.0, "straight up"], [24.0, -3.0, -1.0, 0.0, "in, feet just under the edge"]]:
			dodge_from(q[0], q[1], q[2], q[3], side)
			check("air dodge %s grabs the %s ledge" % [q[4], "right" if side > 0 else "left"], f.state == "ledge_catch" and f.facing == -side, [f.state, f.x, f.y])
	check("grabbing during the dodge gives the usual invincibility", f.invincible == int(c.ledge_invincible_frames), f.invincible)
	go(0, 0, 0, 12)
	go(0, 0, J)
	check("...and every ledge option", f.state == "ledge_jump", f.state)
	dodge_from(4.0, -10.0, 1.0, 0.0)
	check("dodging away from the ledge does not grab it", f.ledge < 0 and f.x > 90.0, [f.state, f.x])
	dodge_from(4.0, -2.0, 0.0, -1.0, 1, 12)
	check("dodging straight down past it does not either", f.ledge < 0, [f.state, f.y])
	dodge_from(8.0, 8.0, -0.8, -0.6)
	check("a dodge that reaches the stage still lands on it", f.state == "landing_special" and f.grounded, [f.state, f.x, f.y])
	hang()
	var g = w.add_fighter(GameData.load_character("flak"))
	g.x = 95.0
	g.y = -12.0
	g.vy = 0.0
	g._set_state("fall", 0)
	for i in 20:
		w.step([Pad.new(), Pad.make(-1, 0, S)])
	check("an occupied ledge cannot be taken", f.ledge == 1 and g.ledge < 0 and g.x < 80.0, [f.ledge, g.ledge, g.x])


func test_edgehog() -> void:
	hang()
	var g = w.add_fighter(GameData.load_character("flak"))
	g.x = 74.0
	g.y = 0.0
	g.vy = 0.0
	g.facing = -1
	for i in 15:
		w.step([Pad.new(), Pad.new()])
	check("second fighter cannot take an occupied ledge", f.ledge == 1 and g.ledge == -1 and g.y < -20.0, [g.ledge, g.y])


func test_walls() -> void:
	air(80, -20.0)
	go(-1, 0, 0, 1)
	f.facing = 1
	var inside := false
	for i in 25:
		go(-1, 0)
		if f.y < -7.5 and f.y > -26.0 and f.x < 70.0:
			inside = true
	check("cannot drift into the side of the stage", not inside, f.x)
	air(0, -60.0, 0.0, 6.0)
	f._set_state("jump", 1)
	go(0, 0, 0, 5)
	check("ceiling stops upward movement", f.y + a.ecb_height <= -25.9, f.y)


# --- Every character ---

const ROSTER := {
	"flak": {"weight": 75.0, "gravity": 0.23, "fall_speed": 2.8, "fast_fall_speed": 3.4, "run_speed": 2.2, "air_speed": 0.83},
	"halvard": {"weight": 87.0, "gravity": 0.085, "fall_speed": 2.2, "fast_fall_speed": 2.5, "run_speed": 1.8, "air_speed": 0.90},
	"talon": {"weight": 104.0, "gravity": 0.13, "fall_speed": 2.9, "fast_fall_speed": 3.5, "run_speed": 2.3, "air_speed": 1.12},
	"yuzu": {"weight": 90.0, "gravity": 0.12, "fall_speed": 2.13, "fast_fall_speed": 3.0, "run_speed": 1.8, "air_speed": 0.8},
	"bruno": {"weight": 117.0, "gravity": 0.12, "fall_speed": 2.35, "fast_fall_speed": 2.95, "run_speed": 1.7, "air_speed": 0.95},
	"trotter": {"weight": 100.0, "gravity": 0.095, "fall_speed": 1.7, "fast_fall_speed": 2.3, "run_speed": 1.5, "air_speed": 0.9},
}


func play_as(id: String) -> void:
	fresh()
	f.character = GameData.load_character(id)
	f.a = f.character.flat
	a = f.a


func test_roster() -> void:
	var flak: Dictionary = GameData.load_character("flak")
	check("the roster lists the five characters", w.data.settings.roster == ROSTER.keys(), w.data.settings.roster)
	for id in ROSTER:
		play_as(id)
		var missing := []
		for group in flak.attributes:
			for key in flak.attributes[group]:
				if not f.character.attributes.get(group, {}).has(key):
					missing.append(key)
		check(id + " has every value", missing.is_empty() and a.size() == flak.flat.size(), missing)
		var wrong := []
		for key in ROSTER[id]:
			if not near(a[key], ROSTER[id][key]):
				wrong.append([key, a[key]])
		check(id + " matches the movement table", wrong.is_empty(), wrong)
		var shapes := true
		for h in f.character.hurtboxes:
			shapes = shapes and f.character.poses.index.has(h.from) and f.character.poses.index.has(h.to)
		check(id + "'s hurtboxes hang on real body points", shapes and f.character.hurtboxes.size() == 10)


func test_roster_movement() -> void:
	for id in ROSTER:
		play_as(id)
		f.x = -65.0
		go(1, 0)
		check(id + " dashes on the first frame", f.state == "dash", f.state)
		go(1, 0, 0, 45)
		check(id + " reaches run speed", f.state == "run" and near(f.vx, a.run_speed), [f.state, f.vx, f.x])
		var tops := []
		for held in [1, int(a.short_hop_window_frames) - 1, 60]:
			play_as(id)
			go(0, 0, J, held)
			var top := 0.0
			for i in 80:
				go(0, 0, J if held == 60 and i < 20 else 0)
				top = maxf(top, f.y)
			tops.append(top)
		# The held jump lands on the platform above, so measure it in open air instead.
		var full: float = apex_as(id, 60)
		check(id + " short hop is the same all through the window", near(tops[0], tops[1]) and tops[0] < 27.0, tops)
		check(id + " full hop reaches a platform", full > 27.0, full)
		play_as(id)
		air(74.0, -2.0)
		f.facing = 1
		for i in 40:
			if f.ledge < 0:
				go()
		check(id + " grabs a ledge behind them", f.ledge >= 0 and f.facing == -1, [f.state, f.x, f.y])
		play_as(id)
		air(30, 80, 0.0, 0.0)
		go(0, 0, 0, 3)
		go(0, -1)
		check(id + " fast falls", near(f.vy, -a.fast_fall_speed), f.vy)


## Jump height from the middle of the stage, under no platform but the top one.
func apex_as(id: String, held: int) -> float:
	play_as(id)
	f.x = 20.0
	var top := 0.0
	for i in 90:
		go(0, 0, J if i < held else 0)
		top = maxf(top, f.y)
	return top


func test_animation_table() -> void:
	var missing := []
	for s in w.data.states:
		if not w.data.animations.has(s):
			missing.append(s)
	check("every state has an animation", missing.is_empty(), missing)
	for id in ROSTER:
		var model: Node = load("res://models/%s.glb" % id).instantiate()
		var player: AnimationPlayer = model.find_children("*", "AnimationPlayer")[0]
		var absent := []
		for s in w.data.states:
			var rule: Dictionary = w.data.animations[s]
			# Only a fighter who can grab ever catches or holds anyone.
			if w.data.states[s].get("hold", false) and not GameData.load_character(id).moves.has("grab"):
				continue
			if rule.clip.begins_with("carry") and not GameData.load_character(id).moves.fthrow.has("lift"):
				continue
			var clips := [rule.get("then", rule.clip), "fast_fall", "teeter"]
			if rule.clip == "thrown":
				clips = ["thrown_f", "thrown_b", "thrown_u", "thrown_d"]
			elif rule.clip == "move":
				var moves: Dictionary = GameData.load_character(id).moves
				for m in moves:
					clips.append(moves[m].get("clip", m))
					clips.append(moves[m].get("air_clip", clips[-1]))
			else:
				clips.append(rule.clip)
			clips.erase("move")
			for clip in clips:
				if not player.has_animation(clip):
					absent.append(clip)
		check(id + "'s model has every clip", absent.is_empty(), absent)
		model.free()



## The models have to be drawn on every frame of the simulation. Imported at 30 a second, Godot
## would guess every other one, and fast swings would be drawn away from their hitboxes.
func test_animations_are_imported_at_60() -> void:
	for id in w.data.settings.roster:
		var how := ConfigFile.new()
		how.load("res://models/%s.glb.import" % id)
		check("%s is imported at 60 frames a second" % id, how.get_value("params", "animation/fps", 0) == 60, how.get_value("params", "animation/fps", 0))
