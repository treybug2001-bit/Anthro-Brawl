extends RefCounted
## One character: state machine, movement physics and stage collision.
## Position is the feet, y up, in game units. Speeds are units per frame.
## The state table (durations, interrupts, transitions) is data/states.json.

const Reader := preload("res://sim/pad_reader.gd")
const Pose := preload("res://sim/pose.gd")
const Combat := preload("res://sim/combat.gd")
const Specials := preload("res://sim/specials.gd")
const EPS := 0.0001
const HISTORY := 14
## A standing foot's body point is this high, so a held body may come as low.
const FOOT_REST := 0.7

var world
var index: int
var character: Dictionary
## Live character values and shared rules, looked up by name every frame, so
## edits made while playing apply at once.
var a: Dictionary
var c: Dictionary
var pad = Reader.new()
## Everything about special moves that goes beyond a list of hitboxes.
var special = Specials.new(self)

var state := "fall"
var state_frame := 0
## Counts every state change, including into the same state.
var state_count := 0
var x := 0.0
var y := 0.0
var prev_x := 0.0
var prev_y := 0.0
var vx := 0.0
var vy := 0.0
var facing := 1
var grounded := false
var surface := -1
var jumps_used := 0
var fast_falling := false
var at_edge := false

var jump_from_stick := false
var short_hop := false
## True while airborne but still inside the short hop window. See _decide_hop().
var hop_undecided := false
var frames_since_jump := 0
var takeoff_y := 0.0
## Set on the frame a jump starts. That frame moves at full jump speed.
var _taking_off := false
## Jump and attack were pressed together: a short hop, with an aerial as it leaves the ground.
var hop_attack := false
var _hop_stick := Vector2.ZERO
## Reverse aerial rush: the speed a dash or run had before it was turned around,
## and the speed the coming jump keeps while facing the other way.
var _speed_before_turn := 0.0
var rush_speed := 0.0
var drop_surface := -1
var ledge := -1
var ledge_cooldown := 0
var invincible := 0

var percent := 0.0
## Only for a boss (the "boss" record in his character file): all the damage he can take, or 0 for everybody else. As long as
## he has some left, blows hurt him but never move him, until enough of them in a short time have staggered him.
var health := 0.0
var stagger := 0.0
## Frames left in which he has lost his balance, and can be launched, grabbed and thrown like anybody.
var open_left := 0
## He has lost half his health, and is beside himself about it.
var enraged := false
## Launch velocity. It adds to vx and vy, and fades on its own.
var kx := 0.0
var ky := 0.0
var hitlag := 0
var hitstun := 0
var hitstun_total := 0
## Where the last hit sent him, in degrees: 90 is up. His body bends with it.
var struck_angle := 0.0
## {knockback, angle, side} between the hit and the end of its hitlag.
var pending_launch: Dictionary = {}
var _launched_now := false
## Frames a chain still hauls the fighter along. No gravity and no fading until it lets go.
var _reeled := 0
var _reel_hop := 0.0
## Names of the moves behind the last 9 hits landed, newest first.
var stale: Array = []
## Above zero, replaces the character's weight. Set by the training panel.
var weight_override := 0.0
## Hit downward by a move that lets a jump cut the fall short.
var meteor := false

## The attack in progress, from data/moves.
var move_id := ""
var move: Dictionary = {}
var charge := 0
var _charge_held := false
## {hit group: [fighters it has hit]}
var hit_targets: Dictionary = {}
var _chosen_move := ""
var _chosen_facing := 1
## Staling is set when the move starts, and one use fills one slot of the queue,
## so the later hits of a multi-hit move do not weaken themselves.
var _move_stale := 1.0
var _stale_noted := false
## Length of the current landing lag from an aerial.
var landing_lag := 0
## Down on the stick during the freeze of a landed aerial becomes a fast fall.
## The down that chose a down air does not count until it is let go.
var _down_spent := false
var _hitfall := false
## Smash DI: the last stick push that counted, or zero once the stick has come back.
var _sdi_from := Vector2.ZERO
## How far those pushes have bent the coming launch, in radians.
var _sdi_bend := 0.0
## Distance SDI and ASDI have moved the fighter in this freeze. It has a limit.
var sdi_moved := 0.0
## For the readout: SDI inputs since the last hit, and how far the launch was turned in all.
var sdi_count := 0
var di_turn := 0.0

## Drains while the shield is up and with every blocked hit. The shield shrinks along with it.
var shield_hp := 0.0
## How far the stick has pushed the shield off its middle, in game units.
var shield_tilt := Vector2.ZERO
var shield_stun := 0
## What was pressed while a blocked hit still held him: "", "grab", "jump" or "roll", and the way to roll. The last of
## them counts, and it is done on the first frame he is free, so nobody has to hit that frame.
var shield_wish := ""
var shield_wish_way := 0
## Holding it up costs nothing. For the training dummy.
var shield_lasts := false
var dizzy_left := 0.0

## The fighter this one is holding, or being held by, as an index. -1 for nobody.
var holding := -1
var held_by := -1
## Frames until a held fighter breaks free. Every button or stick push takes some off.
var hold_left := 0
var mashes := 0
## Frames since the grab was pressed, so a stick held since before it does not pick a throw.
var _grab_age := 0
var _held_from := Vector2.ZERO
## Where and in which pose a throw let go, until the freeze is over. The view keeps showing it.
var thrown_from := {}

## Frames left in which touching a surface is teched, and until another press may count.
var tech_left := 0
var tech_lock := 0
## The training dummy techs without a press. The way is -1, 0 or 1, left to right.
var tech_sure := false
var tech_plan := 0
## Frames since this fighter could first act or tech after the last hit. 0 means not yet.
var open_frames := 999
## What a chain has done to this fighter in this combo: 1 it pulled them in, which it does only once, 2 it hit them
## once more after that. From then on it passes through them until they have been free for a while, or it would never end.
var chained := 0
## Readout only: how the last tech went. {where, ok, before, late, locked}
var tech_note := {}
## Frames since this fighter was last hit, on the body or the shield, and who did it.
var hit_age := 999
var hit_by := -1

## Shapes for this frame, in game units. hurtboxes: [{from, to, radius, state}],
## hitboxes: [{box, from, to}], where from is last frame's place, so a fast
## hitbox cannot skip over a target.
var pose = Pose.new(self)
var hurtboxes: Array = []
var hitboxes: Array = []
var _hitbox_trail: Dictionary = {}

## Could the player have acted this frame? Used for frame advantage and combos.
var free := false
var frames_free := 999

## Match play: where he comes back after a knockout.
var _revive_at := Vector2.ZERO

## Options of this player alone, instead of those in the settings: {"tap_jump", "input_buffer_frames"}
var habits: Dictionary = {}

## Debug only: recent [state, frames spent] pairs, and any broken rules.
var history: Array = []
var errors: Array = []


func _init(w, i: int, char_data: Dictionary) -> void:
	world = w
	index = i
	character = char_data
	a = char_data.flat
	c = w.data.common


func respawn() -> void:
	if holding >= 0:
		_let_go()
	let_go_of_ledge()
	var spawns: Array = world.data.stage.spawns
	var s: Array = spawns[index % spawns.size()]
	x = s[0]
	y = s[1]
	prev_x = x
	prev_y = y
	facing = int(s[2])
	vx = 0.0
	vy = 0.0
	grounded = false
	surface = -1
	jumps_used = 1
	fast_falling = false
	drop_surface = -1
	hop_undecided = false
	ledge_cooldown = 0
	invincible = 0
	percent = 0.0
	stagger = 0.0
	open_left = 0
	enraged = false
	kx = 0.0
	ky = 0.0
	hitlag = 0
	hitstun = 0
	pending_launch = {}
	_reeled = 0
	meteor = false
	_sdi_from = Vector2.ZERO
	_sdi_bend = 0.0
	sdi_moved = 0.0
	_hitfall = false
	stale.clear()
	thrown_from = {}
	special.reset()
	shield_hp = c.shield_max
	shield_tilt = Vector2.ZERO
	hit_age = 999
	hit_by = -1
	frames_free = 999
	open_frames = 999
	tech_left = 0
	tech_lock = 0
	tech_note = {}
	_set_state("fall", 0)


## Who gets the credit if he is knocked out now, or -1 if it is his own doing.
func owed_to() -> int:
	if held_by >= 0:
		return held_by
	return hit_by if hit_age <= int(c.match_credit_frames) else -1


## Knocked out in a match: out of sight and out of reach, until the match brings him back over this spot.
func leave_play(spot: Vector2) -> void:
	if holding >= 0:
		# Down there, not where he comes back.
		_let_go()
	_revive_at = spot
	x = spot.x
	y = spot.y + c.revive_drop
	prev_x = x
	prev_y = y
	facing = 1 if x < 0.0 else -1
	jumps_used = 0
	_set_state("gone", 0)


# --- Frame ------------------------------------------------------------------

func step(p) -> void:
	prev_x = x
	prev_y = y
	_ride()
	pad.update(p, c)
	free = false
	if pad.y >= 0.0:
		_down_spent = false
	hit_age = mini(hit_age + 1, 999)
	_grab_age = mini(_grab_age + 1, 999)
	_mash()
	special.listen()
	_listen_in_shield()
	if hitlag > 0:
		if not pending_launch.is_empty():
			_watch_for_tech()
		_wait_in_hitlag()
		return
	tech_left = maxi(tech_left - 1, 0)
	tech_lock = maxi(tech_lock - 1, 0)
	_watch_for_tech()
	if invincible > 0:
		invincible -= 1
	if ledge_cooldown > 0:
		ledge_cooldown -= 1

	state_frame += 1
	_hold_charge()
	special.hold()
	_finish_state()
	_run_interrupts()
	special.run()
	_run_shield()
	frames_free = mini(frames_free + 1, 999) if free else 0
	if free or open_frames > 0:
		open_frames = mini(open_frames + 1, 999)
		if open_frames >= int(c.chain_rest_frames):
			chained = 0
	if health > 0.0:
		_keep_balance()
	_fade_launch()
	_run_physics()
	_decide_hop()
	_taking_off = false
	_move()
	if not grounded and ledge < 0:
		_try_ledge_grab()


func info() -> Dictionary:
	return world.data.states[state]


## An option that changes what a press does. Online each player brings his own.
func habit(key: String) -> Variant:
	return habits.get(key, world.data.settings[key])


## A table value is a number, or the name of a move, character or common value.
func value(v) -> float:
	if v is String:
		match v:
			"move":
				return move.frames
			"iasa":
				return move.iasa
			"shield_stun":
				return shield_stun
			"dizzy":
				return dizzy_left
			"attack_landing":
				return landing_lag
			"special_landing":
				return special.helpless_lag if special.helpless_lag > 0 else c.airdodge_landing_frames
			"jump_cancel_frame":
				return move.get("jump_cancel_frame", move.iasa)
			"carry_ready":
				return lift().ready_frame
			"carry_squat":
				return lift().squat_frames
			"carry_land":
				return lift().land_frames
			"carry_speed":
				return lift().walk_speed
		return a[v] if a.has(v) else c[v]
	return v


func duration() -> int:
	return int(value(info().duration))


func is_intangible() -> bool:
	if invincible > 0:
		return true
	if info().has("intangible"):
		var r: Array = info().intangible
		return state_frame >= int(value(r[0])) and state_frame <= int(value(r[1]))
	return move.get("hurtboxes", []).any(func(h):
		return h.state == "intangible" and not h.has("parts") and state_frame >= h.active[0] and state_frame <= h.active[1])


# --- State machine ----------------------------------------------------------

func _set_state(next: String, start_frame: int) -> void:
	history.append([label(), maxi(state_frame - 1 if start_frame == 1 else state_frame, 0)])
	if history.size() > HISTORY:
		history.pop_front()
	state = next
	state_frame = start_frame
	state_count += 1
	if next != "shield" and next != "shield_stun":
		shield_wish = ""
	if not info().get("move", false):
		_drop_move()
	if holding >= 0 and not info().get("hold", false):
		_let_go()
	if held_by >= 0 and not info().get("held", false):
		var holder = world.fighters[held_by]
		holder.holding = -1
		held_by = -1
		# Taken out of their hands. A throw goes on to its end by itself.
		if holder.info().get("hold", false) and not holder.info().get("throw", false):
			holder.change_state("grab_release" if holder.grounded else "fall", 0)
	if next != "jumpsquat" and next != "jump":
		hop_attack = false
		rush_speed = 0.0


## The state's name, or the move's while attacking.
func label() -> String:
	return move_id if move_id != "" else state


## start_frame is 1 when the new state acts this same frame, and 0 when it was
## entered by collision at the end of a frame and first acts on the next one.
func change_state(next: String, start_frame := 1) -> void:
	if not next in info().to and not world.data.states[next].get("forced", false):
		errors.append("frame %d: %s -> %s is not allowed" % [world.frame, state, next])
		push_error(errors[-1])
		return
	var from := state
	_set_state(next, start_frame)
	_enter(next, from)


func _finish_state() -> void:
	if info().get("stun", false):
		if hitstun > 0:
			hitstun -= 1
		else:
			change_state(info().next)
		return
	var d := duration()
	if d <= 0 or state_frame <= d:
		if state == "jumpsquat":
			frames_since_jump += 1
			_watch_for_short_hop()
		return
	var next: String = info().next
	if move.has("then") and not grounded:
		next = move.then
		special.helpless_lag = move.helpless_landing_frames
	if info().has("next_if"):
		var alt := _check(info().next_if)
		if alt != "":
			next = alt
	change_state(next)


func _run_interrupts() -> void:
	for rule in info().interrupts:
		if state_frame < int(value(rule[1])):
			continue
		if rule[0] == "meteor_cancel" and not can_meteor_cancel():
			continue
		if rule[0] == "hop_attack" and not _can_hop_attack():
			continue
		free = true
		var target := _check(rule[0])
		if target != "":
			change_state(target)
			return


## Returns the state this input leads to, or "" if its condition is not met.
func _check(rule: String) -> String:
	var fwd: float = pad.x * facing
	match rule:
		"attack":
			return "attack" if _choose_attack() else ""
		"hop_attack":
			pad.take_both()
			hop_attack = true
			jump_from_stick = false
			_hop_stick = Vector2(pad.x, pad.y)
			if state != "jumpsquat":
				_plan_rush()
				return "jumpsquat"
			short_hop = true
		"grab":
			return "attack" if _choose_grab() else ""
		"early_grab":
			# Stick and button together mean a grab that way, even if the stick was a moment sooner.
			return "attack" if state_frame <= int(c.roll_grab_frames) and _choose_grab() else ""
		"roll":
			var way := _roll_way()
			if way != 0:
				shield_wish = ""
				pad.c_age = Reader.NEVER
				pad.x_timer = Reader.NEVER
				return "roll_forward" if way == facing else "roll_back"
		"throw":
			return "throw" if _choose_throw() else ""
		"pummel":
			var pressed: bool = mini(pad.attack_age, pad.grab_age) <= _buffer()
			return "pummel" if pressed and _choose("pummel") else ""
		"carry_throw":
			return "throw" if _choose_carry_throw() else ""
		"air_carry_throw":
			return "carry_throw" if _choose_carry_throw() else ""
		"carry_jump":
			return "carry_squat" if _take_jump() else ""
		"carry_walk":
			return "carry_walk" if pad.x != 0.0 else ""
		"carry_stop":
			return "carry" if pad.x == 0.0 else ""
		"special":
			return "attack" if _choose_special() else ""
		"air_special":
			return "air_attack" if _choose_special() else ""
		"air_attack":
			return "air_attack" if _choose_air_attack() else ""
		"meteor_cancel":
			if _take_jump():
				kx = 0.0
				ky = 0.0
				hitstun = 0
				meteor = false
				return "air_jump"
		"wiggle":
			# After a tech press, the stick picks the way to roll instead.
			return "fall" if pad.smash_x(c) and tech_left == 0 else ""
		"getup_attack":
			var pressed: bool = mini(pad.attack_age, pad.c_age) <= _buffer()
			return "getup_attack" if pressed and _choose("getup_attack") else ""
		"getup_roll":
			if absf(pad.x) >= c.getup_stick:
				return "getup_forward" if fwd > 0.0 else "getup_back"
		"getup":
			var pressed: bool = mini(pad.jump_age, mini(pad.shield_age, pad.attack_age)) <= _buffer()
			return "getup" if pressed or pad.y >= c.getup_stick else ""
		"jump":
			if _take_jump():
				hop_attack = false
				_plan_rush()
				return "jumpsquat"
		"air_jump":
			if jumps_used < int(a.max_jumps) and _take_jump():
				return "air_jump"
		"air_dodge":
			if pad.shield_age <= _buffer():
				pad.shield_age = Reader.NEVER
				return "air_dodge"
		"apex":
			return "fall" if vy <= 0.0 else ""
		"step_off":
			return "fall" if absf(pad.x) >= c.step_off_stick or pad.y <= -c.step_off_stick else ""
		"shield":
			if pad.shield_held():
				pad.shield_age = Reader.NEVER
				return "shield_on"
		"shield_release":
			return "" if pad.shield_held() else "shield_off"
		"dash":
			return "dash" if pad.smash_x(c) else ""
		"dash_reverse":
			return "dash" if pad.smash_x(c) and fwd < 0.0 else ""
		"run":
			return "run" if fwd >= c.run_x else ""
		"run_on":
			# Still fast enough to simply go on.
			return "run" if fwd >= c.run_x and vx * facing >= a.dash_speed * c.run_on_share else ""
		"dash_stop":
			return "skid" if pad.x == 0.0 else ""
		"skid":
			return "skid" if fwd < c.run_x else ""
		"skid_turn":
			# Once he has almost stopped there is nothing left to skid with, and he just dashes the other way.
			var fast: bool = state == "run" or vx * facing >= a.run_speed * c.skid_turn_share
			return "skid_turn" if fwd <= -c.run_x and fast else ""
		"skid_turn_stop":
			return "skid" if pad.x == 0.0 else ""
		"turn":
			return "turn" if fwd < 0.0 else ""
		"walk":
			return "walk" if fwd > 0.0 else ""
		"walk_stop":
			return "wait" if pad.x == 0.0 else ""
		"squat":
			return "squat" if pad.y <= -c.crouch_y else ""
		"crouch_release":
			return "squat_rise" if pad.y > -c.crouch_y else ""
		"platform_drop":
			# From a crouch, the flick may have happened as the crouch began.
			var window: int = c.drop_window_frames
			if state == "squat":
				window += state_frame
			if _on_platform() and pad.flick_down(c.drop_y, window):
				return "platform_drop"
		"shield_drop":
			if _on_platform() and pad.flick_down(c.drop_y, c.drop_window_frames):
				return "platform_drop"
		"ledge_jump":
			return "ledge_jump" if _take_jump() else ""
		"ledge_attack":
			var pressed: bool = mini(pad.attack_age, pad.c_age) <= _buffer()
			return "ledge_attack" if pressed and _choose(_ledge_attack()) else ""
		"ledge_roll":
			if pad.shield_age <= _buffer():
				pad.shield_age = Reader.NEVER
				return "ledge_roll"
		"ledge_release":
			if _fresh_ledge_tilt(pad.x_timer) and fwd <= -c.ledge_option:
				return "fall"
			if _fresh_ledge_tilt(pad.y_timer) and pad.y <= -c.ledge_option:
				return "fall"
		"ledge_climb":
			if _fresh_ledge_tilt(pad.x_timer) and fwd >= c.ledge_option:
				return "ledge_climb"
		_:
			assert(false, "Unknown interrupt rule: " + rule)
	return ""


func _buffer() -> int:
	return int(habit("input_buffer_frames"))


func _take_jump() -> bool:
	if pad.jump_age <= _buffer():
		pad.jump_age = Reader.NEVER
		jump_from_stick = false
		return true
	if habit("tap_jump") and pad.flick_up(c):
		pad.y_timer = Reader.NEVER
		jump_from_stick = true
		return true
	return false


## Attack first and jump a moment later counts too, so an attack that has only
## just started, and has not hit, still gives way.
func _can_hop_attack() -> bool:
	if pad.both_age > _buffer():
		return false
	if state == "jumpsquat":
		# Up flicked after the jump began asks for an up smash instead.
		return not (pad.y >= c.smash_attack_y and pad.y_timer <= state_frame - 2)
	if state == "attack" and state_frame < int(value("jump_cancel_frame")):
		return not move.has("jump_cancel_frame") and hit_targets.is_empty() and state_frame <= int(c.hop_attack_window_frames) + 1
	return true


## Reverse aerial rush: a jump soon after flicking back out of a dash or run
## faces the new way, but keeps going the old way at full speed.
func _plan_rush() -> void:
	var soon: bool = (state == "skid_turn" and state_frame <= int(c.rush_run_frames)) \
		or (state == "dash" and state_frame <= int(c.rush_dash_frames))
	rush_speed = _speed_before_turn if soon else 0.0


func _on_platform() -> bool:
	return grounded and world.surfaces[surface].platform


## A stick already held when the ledge was caught does nothing until it moves.
func _fresh_ledge_tilt(timer: int) -> bool:
	return timer < state_frame


func _jump_still_held() -> bool:
	return pad.y >= c.tap_jump_y if jump_from_stick else pad.jump_held()


func _watch_for_short_hop() -> void:
	if not _jump_still_held():
		short_hop = true


## The short hop window can be longer than jumpsquat. Until it closes, the jump
## follows the short hop path, so letting go anywhere inside it gives exactly
## the same short hop. If jump is still held when it closes, the speed rises to
## whatever still reaches the normal full hop height.
## A window no longer than jumpsquat gives the strict Melee rule.
## An aerial does not end the wait, so rising with an attack still picks the hop.
func _decide_hop() -> void:
	if not hop_undecided:
		return
	if state != "jump" and state != "air_attack":
		hop_undecided = false
		return
	if _taking_off:
		return
	frames_since_jump += 1
	_watch_for_short_hop()
	if short_hop:
		hop_undecided = false
	elif frames_since_jump >= int(a.short_hop_window_frames):
		hop_undecided = false
		if a.gravity <= 0.0:
			vy = a.full_hop_speed
			return
		vy = _speed_to_rise(_rise_from(a.full_hop_speed) - (y - takeoff_y))


## Height gained by a jump that starts at speed v.
func _rise_from(v: float) -> float:
	var total := 0.0
	while v > 0.0 and a.gravity > 0.0:
		total += v
		v -= a.gravity
	return total


## Starting speed whose frame by frame climb adds up to exactly this height.
func _speed_to_rise(height: float) -> float:
	for n in range(1, 300):
		var v: float = (height + a.gravity * n * (n - 1) * 0.5) / n
		if v <= n * a.gravity:
			return maxf(v, 0.0)
	return a.full_hop_speed


func _enter(next: String, from: String) -> void:
	if from == "revive":
		# Leaving the pad is like leaving the ground: the jump in the air is still his.
		invincible = int(c.revive_safe_frames)
		jumps_used = 0 if next == "air_jump" else 1
	match next:
		"attack", "air_attack", "pummel", "throw", "air_throw", "carry_throw", "getup_attack", "ledge_attack":
			_start_move()
		"shield":
			# The wish becomes a press of this very frame. A roll is looked up in _roll_way().
			if shield_wish == "grab":
				pad.grab_age = 0
			elif shield_wish == "jump":
				pad.jump_age = 0
			if shield_wish != "roll":
				shield_wish = ""
		"carry_jump":
			_taking_off = true
			_leave_ground()
			vy = lift().jump_speed
			vx = clampf(vx + pad.x * lift().jump_stick_speed, -a.air_speed, a.air_speed)
		"dash":
			facing = signi(pad.raw.sx)
			_speed_before_turn = vx if from == "dash" and vx * facing < 0.0 else 0.0
			pad.x_timer = Reader.NEVER
			vx = facing * a.dash_speed
		"skid_turn":
			_speed_before_turn = vx if vx * facing > 0.0 else 0.0
		"jumpsquat":
			short_hop = hop_attack
			if rush_speed != 0.0:
				facing = -1 if rush_speed > 0.0 else 1
				vx = rush_speed
				_hop_stick = Vector2.ZERO
			hop_undecided = false
			frames_since_jump = 1
			_watch_for_short_hop()
		"jump":
			_taking_off = true
			if from == "jumpsquat":
				takeoff_y = y
				_leave_ground()
				frames_since_jump += 1
				if frames_since_jump <= int(a.short_hop_window_frames):
					_watch_for_short_hop()
					hop_undecided = not short_hop and frames_since_jump < int(a.short_hop_window_frames)
				vy = a.short_hop_speed if short_hop or hop_undecided else a.full_hop_speed
				# A reverse rush jumps as if the stick were still held the way it is going.
				var push: float = pad.x if rush_speed == 0.0 else signf(rush_speed)
				vx = clampf(vx * a.jump_momentum_mult + push * a.jump_stick_speed, -a.jump_max_x_speed, a.jump_max_x_speed)
			elif from == "wall_tech_jump":
				hop_undecided = false
				vy = a.air_jump_speed * c.wall_jump_mult
				vx = facing * c.wall_jump_x_speed
				invincible = int(c.wall_jump_safe_frames)
			else:
				var l: Dictionary = world.ledges[ledge]
				x = l.x + l.side * 0.1
				y = l.y
				let_go_of_ledge()
				vy = a.ledge_jump_speed
				vx = -l.side * a.ledge_jump_x_speed
		"air_jump":
			jumps_used += 1
			_taking_off = true
			fast_falling = false
			vy = a.air_jump_speed
			vx = pad.x * a.air_jump_stick_speed
		"air_dodge":
			fast_falling = false
			special.helpless_lag = 0
			var l := sqrt(pad.x * pad.x + pad.y * pad.y)
			vx = pad.x / l * c.airdodge_speed if l > 0.0 else 0.0
			vy = pad.y / l * c.airdodge_speed if l > 0.0 else 0.0
		"platform_drop":
			pad.y_timer = Reader.NEVER
			drop_surface = surface
			_leave_ground()
			vy = -c.drop_fall_speed
		"fall":
			if from == "ledge_hang":
				pad.y_timer = Reader.NEVER
				let_go_of_ledge()
				vx = 0.0
				vy = 0.0
		"wait":
			if from == "ledge_climb" or from == "ledge_roll":
				var l: Dictionary = world.ledges[ledge]
				let_go_of_ledge()
				_stand_on(l.surface)


# --- Physics ----------------------------------------------------------------

func _run_physics() -> void:
	if info().has("flip_frame") and state_frame == int(value(info().flip_frame)):
		facing = -facing
	match info().physics:
		"friction":
			_apply_traction()
		"walk":
			_ground_accel(pad.x * a.walk_speed, a.walk_accel)
		"carry_walk":
			_walk_with_load()
		"dash":
			_dash_physics()
		"run":
			_ground_accel(pad.x * a.run_speed, absf(pad.x) * a.run_accel_stick + a.run_accel_base)
		"skid":
			vx = move_toward(vx, 0.0, a.skid_brake)
		"skid_turn":
			if absf(pad.x) >= c.run_x:
				vx = move_toward(vx, pad.x * a.run_speed, a.skid_turn_accel)
			else:
				vx = move_toward(vx, 0.0, a.skid_brake)
		"attack":
			if not special.steer():
				_apply_traction(move.get("traction_mult", 1.0))
		"air_attack":
			if special.steer():
				pass
			elif move.has("stall_frames"):
				_stall()
			else:
				_fall_and_drift()
		"held":
			if state != "thrown":
				hold_left -= 1
		"ballistic":
			vy = maxf(vy - a.gravity, -a.fall_speed) if _reeled == 0 else 0.0
		"air":
			_fall_and_drift()
		"air_dodge":
			if state_frame > int(c.airdodge_decay_frames):
				_fall_and_drift()
			elif state_frame > 1:
				vx *= c.airdodge_decay
				vy *= c.airdodge_decay
		"roll":
			vx = info().roll * facing * (_roll_distance(state_frame) - _roll_distance(state_frame - 1))
		"cling":
			if state_frame > int(c.wall_tech_hold_frames):
				_fall_and_drift()
			else:
				vx = 0.0
				vy = 0.0
		"revive":
			# Rides his pad down, slower and slower, until it hangs still.
			var left := 1.0 - minf(state_frame / float(c.revive_drop_frames), 1.0)
			x = _revive_at.x
			y = _revive_at.y + c.revive_drop * left * left
			vx = 0.0
			vy = 0.0
		"ledge":
			_hang()
		"ledge_climb":
			_move_onto_stage(a.ledge_climb_x, duration())
		"ledge_roll":
			_move_onto_stage(a.ledge_roll_x, duration())
		"ledge_attack":
			_move_onto_stage(move.climb.x, move.climb.frames)
			if state_frame >= move.climb.frames:
				# Up. The attack goes on from here on his feet.
				var l: Dictionary = world.ledges[ledge]
				let_go_of_ledge()
				_stand_on(l.surface)
				_set_state("ledge_strike", state_frame)
		"ledge_jump":
			var l: Dictionary = world.ledges[ledge]
			y = l.y - a.ledge_hang_y * (1.0 - float(state_frame) / duration())
			vx = 0.0
			vy = 0.0


## How far a roll has come after this many frames. It is over a little before the state is.
func _roll_distance(frames: int) -> float:
	return a[info().distance] * smoothstep(0.0, 0.8, float(frames) / duration())


func _apply_traction(mult := 1.0) -> void:
	var t: float = a.traction * mult
	if absf(vx) > a.walk_speed:
		t *= c.over_walk_traction_mult
	vx = move_toward(vx, 0.0, t)


## Speeds up toward target, or slides down to it on traction if already faster.
func _ground_accel(target: float, accel: float) -> void:
	if vx * target > 0.0 and absf(vx) > absf(target):
		vx = move_toward(vx, target, a.traction)
	else:
		vx = move_toward(vx, target, accel)


## Pulling back slowly enough not to count as a smash keeps the dash going and
## pushes the character backward while still facing forward: a moonwalk.
func _dash_physics() -> void:
	if state_frame == 1:
		return
	if pad.x == 0.0:
		_apply_traction()
	elif pad.x * facing > 0.0:
		_ground_accel(pad.x * a.run_speed, absf(pad.x) * a.run_accel_stick + a.run_accel_base)
	else:
		vx = move_toward(vx, pad.x * a.dash_back_speed, a.dash_back_accel)


func _fall_and_drift() -> void:
	# The takeoff frame uses the full jump speed. Gravity starts on the next.
	var takeoff: bool = _taking_off and vy > 0.0
	if info().get("fast_fall", false) and not fast_falling and vy <= 0.0 \
			and pad.flick_down(c.fast_fall_y, c.fast_fall_window_frames):
		pad.y_timer = Reader.NEVER
		fast_falling = true
	if fast_falling:
		vy = -a.fast_fall_speed
	elif not takeoff:
		vy = maxf(vy - a.gravity, -a.fall_speed)
	if takeoff:
		return
	var target: float = pad.x * a.air_speed
	if pad.x == 0.0 or (vx * target > 0.0 and absf(vx) > absf(target)):
		vx = move_toward(vx, target, a.air_friction)
	else:
		vx = move_toward(vx, target, absf(pad.x) * a.air_accel_stick + a.air_accel_base)


# --- Movement and collision -------------------------------------------------

func _move() -> void:
	at_edge = false
	if ledge >= 0 or info().get("held", false) or info().get("out_of_play", false):
		return
	if grounded:
		_move_on_ground()
	else:
		_move_in_air()


## A moving platform takes along whoever stands on it, also while he is frozen, and whoever he holds.
func _ride() -> void:
	var on = self if held_by < 0 else world.fighters[held_by]
	if not on.grounded or on.surface < 0:
		return
	var s: Dictionary = world.surfaces[on.surface]
	if not s.has("route"):
		return
	if on == self:
		x = clampf(x + s.dx, s.left, s.right)
		y = s.y
	else:
		x += s.dx
		y += s.dy


func _move_on_ground() -> void:
	x += vx + kx
	if _stand_off_walls():
		vx = 0.0
		kx = 0.0
		at_edge = true
	var s: Dictionary = world.surfaces[surface]
	if x >= s.left and x <= s.right:
		return
	# A blocked hit pushes a shielding fighter right over the edge. Their own slide stops there.
	var pushed: bool = info().get("slip", false) and (kx > 0.0 if x > s.right else kx < 0.0)
	if info().edge == "stop" and not pushed:
		x = clampf(x, s.left, s.right)
		vx = 0.0
		kx = 0.0
		at_edge = true
	else:
		_leave_ground()
		vy = 0.0
		change_state(info().get("edge_to", "fall"), 0)


## Something solid may stand on the floor he is on, like the side of a ring. He stops there, and whoever he holds out
## in front of him pushes him back. True if it stopped him.
func _stand_off_walls() -> bool:
	var stopped := false
	for s in world.solids:
		var w := _width_against(s, y)
		if w < 0.0:
			continue
		var side := -1.0 if x < (s.left + s.right) * 0.5 else 1.0
		var face: float = s.left if side < 0.0 else s.right
		if (x - face) * side < w:
			x = face + w * side
			stopped = true
		if holding >= 0 and lift().is_empty():
			var q = world.fighters[holding]
			var in_it: float = q._width_against(s, y) - (q.x - face) * side
			if in_it > 0.0:
				x += minf(in_it, 2.0) * side
	return stopped


func _leave_ground() -> void:
	grounded = false
	surface = -1
	jumps_used = 1
	fast_falling = false
	special.leave_ground()


## An attack that began on the ground goes on in the air.
func take_off() -> void:
	_leave_ground()
	_set_state("air_attack", state_frame)


func _stand_on(i: int) -> void:
	grounded = true
	surface = i
	y = world.surfaces[i].y
	vy = 0.0
	ky = 0.0
	jumps_used = 0
	fast_falling = false
	drop_surface = -1
	if _reeled > 0:
		# Dragged onto the floor: the chain lets go here.
		_reeled = 0
		kx *= 0.1
	special.touch_down()


func _move_in_air() -> void:
	var nx := x + vx + kx
	var ny := y + vy + ky
	if vy + ky <= world.lift:
		var hit := _find_landing(nx, ny)
		if hit >= 0:
			var s: Dictionary = world.surfaces[hit]
			x = clampf(nx, s.left, s.right)
			_stand_on(hit)
			if special.crash():
				pass
			elif special.lands_running():
				_set_state("attack", state_frame)
			elif info().has("lands_on"):
				# A throw begun in the air goes on over the floor.
				_set_state(info().lands_on, state_frame)
			elif state == "air_attack":
				_land_aerial()
			elif info().get("tech", false):
				_tumble_onto_floor()
			else:
				change_state(info().landing, 0)
			return
	var touched := ""
	for s in world.solids:
		var h: float = a.ecb_height
		if x > s.left and x < s.right and y + h <= s.bottom + EPS and ny + h > s.bottom:
			ny = s.bottom - h
			touched = "ceiling"
			vy = minf(vy, 0.0)
			ky = _rebound(ky) if ky > 0.0 else ky
			hop_undecided = false
		var w := _width_against(s, ny)
		if w >= 0.0 and nx + w > s.left and nx - w < s.right:
			var toward := 1.0 if x < (s.left + s.right) * 0.5 else -1.0
			nx = s.left - w if toward > 0.0 else s.right + w
			if (vx + kx) * toward > 0.0:
				touched = "left wall" if toward < 0.0 else "right wall"
			vx = 0.0
			kx = _rebound(kx) if kx * toward > 0.0 else kx
	x = nx
	y = ny
	if touched != "" and info().get("tech", false):
		_tumble_into(touched)
	if drop_surface >= 0 and y < world.surfaces[drop_surface].y:
		drop_surface = -1


## Highest surface the feet cross while moving down from one spot to the next, or -1. A platform may also
## come up to meet them, so the way is measured as it looks from there. `ahead` is for looking into the future.
func _find_landing(nx: float, ny: float, from_x := x, from_y := y, ahead := 0) -> int:
	var best := -1
	var highest := -INF
	var pass_through: bool = _reeled > 0 or (info().get("fall_through", false) and pad.y <= -c.fall_through_y)
	for i in world.surfaces.size():
		var s: Dictionary = world.surfaces[i]
		if i == drop_surface or (s.platform and pass_through):
			continue
		if ahead > 0:
			s = world.surface_at(i, ahead)
		var fx: float = from_x + s.dx
		var fy: float = from_y + s.dy
		if fy < s.y - EPS or ny > s.y or ny > fy:
			continue
		var t: float = clampf((fy - s.y) / (fy - ny), 0.0, 1.0) if fy > ny else 1.0
		var cross := fx + (nx - fx) * t
		if cross < s.left or cross > s.right:
			continue
		if s.y > highest:
			best = i
			highest = s.y
	return best


## The collision shape is a diamond. Returns its half width where it overlaps
## the solid's height range, or -1 when it is fully above or below.
func _width_against(s: Dictionary, feet: float) -> float:
	if not s.get("walls", true):
		# A floor without an end.
		return -1.0
	var half: float = a.ecb_height * 0.5
	var below_top: float = s.top - feet
	var above_bottom: float = feet + a.ecb_height - s.bottom
	if below_top <= EPS or above_bottom <= EPS:
		return -1.0
	return a.ecb_half_width * minf(1.0, minf(below_top, above_bottom) / half)


# --- Techs ------------------------------------------------------------------

## A shield press while flying from a hit opens a short window. Meeting the floor, a wall or a
## ceiling inside it is a tech. Another press has to wait, so hammering the button is a gamble.
## The window stands still during the freeze of the hit, where a press already counts.
func _watch_for_tech() -> void:
	if state == "knockdown" and pad.shield_age == 0 and tech_note.get("before", 0) < 0 and tech_note.late < 0:
		tech_note.late = state_frame + 1
	if not info().get("tech", false) or pad.shield_age != 0:
		return
	if tech_lock > 0:
		tech_note = {"locked": world.frame}
		return
	tech_left = int(c.tech_window_frames)
	tech_lock = int(c.tech_lockout_frames)


## Uses the open window, if there is one. Either way the fighter has had their chance.
func _tech(where: String) -> bool:
	var ok := tech_left > 0 or tech_sure
	open_frames = maxi(open_frames, 1)
	var locked: bool = not ok and world.frame - int(tech_note.get("locked", -999)) < int(c.tech_window_frames)
	tech_note = {"where": where, "ok": ok, "late": -1, "locked": locked,
		"before": int(c.tech_lockout_frames) - tech_lock if tech_lock > 0 else -1}
	if not ok:
		return false
	tech_left = 0
	tech_lock = 0
	hitstun = 0
	vx = 0.0
	vy = 0.0
	kx = 0.0
	ky = 0.0
	world.events.append({"type": "tech", "x": x, "y": y, "where": where, "side": facing})
	return true


func _tumble_onto_floor() -> void:
	if not _tech("floor"):
		hitstun = 0
		change_state(info().landing, 0)
		return
	var way := tech_plan if tech_sure else (signi(pad.raw.sx) if absf(pad.x) >= c.tech_stick else 0)
	change_state("tech" if way == 0 else "tech_forward" if way == facing else "tech_back", 0)


## Walls and ceilings only throw back someone still flying from the hit. A left wall is on the
## fighter's left. A tech there turns their back to it, and up or jump leaps off.
func _tumble_into(touched: String) -> void:
	var side: int = {"left wall": -1, "right wall": 1}.get(touched, 0)
	if not _tech("ceiling" if side == 0 else "wall"):
		if info().get("bounce", false):
			world.events.append({"type": "bounce", "x": x + side * a.ecb_half_width, "y": y + a.ecb_height * (1.0 if side == 0 else 0.5)})
		return
	if side == 0:
		change_state("ceiling_tech", 0)
		return
	facing = -side
	var up: bool = pad.jump_held() or (pad.y >= c.tap_jump_y and habit("tap_jump"))
	change_state("wall_tech_jump" if up else "wall_tech", 0)


## What is left of a launch speed after running into something.
func _rebound(speed: float) -> float:
	return -speed * c.bounce_mult if info().get("bounce", false) else 0.0


# --- Ledge ------------------------------------------------------------------

## An air dodge that is still carrying the fighter may grab on the way up too, and
## as soon as the feet are below the edge, or the wall would stop it just short.
func _try_ledge_grab() -> void:
	if holding >= 0:
		return
	var by_special: String = special.ledge_reach()
	if (by_special == "" and not info().get("ledge_grab", false)) or ledge_cooldown > 0:
		return
	var dodging: bool = by_special == "way" or (state == "air_dodge" and state_frame <= int(c.airdodge_decay_frames))
	if vy + ky > 0.0 and not dodging:
		return
	var low: float = c.airdodge_ledge_low if dodging else a.ledge_grab_low
	for i in world.ledges.size():
		var l: Dictionary = world.ledges[i]
		if l.occupant >= 0:
			continue
		if dodging and vx * l.side > EPS:
			continue
		# Down refuses the ledge, except when it is part of a dodge aimed at the stage.
		if pad.y <= -c.ledge_refuse_y and not (dodging and pad.x * l.side < 0.0):
			continue
		# Facing does not matter. Grabbing turns the character toward the stage.
		var ahead: float = (x - l.x) * l.side
		var above: float = l.y - y
		if ahead >= 0.0 and ahead <= a.ledge_grab_reach and above >= low and above <= a.ledge_grab_high:
			_take_ledge(i)
			return


func _take_ledge(i: int) -> void:
	var l: Dictionary = world.ledges[i]
	ledge = i
	facing = -int(l.side)
	l.occupant = index
	jumps_used = 1
	fast_falling = false
	kx = 0.0
	ky = 0.0
	drop_surface = -1
	special.touch_down()
	invincible = int(c.ledge_invincible_frames)
	_hang()
	change_state("ledge_catch", 0)


## For training: hangs on a ledge from wherever it was.
func put_on_ledge(i: int) -> void:
	_leave_ground()
	_set_state("fall", 0)
	_take_ledge(i)
	prev_x = x
	prev_y = y


func _hang() -> void:
	var l: Dictionary = world.ledges[ledge]
	x = l.x + l.side * a.ledge_hang_x
	y = l.y - a.ledge_hang_y
	vx = 0.0
	vy = 0.0


## Up during the first half, inward during the second.
func _move_onto_stage(distance: float, frames: int) -> void:
	var l: Dictionary = world.ledges[ledge]
	var t := float(state_frame) / frames
	var start: float = l.x + l.side * a.ledge_hang_x
	y = l.y - a.ledge_hang_y * (1.0 - minf(t * 2.0, 1.0))
	x = lerpf(start, l.x - l.side * distance, clampf(t * 2.0 - 1.0, 0.0, 1.0))
	vx = 0.0
	vy = 0.0


func let_go_of_ledge() -> void:
	if ledge < 0:
		return
	world.ledges[ledge].occupant = -1
	ledge = -1
	ledge_cooldown = int(c.ledge_regrab_frames)


func is_teetering() -> bool:
	if not grounded:
		return false
	var s: Dictionary = world.surfaces[surface]
	return x >= s.right - 1.0 if facing > 0 else x <= s.left + 1.0


# --- Attacking --------------------------------------------------------------

func _choose(id: String, face := facing) -> bool:
	if not character.moves.has(id):
		return false
	_chosen_move = id
	_chosen_facing = face
	pad.attack_age = Reader.NEVER
	pad.special_age = Reader.NEVER
	pad.grab_age = Reader.NEVER
	pad.c_age = Reader.NEVER
	return true


## Picks the ground attack this input asks for. A stick pushed within the smash
## window gives a smash attack, otherwise a tilt.
func _choose_attack() -> bool:
	var c_stick: bool = pad.c_age <= _buffer()
	if not c_stick and pad.attack_age > _buffer():
		return false
	match state:
		"jumpsquat":
			# Tapping up starts a jump, so up smash has to be able to cut it short.
			return (pad.c_y > 0 if c_stick else pad.y >= c.smash_attack_y) and _choose("usmash")
		"dash", "run":
			return _choose_moving_attack(c_stick)
	if _choose_smash():
		return true
	return _choose_tilt()


func _choose_tilt() -> bool:
	var toward: int = facing if pad.x == 0.0 else signi(pad.raw.sx)
	if _points_up():
		# Up and behind turns around on the spot.
		return _choose("utilt", toward)
	if absf(pad.y) > absf(pad.x):
		return _choose("dtilt")
	return _choose(_angled("ftilt", pad.y), toward) if pad.x != 0.0 else _choose("jab")


## Some can aim this attack up or down with the stick a little to that side: {"angled": {"stick", "up": id, "down": id}}.
func _angled(id: String, y: float) -> String:
	var r: Dictionary = character.moves.get(id, {}).get("angled", {})
	if r.is_empty() or absf(y) < r.stick:
		return id
	return r.up if y > 0.0 else r.down


## A fresh flick with attack, or the right stick.
func _choose_smash() -> bool:
	if pad.c_age <= _buffer():
		if pad.c_x != 0:
			return _choose(_angled("fsmash", pad.raw.cy / 80.0), pad.c_x)
		return _choose("usmash" if pad.c_y > 0 else "dsmash")
	if pad.attack_age > _buffer():
		return false
	var window := int(c.smash_attack_window_frames)
	if _points_up() or absf(pad.y) > absf(pad.x):
		if absf(pad.y) < c.smash_attack_y or pad.y_timer >= window:
			return false
		return _choose("usmash" if pad.y > 0.0 else "dsmash")
	return absf(pad.x) >= c.smash_attack_x and pad.x_timer < window and _choose(_angled("fsmash", pad.y), signi(pad.raw.sx))


## In a dash or run the plain attack is a dash attack. Letting go of the stick
## starts the slide to a stop, and from there every smash and tilt works.
func _choose_moving_attack(c_stick: bool) -> bool:
	var pushing: bool = pad.x * facing >= c.run_x
	if (not c_stick or not pushing) and _choose_smash():
		return true
	if c_stick and pad.c_y != 0:
		return false
	# A stick only on its way back to the middle is not a tilt. One pushed again is.
	if not c_stick and not pushing and (absf(pad.y) > absf(pad.x) or pad.x_timer < state_frame):
		return _choose_tilt()
	if state == "dash" and state_frame <= int(c.smash_attack_window_frames):
		return _choose(_angled("fsmash", pad.raw.cy / 80.0 if c_stick else pad.y), pad.c_x if c_stick else (facing if pad.x == 0.0 else signi(pad.raw.sx)))
	return _choose("dash_attack")


## Diagonals count as up from this angle on, so up attacks are easy to aim.
func _points_up() -> bool:
	return pad.y > 0.0 and pad.y >= absf(pad.x) * tan(deg_to_rad(c.up_attack_angle))


## Picks the aerial. The stick direction is judged against the way the character faces.
func _choose_air_attack() -> bool:
	var dx := 0.0
	var dy := 0.0
	var c_stick: bool = pad.c_age <= _buffer()
	if hop_attack:
		# The stick on takeoff decides, or if it is centered again, the stick at the press.
		hop_attack = false
		var stick := Vector2(pad.x, pad.y)
		if stick == Vector2.ZERO:
			stick = _hop_stick
		dx = stick.x
		dy = stick.y
	elif c_stick:
		dx = pad.c_x
		dy = pad.c_y
	elif pad.attack_age <= _buffer():
		dx = pad.x
		dy = pad.y
	else:
		return false
	_down_spent = not c_stick and dy < 0.0 and pad.y < 0.0 and absf(dy) > absf(dx)
	if absf(dy) > absf(dx):
		return _choose("uair" if dy > 0.0 else "dair")
	if dx == 0.0:
		return _choose("nair")
	return _choose("fair" if dx * facing > 0.0 else "bair")


## Down is a move of its own kind for everyone, so whoever has no moves there does nothing.
func _choose_special() -> bool:
	if pad.special_age > _buffer():
		return false
	if state == "jumpsquat" and pad.y < c.special_y:
		# Tapping up starts a jump, so an up special has to be able to cut it short.
		return false
	if pad.y <= -c.special_y:
		return _choose("shine") or _choose_here("dspecial")
	var toward: int = facing if pad.x == 0.0 else signi(pad.raw.sx)
	if pad.y >= c.special_y:
		return _choose_here("uspecial", toward)
	if absf(pad.x) >= c.special_x:
		return _choose_here("sspecial", toward)
	return _choose_here("nspecial")


## Some specials work once until he lands, and some are another move in the air: {"air_move": id}.
func _choose_here(id: String, face := facing) -> bool:
	if not character.moves.has(id) or special.is_used_up(id):
		return false
	return _choose(id if grounded else character.moves[id].get("air_move", id), face)


func _start_move() -> void:
	move_id = _chosen_move
	move = character.moves[move_id]
	if move_id == "grab":
		_grab_age = 0
	facing = _chosen_facing
	hit_targets = {}
	_hitbox_trail = {}
	charge = 0
	_charge_held = pad.attack_held()
	_move_stale = Combat.stale_mult(stale, _stales_as(move_id), c)
	_stale_noted = false
	if move.has("stall_frames") and not grounded:
		hop_undecided = false
		vy = 0.0
		fast_falling = false
	special.start()


## Whoever is badly hurt may be slower to get up: {"slow": {"percent", "move"}} in the ledge attack.
func _ledge_attack() -> String:
	var r: Dictionary = character.moves.get("ledge_attack", {}).get("slow", {})
	return r.move if not r.is_empty() and percent >= r.percent else "ledge_attack"


func _drop_move() -> void:
	move_id = ""
	move = {}
	hit_targets = {}
	_hitbox_trail = {}
	charge = 0


## A smash attack waits on its charge frame while attack stays held.
func _hold_charge() -> void:
	if not move.has("charge_frame"):
		return
	_charge_held = _charge_held and pad.attack_held()
	if _charge_held and state_frame == move.charge_frame + 1 and charge < int(c.charge_max_frames):
		state_frame -= 1
		charge += 1


## Hangs in the air for a moment, then falls without steering.
func _stall() -> void:
	vx = move_toward(vx, 0.0, a.air_friction)
	vy = 0.0 if state_frame <= move.stall_frames else maxf(vy - a.gravity, -a.fall_speed)


## What a hitbox deals now, after charge and staling.
func damage_of(box: Dictionary) -> float:
	return special.strength(box.damage) * Combat.charge_mult(charge, c) * _move_stale * (character.boss.rage_damage if enraged else 1.0)


func note_stale(id: String) -> void:
	if _stale_noted:
		return
	_stale_noted = true
	push_stale(id)


## The same attack aimed another way gets stale together with it: {"stales": id}.
func _stales_as(id: String) -> String:
	return character.moves.get(id, {}).get("stales", id)


func push_stale(id: String) -> void:
	stale.push_front(_stales_as(id))
	if stale.size() > 9:
		stale.pop_back()


## How much of its damage this move still has.
func stale_now() -> float:
	return _move_stale


## For a move that lets go of several things, each of which counts by itself.
func renew_stale() -> void:
	_move_stale = Combat.stale_mult(stale, _stales_as(move_id), c)


## Touching down during an aerial: a normal landing inside an auto-cancel
## window, otherwise the move's own landing lag.
func _land_aerial() -> void:
	if special.slam():
		return
	landing_lag = int(move.landing_lag)
	var clean: bool = landing_lag <= 0 or move.autocancel.any(func(r): return state_frame >= r[0] and state_frame <= r[1])
	change_state("landing" if clean else "landing_attack", 0)


## Moves the animation on and places the hurtboxes and hitboxes for this frame.
func update_shapes() -> void:
	pose.update()
	_place_shapes()


func _place_shapes() -> void:
	hurtboxes.clear()
	var safe := is_intangible()
	for h in character.hurtboxes:
		hurtboxes.append({"from": body_point(h.from), "to": body_point(h.to), "radius": h.radius,
			"state": "intangible" if safe else _part_state(h.part)})
	hitboxes.clear()
	if move.is_empty():
		return
	for r in move.get("refresh", []):
		if r.frame == state_frame:
			hit_targets.erase(r.group)
	var trail := {}
	for i in move.hitboxes.size():
		var box: Dictionary = move.hitboxes[i]
		if box.has("link") or state_frame < box.active[0] or state_frame > box.active[1]:
			continue
		var at := body_point(box.at) if box.has("at") else Vector2(x, y)
		at += Vector2(box.pos[0] * facing, box.pos[1])
		trail[i] = at
		hitboxes.append({"box": box, "from": _hitbox_trail.get(i, at - special.carried()), "to": at})
	if move.has("chain"):
		hitboxes.append_array(special.chain_boxes(trail, _hitbox_trail))
	_hitbox_trail = trail


## Hangs a held fighter by the collar from the hand that has them, without sinking into the
## floor. The grab pulls them there over a few frames. Call after the holder's own shapes.
func hang_from_grip() -> void:
	pose.update()
	var holder = world.fighters[held_by]
	var at := _hung_by(holder)
	var to: Vector2 = holder.grip() - Vector2(at.x * facing, at.y)
	to.y = maxf(to.y, (holder.y if holder.grounded else world.floor_under(to.x, holder.y)) + FOOT_REST - pose.lowest())
	var pull: int = holder.duration() if holder.state == "catch" else holder.move.get("throw", {}).get("pull_frames", 0)
	if holder.state_frame < pull:
		var t: float = float(holder.state_frame) / pull
		to = _held_from.lerp(to, 1.0 - (1.0 - t) * (1.0 - t))
	x = to.x
	y = to.y
	_place_shapes()


## The part of the body that the holder's hand has, relative to the feet, for a character facing right: the collar,
## or the middle of the back once he is lifted overhead. A throw may take him from one to the other: {"on_back": [from, to]}.
func _hung_by(holder) -> Vector2:
	var frames: Array = holder.move.get("throw", {}).get("on_back", [])
	if state == "carried":
		frames = [0, 0]
	elif frames.is_empty():
		return _collar()
	var chest: Vector2 = pose.point("chest")
	var up: Vector2 = chest - pose.point("hips")
	var back: Vector2 = chest - up * c.back_middle - Vector2(up.y, -up.x).normalized() * c.back_depth
	return back if holder.state_frame >= frames[1] else _collar().lerp(back, smoothstep(frames[0], frames[1], holder.state_frame))


## The front of the collar, relative to the feet, for a character facing right. Turns with the body.
func _collar() -> Vector2:
	var chest: Vector2 = pose.point("chest")
	var up: Vector2 = pose.point("neck") - chest
	return chest + up * c.collar_height + Vector2(up.y, -up.x).normalized() * a.collar_depth


## Where the holder's hand has this fighter.
func collar() -> Vector2:
	var p := _collar()
	return Vector2(x + p.x * facing, y + p.y)


## The hand that holds. A throw may use another one than the grab.
func grip() -> Vector2:
	return body_point(move.throw.grip if move.has("throw") else character.moves.grab.grip)


## SDI moves a frozen fighter. The pose stands still, so only the place changes.
func carry_shapes() -> void:
	var moved := Vector2(x - prev_x, y - prev_y)
	if moved == Vector2.ZERO:
		return
	for h in hurtboxes:
		h.from += moved
		h.to += moved


func body_point(point: String) -> Vector2:
	var p: Vector2 = pose.point(point)
	return Vector2(x + p.x * facing, y + p.y)


func _part_state(part: String) -> String:
	for h in move.get("hurtboxes", []):
		if state_frame >= h.active[0] and state_frame <= h.active[1] and part in h.get("parts", [part]):
			return h.state
	return "normal"


# --- Shield -----------------------------------------------------------------

func _run_shield() -> void:
	if not info().get("shield", false):
		shield_hp = minf(shield_hp + c.shield_regen, c.shield_max)
		shield_tilt = Vector2.ZERO
		return
	shield_tilt = shield_tilt.move_toward(_stick() * c.shield_tilt, c.shield_tilt_speed)
	if state != "shield_stun" and not shield_lasts:
		shield_hp -= c.shield_drain
		if shield_hp <= 0.0:
			_break_shield()


func shield_at() -> Vector2:
	return Vector2(x, y + a.ecb_height * 0.5) + shield_tilt


func shield_radius() -> float:
	return a.shield_radius * lerpf(c.shield_empty_size, 1.0, clampf(shield_hp / c.shield_max, 0.0, 1.0))


## Notes what he wants to do once the shield is his again.
func _listen_in_shield() -> void:
	if state != "shield_stun":
		return
	if pad.jump_age == 0:
		shield_wish = "jump"
	if pad.grab_age == 0 or pad.attack_age == 0 and pad.shield_held():
		shield_wish = "grab"
	elif pad.c_age == 0 and pad.c_x != 0 or pad.x_timer < int(c.roll_window_frames) and _flicked_aside():
		shield_wish = "roll"
		shield_wish_way = pad.c_x if pad.c_age == 0 else signi(pad.raw.sx)


func _flicked_aside() -> bool:
	return absf(pad.x) >= c.roll_x_stick and absf(pad.x) > absf(pad.y)


## The way he wants to roll out of his shield, or 0: a fresh flick of the stick, or the right stick.
func _roll_way() -> int:
	if shield_wish == "roll":
		return shield_wish_way
	if pad.c_age <= _buffer() and pad.c_x != 0:
		return pad.c_x
	return signi(pad.raw.sx) if pad.x_timer < int(c.roll_window_frames) and _flicked_aside() else 0


## A hit has met the shield. The stun starts after the freeze, as hitstun does.
func block(loss: float, freeze: int, stun: int, push: float) -> void:
	if state != "shield_stun":
		shield_wish = ""
	hitlag = maxi(hitlag, freeze)
	frames_free = 0
	hit_age = 0
	shield_hp -= loss
	if shield_hp <= 0.0:
		_break_shield()
		return
	kx = push
	shield_stun = stun
	change_state("shield_stun", 0)


## Pops up into the air, untouchable, and stands there dizzy after coming down.
func _break_shield() -> void:
	shield_hp = c.shield_after_break
	shield_tilt = Vector2.ZERO
	frames_free = 0
	dizzy_left = maxf(c.dizzy_frames - percent, c.dizzy_least_frames)
	vx = 0.0
	kx = 0.0
	_leave_ground()
	vy = c.shield_break_speed
	change_state("shield_break", 0)
	world.events.append({"type": "shield_break", "x": x, "y": y + a.ecb_height * 0.5})


# --- Grabs ------------------------------------------------------------------

## The grab button, or attack while holding shield. With the stick pointing behind him he turns round and grabs there.
func _choose_grab() -> bool:
	var with_shield: bool = state != "jumpsquat" and pad.shield_held() and pad.attack_age <= _buffer()
	var toward: int = facing if pad.x == 0.0 else signi(pad.raw.sx)
	return (with_shield or pad.grab_age <= _buffer()) and _choose("grab", toward)


## The stick counts if it was pushed after the grab was pressed.
func _choose_throw() -> bool:
	var way := Vector2.ZERO
	if pad.c_age <= _buffer():
		way = Vector2(pad.c_x, pad.c_y)
	else:
		if absf(pad.x) >= c.throw_stick and pad.x_timer < _grab_age:
			way.x = pad.x
		if absf(pad.y) >= c.throw_stick and pad.y_timer < _grab_age:
			way.y = pad.y
	if way == Vector2.ZERO:
		return false
	if absf(way.y) > absf(way.x):
		return _choose("uthrow" if way.y > 0.0 else "dthrow")
	return _choose("fthrow" if way.x * facing > 0.0 else "bthrow")


## While carrying somebody the stick walks, so a throw takes a button as well: attack or grab, and the way to throw.
## Without one it goes forward. The right stick throws by itself.
func _choose_carry_throw() -> bool:
	var way := Vector2(facing, 0)
	if pad.c_age <= _buffer():
		way = Vector2(pad.c_x, pad.c_y)
	elif mini(pad.attack_age, pad.grab_age) > _buffer():
		return false
	elif pad.x != 0.0 or pad.y != 0.0:
		way = Vector2(pad.x, pad.y)
	var by: String = ("uthrow" if way.y > 0.0 else "dthrow") if absf(way.y) > absf(way.x) else ("fthrow" if way.x * facing > 0.0 else "bthrow")
	return _choose(lift().throws[by])


## How this fighter carries somebody about: the numbers in the throw that lifts them. Empty for whoever has none.
func lift() -> Dictionary:
	return character.moves.get("fthrow", {}).get("lift", {})


## Over the head they go. Being hurt already makes this last longer too.
func lift_up(victim) -> void:
	change_state("carry", 0)
	victim.change_state("carried", 0)
	victim.hold_left = int(lift().hold_frames + lift().hold_per_percent * victim.percent)


## Walks with somebody overhead. The stick has to point back for a moment before he turns, or there would be no time to throw that way.
func _walk_with_load() -> void:
	if pad.x * facing > 0.0:
		_ground_accel(pad.x * lift().walk_speed, lift().walk_accel)
		return
	_apply_traction()
	if pad.x != 0.0 and pad.x_timer >= int(lift().turn_frames):
		facing = -facing
		world.fighters[holding].facing = -facing


## Caught by another fighter. Being hurt already makes the hold last longer.
func be_held(holder) -> void:
	special.hurt()
	let_go_of_ledge()
	_leave_ground()
	vx = 0.0
	vy = 0.0
	kx = 0.0
	ky = 0.0
	hitstun = 0
	frames_free = 0
	open_frames = 0
	hop_undecided = false
	facing = -holder.facing
	_held_from = Vector2(x, y)
	hold_left = int(c.hold_frames + c.hold_per_percent * felt_percent())
	mashes = 0
	change_state("held", 0)
	held_by = holder.index


## Mashing gets a fighter out of a grab or a dizzy spell sooner, also during a freeze.
func _mash() -> void:
	if not pad.mashed:
		return
	if held_by >= 0 and state != "thrown":
		mashes += 1
		hold_left -= int(c.hold_mash_frames)
	elif state == "dizzy":
		dizzy_left -= c.dizzy_mash_frames


## The hold ends without a throw. The victim is set down where they are and stumbles away.
func _let_go() -> void:
	var victim = world.fighters[holding]
	holding = -1
	victim.held_by = -1
	victim.kx = 0.0
	victim.ky = 0.0
	if not lift().is_empty() and victim.y > y + c.drop_height:
		# From up there he drops, and if that is off the stage, it is this one's doing.
		victim.hit_by = index
		victim.hit_age = 0
		victim.change_state("fall", 0)
		victim.vx = facing * lift().escape_speed[0]
		victim.vy = lift().escape_speed[1]
	elif surface >= 0 and victim.x >= world.surfaces[surface].left and victim.x <= world.surfaces[surface].right:
		victim._stand_on(surface)
		victim.change_state("grab_release", 0)
		victim.vx = facing * c.grab_release_speed
	else:
		# The feet of a hanging body may be below the floor.
		victim.y = maxf(victim.y, y)
		if world.closed:
			victim._out_of_walls()
		victim.change_state("fall", 0)


## A held fighter broke free, or two grabs met. Pushes this one back.
func release_grab() -> void:
	change_state("grab_release" if grounded else "fall", 0)
	vx = -facing * c.grab_release_speed


## Armor: the most knockback he shrugs off right now. 0 without any. {"armor": [{"active": [from, to], "holds": knockback}]} in a move.
func armor() -> float:
	for r in move.get("armor", []):
		if state_frame >= r.active[0] and state_frame <= r.active[1] and r.has("holds"):
			return r.holds + special.extra("armor")
	return 0.0


## Does he take this hit without letting go of what he is doing? Armor can also go by damage, {"holds_damage": percent}, however
## far that would send him, and work only as long as he stands: {"grounded": true}.
func shrugs_off(knockback: float, damage: float) -> bool:
	if knockback < armor():
		return true
	return move.get("armor", []).any(func(r): return r.has("holds_damage") and state_frame >= r.active[0] and state_frame <= r.active[1] \
		and damage <= r.holds_damage + Combat.EPS and (grounded or not r.get("grounded", false)))


## The throw lets go here. The chest stays in place as the flying pose takes over.
func leave_grip(at: Vector2, floor_y: float, clip_time: float) -> void:
	thrown_from = {"x": x, "y": y, "time": clip_time}
	pose.update()
	var chest: Vector2 = pose.point("chest")
	x = at.x - chest.x * facing
	y = maxf(at.y - chest.y, floor_y)
	if world.closed:
		_out_of_walls()
	_place_shapes()


## Let go of beside a ring, he may be in its side. A little way in he goes back out, further in he is over it.
func _out_of_walls() -> void:
	for s in world.solids:
		var side := -1.0 if x < (s.left + s.right) * 0.5 else 1.0
		var deep: float = _width_against(s, y) - (x - (s.left if side < 0.0 else s.right)) * side
		if _width_against(s, y) < 0.0 or deep <= 0.0:
			continue
		if deep < a.ecb_half_width:
			x += deep * side
		else:
			y = s.top


# --- A boss -----------------------------------------------------------------

## Nothing moves him, and nobody gets hold of him.
func is_tough() -> bool:
	return health > 0.0 and open_left <= 0 and percent < health


## The blow that has just landed was his last.
func is_finished() -> bool:
	return health > 0.0 and percent >= health


## The damage a blow finds on him. What a boss has taken by the end would send him flying from a tap.
func felt_percent() -> float:
	return minf(percent, character.boss.counts_as) if health > 0.0 else percent


## How far a blow that would send anybody this far sends him. A boss stays in the fight until his health is gone, and then nothing holds him.
func bears(knockback: float) -> float:
	if health <= 0.0:
		return knockback
	return character.boss.last_knockback if is_finished() else minf(knockback, character.boss.most_knockback)


## A blow that did not move him still tells. Too many of them, and he loses his balance.
func lose_balance(damage: float) -> void:
	if not is_tough():
		return
	hit_age = 0
	stagger += damage
	if stagger < character.boss.stagger:
		return
	stagger = 0.0
	open_left = int(character.boss.open_frames)
	vx = 0.0
	kx = 0.0
	if grounded:
		_leave_ground()
	vy = character.boss.reel_speed
	change_state("shield_break", 0)
	world.events.append({"type": "staggered", "x": x, "y": y + a.ecb_height * 0.6, "fighter": index})


## He comes to himself while nobody hits him, stands there dazed for as long as he is off balance, and loses his temper
## at half his health.
func _keep_balance() -> void:
	if open_left > 0:
		# Whoever still has him in the air may go on.
		open_left = maxi(open_left - 1, 0 if free or state == "dizzy" else 1)
		if state == "wait" and open_left > 0:
			_set_state("dizzy", 0)
		if state == "dizzy":
			dizzy_left = state_frame + open_left
		return
	if hit_age > int(character.boss.calm_after):
		stagger = maxf(stagger - character.boss.calm_speed, 0.0)
	if not enraged and percent >= health * character.boss.rage_at and free and grounded:
		enraged = true
		world.events.append({"type": "rage", "x": x, "y": y + a.ecb_height * 0.7, "fighter": index})


# --- Being hit --------------------------------------------------------------

func weight() -> float:
	return weight_override if weight_override > 0.0 else a.weight


## The hit has landed: damage is already added. Freeze now, launch when it ends.
## side is 1 to send right, -1 to send left. angle is in degrees, up is 90.
## `chase` is how fast the attacker is moving toward the victim.
## A hit with a `pull` hauls the victim to that spot instead of sending it off: {to, frames, steer, hop, facing}.
func take_hit(knockback: float, angle: float, side: int, freeze: int, cancelable := false, chase := 0.0, thrown := false, pull := {}) -> void:
	special.hurt()
	let_go_of_ledge()
	hit_age = 0
	vx = 0.0
	vy = 0.0
	kx = 0.0
	ky = 0.0
	_reeled = 0
	fast_falling = false
	invincible = 0
	frames_free = 0
	open_frames = 0
	tech_note = {}
	_hitfall = false
	meteor = cancelable and not grounded and Combat.points_down(angle)
	facing = -side
	# Out of a throw he flies the way he was let go.
	struck_angle = 0.0 if thrown else angle
	hitlag = maxi(hitlag, freeze)
	hitstun = Combat.hitstun(knockback, c)
	hitstun_total = hitstun
	pending_launch = {"knockback": knockback, "angle": angle, "side": side, "chase": maxf(chase, 0.0), "thrown": thrown}
	if not pull.is_empty():
		pending_launch.pull = pull
		facing = pull.facing
		if not pull.has("drawn"):
			chained = 1
	# A stick that was already held is not a new input.
	_sdi_from = _stick() if _stick().length() >= c.sdi_stick else Vector2.ZERO
	sdi_count = 0
	sdi_moved = 0.0
	_sdi_bend = 0.0
	di_turn = 0.0
	var next := "hurt_air"
	if knockback >= c.tumble_knockback:
		next = "launched"
	elif grounded and sin(deg_to_rad(angle)) <= EPS and pull.is_empty():
		next = "hurt_ground"
	change_state(next, 0)


func _wait_in_hitlag() -> void:
	hitlag -= 1
	if not pending_launch.is_empty() and not pending_launch.thrown:
		_smash_di()
	if _can_hitfall() and pad.y <= -c.fast_fall_y:
		_hitfall = true
	if hitlag > 0:
		return
	if not pending_launch.is_empty():
		_launch()
	elif special.bounce_off():
		pass
	elif _hitfall:
		# Works on the way up too: the hit ends the jump.
		pad.y_timer = Reader.NEVER
		fast_falling = true
		hop_undecided = false
		vy = -a.fast_fall_speed
	_hitfall = false


## Hitfalling: pressing or holding down while an aerial that hit is frozen drops
## straight into a fast fall when it lets go.
func _can_hitfall() -> bool:
	return state == "air_attack" and pending_launch.is_empty() and not _down_spent \
		and not fast_falling and not (move.has("stall_frames") or move.has("gravity") or move.has("chain"))


## A downward launch in the air can be cut short by a midair jump, if the move
## allows it. Those that do not are spikes.
func can_meteor_cancel() -> bool:
	return meteor and hitstun > 0 and jumps_used < int(a.max_jumps)


func _stick() -> Vector2:
	return Vector2(pad.x, pad.y).limit_length()


## Every new push of the stick during the freeze bends the coming launch and moves the victim a little (SDI).
## Rolling it far enough to a new direction counts as well as letting go and pushing again.
func _smash_di() -> void:
	var stick := _stick()
	if stick.length() < c.sdi_release:
		_sdi_from = Vector2.ZERO
	if stick.length() < c.sdi_stick:
		return
	if _sdi_from != Vector2.ZERO and absf(stick.angle_to(_sdi_from)) < deg_to_rad(c.sdi_new_angle):
		return
	_sdi_from = stick
	sdi_count += 1
	_sdi_bend += _across(launch_velocity()) * deg_to_rad(c.sdi_turn)
	_shift(stick * c.sdi_distance)


## The last frame of the freeze moves once more toward a stick that is simply held (ASDI).
## The right stick goes first, so one stick can do this while the other does DI.
func _automatic_di() -> Vector2:
	var right := Vector2(pad.raw.cx, pad.raw.cy) / 80.0
	var stick := right.limit_length() if right.length() >= c.sdi_stick else _stick()
	if stick.length() < c.sdi_stick:
		return Vector2.ZERO
	_shift(stick * c.asdi_distance)
	return stick


## Moves the victim a little before it launches: never toward the attacker, and only so far per hit.
func _shift(by: Vector2) -> void:
	by.x = maxf(by.x * pending_launch.side, 0.0) * pending_launch.side if not pending_launch.has("pull") else 0.0
	var from := Vector2(x, y)
	_nudge(by.limit_length(maxf(c.sdi_max_distance - sdi_moved, 0.0)))
	sdi_moved += from.distance_to(Vector2(x, y))


## Moves a frozen fighter without going through floors, walls or ceilings.
func _nudge(by: Vector2) -> void:
	if grounded:
		var s: Dictionary = world.surfaces[surface]
		if state == "hurt_ground":
			x = clampf(x + by.x, s.left, s.right)
			_stand_off_walls()
			return
		if by.y <= 0.0 and x + by.x >= s.left and x + by.x <= s.right:
			x += by.x
			_stand_off_walls()
			return
		_leave_ground()
	var to := _stop_at_solids(Vector2(x, y), Vector2(x, y) + by)
	var floor_hit := _find_landing(to.x, to.y) if by.y <= 0.0 else -1
	x = to.x
	y = to.y
	if floor_hit >= 0:
		x = clampf(x, world.surfaces[floor_hit].left, world.surfaces[floor_hit].right)
		_stand_on(floor_hit)


## How much the stick bends this launch, from -1 to 1. It counts fully when it points
## straight across the launch, and not at all along it.
func _across(launch: Vector2) -> float:
	var across := launch.normalized().cross(_stick())
	return signf(across) * across * across


## The waiting launch before anyone steers it.
func launch_velocity() -> Vector2:
	if pending_launch.has("pull"):
		return (pending_launch.pull.to - Vector2(x, y)) / pending_launch.pull.frames
	var launch: Vector2 = Vector2.from_angle(deg_to_rad(pending_launch.angle)) * pending_launch.knockback * c.launch_speed_mult
	launch.x *= pending_launch.side
	if grounded and launch.y < 0.0:
		# Driven into the floor hard enough to tumble: bounce off it.
		launch.y *= -c.ground_bounce_mult
	return launch


## The waiting launch turned by this many radians, as far as DI and SDI may turn it.
func _turned_launch(turn: float) -> Vector2:
	var most := deg_to_rad(pending_launch.pull.steer if pending_launch.has("pull") else c.di_max_angle)
	var launch := launch_velocity()
	var turned := launch.rotated(clampf(turn, -most, most))
	if grounded and turned.y < 0.0:
		turned = Vector2(signf(turned.x) * turned.length(), 0.0)
	# A hit that sends away from the attacker cannot be steered back past them: straight up
	# or down at most, and no slower than an attacker who is sliding along underneath.
	var away: float = launch.x * pending_launch.side
	var least := minf(away, pending_launch.chase)
	if away >= -EPS and turned.x * pending_launch.side < least:
		turned = Vector2(least * pending_launch.side, signf(turned.y) * sqrt(maxf(turned.length_squared() - least * least, 0.0)))
	return turned


## Last frame of hitlag. Movement starts on the next frame, and so does hitstun.
func _launch() -> void:
	thrown_from = {}
	# A throw can be steered by DI alone.
	var held := Vector2.ZERO if pending_launch.thrown else _automatic_di()
	if grounded and state == "hurt_air" and held.y <= -c.floor_hold_y and not pending_launch.has("pull"):
		# Held down onto the floor: too weak a hit to lift the fighter off it.
		change_state("hurt_ground", 0)
	if state == "hurt_ground":
		kx = cos(deg_to_rad(pending_launch.angle)) * pending_launch.knockback * c.launch_speed_mult * pending_launch.side
		ky = 0.0
	elif grounded and state == "launched" and Combat.points_down(pending_launch.angle) and tech_left > 0:
		# Driven into the floor: teched on the spot instead of bouncing.
		pending_launch = {}
		_tumble_onto_floor()
		return
	else:
		var straight := launch_velocity()
		var launch := _turned_launch(_across(straight) * deg_to_rad(c.di_max_angle) + _sdi_bend)
		di_turn = rad_to_deg(straight.angle_to(launch))
		kx = launch.x
		ky = launch.y
		if pending_launch.has("pull"):
			_reeled = pending_launch.pull.frames
			_reel_hop = pending_launch.pull.hop
		if grounded:
			_leave_ground()
	pending_launch = {}
	_launched_now = true


## Will the launch waiting on this hit carry the fighter off the stage before it can
## act again, with the launch turned this far by DI? For effects.
func will_be_ko(turn := 0.0, techs := false) -> bool:
	return room_after_launch(turn, techs) < 0.0


## Is there no DI and no tech that would save it? Only the strongest turns either way can.
func is_doomed() -> bool:
	for turn in [0.0, c.di_max_angle, -c.di_max_angle]:
		if not will_be_ko(turn, true):
			return false
	return true


## The closest the waiting launch comes to a blast line, below zero for past it.
## Follows the path frame by frame through hitstun and changes nothing. With `techs`, a wall
## or ceiling on the way ends it, as it could be teched. Otherwise the fighter bounces off.
func room_after_launch(turn: float, techs := false) -> float:
	var room: float = world.room_at(x, y)
	if pending_launch.is_empty() or state == "hurt_ground" or pending_launch.has("pull"):
		return maxf(room, 0.0)
	var launch := _turned_launch(deg_to_rad(turn))
	var frames := hitstun
	if can_meteor_cancel():
		frames = mini(frames, int(c.meteor_cancel_frame) - 1)
	var at := Vector2(x, y)
	if grounded and hitlag > 0 and world.surfaces[surface].has("route"):
		# What he stands on carries him on until the freeze is over.
		var then: Dictionary = world.surface_at(surface, hitlag)
		at = Vector2(x + then.left - world.surfaces[surface].left, then.y)
	var fall := 0.0
	for i in frames:
		if i > 0:
			launch = launch.move_toward(Vector2.ZERO, c.launch_decay)
		fall = maxf(fall - a.gravity, -a.fall_speed)
		var to: Vector2 = at + launch + Vector2(0.0, fall)
		if to.y <= at.y + world.lift and _find_landing(to.x, to.y, at.x, at.y, hitlag + 1 + i) >= 0:
			# It can act again from here, so this is no KO, but a long slide off the edge is no rescue.
			var slide: float = launch.x * absf(launch.x) / (2.0 * c.launch_decay)
			return clampf(world.room_at(to.x + slide, at.y), 0.0, room)
		var free := _stop_at_solids(at, to)
		var into_wall: bool = (to.x - free.x) * launch.x > 0.0
		if free.x != to.x and into_wall:
			launch.x = _rebound(launch.x)
		if free.y != to.y:
			fall = minf(fall, 0.0)
			launch.y = _rebound(launch.y) if launch.y > 0.0 else launch.y
		at = free
		room = minf(room, world.room_at(at.x, at.y))
		if techs and info().get("tech", false) and (into_wall or free.y != to.y):
			return maxf(room, 0.0)
		if room < 0.0:
			return room
	return room


## Where walls and ceilings stop a move between two spots, by the rules of _move_in_air().
func _stop_at_solids(at: Vector2, to: Vector2) -> Vector2:
	for s in world.solids:
		var h: float = a.ecb_height
		if at.x > s.left and at.x < s.right and at.y + h <= s.bottom + EPS and to.y + h > s.bottom:
			to.y = s.bottom - h
		var w := _width_against(s, to.y)
		if w >= 0.0 and to.x + w > s.left and to.x - w < s.right:
			to.x = s.left - w if at.x < (s.left + s.right) * 0.5 else s.right + w
	return to


## The first frame moves at full launch speed. It fades from the second on.
func _fade_launch() -> void:
	if _reeled > 0:
		if not info().get("stun", false):
			_reeled = 0
		elif not _launched_now:
			_reeled -= 1
			if _reeled == 0:
				# Let go: whoever it was hangs there for a moment.
				kx *= 0.1
				ky = _reel_hop
		_launched_now = false
		return
	if _launched_now:
		_launched_now = false
		return
	var speed := sqrt(kx * kx + ky * ky)
	if speed == 0.0:
		return
	var left: float = maxf(speed - c.launch_decay, 0.0) / speed
	kx *= left
	ky *= left


## This attack met another and lost, or they cancelled out.
func clash(freeze: int) -> void:
	hitlag = maxi(hitlag, freeze)
	change_state("clash", 0)


func snapshot() -> Array:
	return [state, state_frame, x, y, vx, vy, facing, grounded, surface, jumps_used,
		fast_falling, jump_from_stick, short_hop, hop_undecided, frames_since_jump, takeoff_y, drop_surface, ledge, ledge_cooldown,
		invincible, percent, kx, ky, meteor, _taking_off, _move_stale, _stale_noted, landing_lag, hop_attack, _hop_stick, _speed_before_turn, rush_speed, _down_spent, _hitfall, _sdi_from, _sdi_bend, sdi_moved, hitlag, hitstun, hitstun_total, struck_angle, pending_launch, _launched_now, _reeled, stale, weight_override,
		tech_left, tech_lock, tech_sure, tech_plan, open_frames, chained,
		shield_hp, shield_tilt, shield_stun, shield_wish, shield_wish_way, shield_lasts, dizzy_left, holding, held_by, hold_left, mashes, _grab_age, _held_from, hit_age, hit_by,
		move_id, charge, _charge_held, hit_targets, _hitbox_trail, frames_free, _revive_at, special.snapshot(), pose.snapshot(), pad.snapshot()] + ([health, stagger, open_left, enraged] if health > 0.0 else [])
