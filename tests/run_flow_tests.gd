extends "res://tests/base.gd"
## How bodies get from one animation into the next: without a jump, and there in time to hit. Run:
##   Godot --headless --path . --script res://tests/run_flow_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const FighterView := preload("res://view/fighter_view.gd")
const Flow := preload("res://view/flow.gd")
const PARTS := ["head", "chest", "hips", "hand.L", "hand.R", "foot.L", "foot.R"]
const A := Pad.ATTACK

var view


## Models only come alive once the game is running, a moment after the start.
func _initialize() -> void:
	_begin.call_deferred()


func _begin() -> void:
	super._initialize()


## Enough of the game for a fighter to be drawn.
class Stage:
	var share := 1.0
	func draw_position(q) -> Vector2: return Vector2(q.x, q.y)
	func frame_share() -> float: return share
	func to_world(x: float, y: float) -> Vector3: return Vector3(x, y, 0.0) * 0.1
	func world_scale() -> float: return 0.1


func enter(id: String, px := 0.0) -> void:
	if view:
		view.free()
	who = id
	fresh(px)
	f.facing = 1
	view = FighterView.new()
	view.main = Stage.new()
	view.fighter = f
	root.add_child(view)
	for i in 20:
		step()


func step(x := 0.0, y := 0.0, held := 0) -> void:
	go(x, y, held)
	view.tick()


## Where the parts of the body are drawn, seen from where he stands, in game units.
func body() -> Array:
	return PARTS.map(func(b): return view.bone(b).origin * 10.0 - Vector3(f.x, f.y, 0.0))


## How far the part that jumped most is from where it was.
func jump(was: Array, now: Array) -> float:
	var most := 0.0
	for k in was.size():
		most = maxf(most, was[k].distance_to(now[k]))
	return most


## Goes through this and returns the largest jump in the frame where one state or attack gives way to another:
## {"dash": 1.2, ...}. plan returns [x, y, buttons] for each frame.
func jumps(frames: int, plan: Callable) -> Dictionary:
	var out := {}
	var was := body()
	var last: int = f.pose.starts
	for i in frames:
		var p: Array = plan.call(i)
		step(p[0], p[1], p[2])
		var now := body()
		if f.pose.starts != last:
			out[f.label()] = maxf(out.get(f.label(), 0.0), jump(was, now))
			last = f.pose.starts
		was = now
	return out


func test_curves() -> void:
	check("a difference is all there at first and gone at the end", near(Flow.left(0.0), 1.0) and near(Flow.left(1.0), 0.0) and Flow.left(2.0) == 0.0)
	check("...and never grows on the way", range(100).all(func(i): return Flow.left(i / 100.0 + 0.01) <= Flow.left(i / 100.0)))
	check("a speed is taken up as it was", near(Flow.push(0.001), 0.001, 0.00001) and near(Flow.push(1.0), 0.0) and Flow.push(2.0) == 0.0)
	var most := 0.0
	for i in 100:
		most = maxf(most, Flow.push(i / 100.0))
	check("...and carries nothing further than it is allowed to", near(most, Flow.PUSH_PEAK, 0.002), most)


func test_moving_about() -> void:
	for id in CAST:
		enter(id, -50.0)
		# Dash, run, stop, jump twice, come down, shield, crouch, get up.
		var got := jumps(420, func(i: int) -> Array:
			if i < 26: return [1.0, 0.0, 0]
			if i >= 80 and i < 86 or i >= 98 and i < 102: return [0.0, 0.0, J]
			if i >= 230 and i < 270: return [0.0, 0.0, S]
			if i >= 320 and i < 360: return [0.0, -1.0, 0]
			return [0.0, 0.0, 0])
		var all := ["dash", "skid", "wait", "jumpsquat", "jump", "air_jump", "landing", "shield_on", "shield_off", "squat"]
		check("%s went through all of it" % id, all.all(func(s): return got.has(s) or s == "wait"), got.keys())
		var far := got.keys().filter(func(s): return got[s] > 3.2)
		check("...and no part of him jumps where one gives way to the other", far.is_empty(), got)


func test_out_of_attacks() -> void:
	for id in CAST:
		var bad := {}
		for q in [["jab", 0.0, 0.0], ["ftilt", 0.6, 0.0], ["utilt", 0.0, 0.6], ["dtilt", 0.0, -0.6], ["fsmash", 1.0, 0.0], ["usmash", 0.0, 1.0], ["dsmash", 0.0, -1.0]]:
			enter(id, -30.0)
			f._chosen_move = q[0]
			f._chosen_facing = 1
			f.change_state("attack")
			var got := jumps(110, func(_i): return [0.0, 0.0, 0])
			if not got.has("wait") or got.wait > 2.6:
				bad[q[0]] = got
		check("%s gets out of every attack on the ground smoothly" % id, bad.is_empty(), bad)
		for move in ["nair", "fair", "bair", "uair", "dair"]:
			for high in [3.0, 6.0, 10.0]:
				enter(id, -30.0)
				f._leave_ground()
				f._set_state("fall", 0)
				f.y = high
				for i in 3:
					step()
				f._chosen_move = move
				f._chosen_facing = 1
				f.change_state("air_attack")
				var got := jumps(60, func(_i): return [0.0, 0.0, 0])
				for s in ["landing", "landing_attack"]:
					if got.get(s, 0.0) > 6.5:
						bad["%s from %d" % [move, high]] = got
		check("...and lands out of every attack in the air", bad.is_empty(), bad)


## What the simulation hits with is the clip itself. On the screen the body has to be there too.
func test_there_in_time_to_hit() -> void:
	for id in CAST:
		var off := {}
		for from in ["wait", "run", "crouch"]:
			enter(id, -40.0)
			var moves: Dictionary = f.character.moves
			for move in ["jab", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair"]:
				if from == "run" and move in ["jab", "ftilt", "utilt", "dtilt"] or from == "crouch" and not move in ["jab", "ftilt", "utilt", "dtilt"]:
					# There is no way straight from the one to the other.
					continue
				enter(id, -40.0)
				for i in 24 if from != "wait" else 0:
					step(1.0 if from == "run" else 0.0, -1.0 if from == "crouch" else 0.0)
				var in_air: bool = move in ["nair", "fair", "bair", "uair", "dair"]
				if in_air:
					f._leave_ground()
					f._set_state("fall", 0)
					f.y = 90.0
					for i in 4:
						step()
				f._chosen_move = move
				f._chosen_facing = 1
				f.change_state("air_attack" if in_air else "attack")
				var first := 999
				for h in moves[move].hitboxes:
					first = mini(first, int(h.active[0]))
				# A blow that comes with the first picture has one more to get there.
				while f.move_id == move and f.state_frame < maxi(first, 3):
					step()
				var drawn := body()
				# The same clip with nothing before it.
				view._flow.forget()
				view._flow.show(view._playing, f.pose.time / 60.0)
				var far := jump(drawn, body())
				if far > 2.0 or f.move_id != move:
					off["%s from %s" % [move, from]] = snappedf(far, 0.1)
		check("%s is all there when his attacks begin to hit" % id, off.is_empty(), off)


func test_a_blow_is_felt_at_once() -> void:
	enter("flak")
	f.take_hit(90.0, 45.0, 1, 6)
	step()
	var was := body()
	var moved := 0.0
	var frozen := 0
	while f.hitlag > 0:
		step()
		if f.hitlag > 0:
			frozen += 1
			# All of him shakes, but only as a whole.
			var now := body()
			moved = maxf(moved, jump(was.map(func(p): return p - was[2]), now.map(func(p): return p - now[2])))
	check("nothing about him moves while time stands still", frozen > 2 and moved < 0.01, [frozen, moved])
	for i in 3:
		step()
	check("three frames after that he is all folded up", view._playing == "hurt_air" and view._flow.frames_left() == 0.0, [view._playing, view._flow.frames_left()])


## When Flak turns past the camera his mirror image takes over. Nobody should see that moment.
func test_trading_sides() -> void:
	enter("flak", -50.0)
	for i in 30:
		step(1.0)
	var was := body()
	var worst := 0.0
	var usual := 0.0
	var when := []
	for i in 40:
		var side: float = view._side
		step(-1.0)
		var now := body()
		if view._side != side:
			# What was drawn as his left is his right now.
			for pair in [[3, 4], [5, 6]]:
				var h = was[pair[0]]
				was[pair[0]] = was[pair[1]]
				was[pair[1]] = h
			when.append(i)
			worst = maxf(worst, jump(was, now))
		elif f.state == "skid_turn":
			usual = maxf(usual, jump(was, now))
		was = now
	check("he turned round in a run", when.size() == 1 and f.facing == -1, when)
	# He is in the middle of the turn then, when all of him moves the most.
	check("...and nothing jumps as the mirror image takes over", worst < usual * 1.4 and usual < 4.5, [worst, usual])


## Pictures between two frames of the simulation show a body between the two poses.
func test_between_two_frames() -> void:
	enter("yuzu")
	var kept := []
	for i in 3:
		step(1.0)
		view._keep_frame()
		kept.append(range(view._drawn.get_bone_count()).map(func(b): return view._skeleton.get_bone_pose_rotation(b)))
	var hand: int = view._skeleton.find_bone("forearm.L")
	var angles := []
	for share in [0.0, 0.5, 1.0]:
		view.main.share = share
		view._process(0.0)
		angles.append(view._drawn.get_bone_pose_rotation(hand))
	check("at 0 it is the frame before", angles[0].is_equal_approx(kept[1][hand]), angles)
	check("at 1 it is the last one", angles[2].is_equal_approx(kept[2][hand]), angles)
	check("half way it is half way", not kept[1][hand].is_equal_approx(kept[2][hand]) and near(angles[1].angle_to(angles[0]), angles[1].angle_to(angles[2]), 0.002), angles)
	view._between = false
	view._frames = [view._frames[-1], view._frames[-1]]
	check("all meshes hang on the skeleton that is drawn", view._meshes.all(func(m): return m.get_node(m.skeleton) == view._drawn))


## Online, frames are played again when a guess was wrong. If he ends up where he was anyway, nothing begins anew.
func test_frames_played_again() -> void:
	enter("bruno", -50.0)
	for i in 12:
		step(1.0)
	var left: float = view._flow.frames_left()
	f.pose.starts += 1
	view.replayed = true
	step(1.0)
	check("the same clip at the same place just goes on", view._flow.frames_left() <= maxf(left - 1.0, 0.0), [left, view._flow.frames_left()])


## A foot that stands on the floor before and after goes there without diving through it.
func test_feet_stay_above_the_floor() -> void:
	for id in CAST:
		enter(id)
		var low := 0.0
		var start := body()
		var floor_: float = minf(start[5].y, start[6].y)
		for i in 160:
			if i < 30: step(1.0)
			elif i < 50: step(0.0, -1.0)
			elif i >= 80 and i < 100: step(0.0, 0.0, S)
			elif i == 120: step(0.4, 0.0, A)
			else: step()
			if f.grounded:
				var now := body()
				low = minf(low, minf(now[5].y, now[6].y) - floor_)
		check("%s keeps his feet on the floor" % id, low > -1.0, low)


# --- What Bruno pulls out for his smashes ---

const TOOLS := {"usmash": "bat", "fsmash": "chair", "dsmash": "hammer"}


func _shown(tool: String) -> float:
	return view.bone(tool + ".R").basis.get_scale().x


func test_tools_come_and_go() -> void:
	var seen := {}
	for id in GameData.load_character("bruno").moves:
		var m: Dictionary = GameData.load_character("bruno").moves[id]
		enter("bruno")
		var clip: Dictionary = f.character.poses.clips.get(m.get("clip", id), {})
		if clip.is_empty() or id in ["fthrow", "bthrow", "uthrow", "dthrow", "pummel", "grab", "dash_grab"] or not m.has("hitboxes") or m.hitboxes.is_empty():
			continue
		f._chosen_move = id
		f._chosen_facing = 1
		f.change_state("attack")
		for i in int(m.frames) - 2:
			step()
			for tool in TOOLS.values():
				if _shown(tool) > 0.05:
					seen[id] = [tool] if not seen.has(id) or tool in seen[id] else seen[id] + [tool]
	check("he holds the right thing in each smash, and nothing in any other attack", seen == {"usmash": ["bat"], "fsmash": ["chair"], "dsmash": ["hammer"]}, seen)


## The hitboxes are where the thing is drawn, and so is the streak behind it, whichever way he faces.
func test_tools_are_drawn_where_they_hit() -> void:
	for id in TOOLS:
		for side in [1, -1]:
			enter("bruno")
			f.facing = side
			for i in 20:
				step()
			f._chosen_move = id
			f._chosen_facing = side
			f.change_state("attack")
			var m: Dictionary = f.character.moves[id]
			var off := 0.0
			var gap := 0.0
			for i in int(m.weapon.away) - 6:
				step()
				if f.state_frame < m.weapon.out + 5:
					continue
				var p: Vector2 = f.pose.point(TOOLS[id])
				var there: Vector3 = view._trail.held(TOOLS[id], 1) * 10.0 - Vector3(f.x, f.y, 0.0)
				if f.state_frame >= m.hitboxes[0].active[0] and f.state_frame <= m.hitboxes[0].active[1]:
					off = maxf(off, Vector2(there.x * side, there.y).distance_to(p))
				# The right fist is closed round it.
				gap = maxf(gap, view.bone("bat.R").origin.distance_to(view.bone("fist.R").origin) * 10.0)
			# He is drawn turned toward the camera a little, so what he swings toward it looks further along.
			check("%s, facing %d: the hitbox is on the thing itself" % [id, side], off < 4.5, off)
			check("...and it stays in his fist", gap < 4.0, gap)


## Struck in the middle of it, he does not go flying with a chair in his hand.
func test_tools_are_dropped_when_he_is_hit() -> void:
	for id in TOOLS:
		enter("bruno")
		f._chosen_move = id
		f._chosen_facing = 1
		f.change_state("attack")
		for i in 24:
			step()
		var before := _shown(TOOLS[id])
		f.take_hit(130.0, 45.0, 1, 6)
		step()
		while f.hitlag > 0:
			step()
		for i in 5:
			step()
		check("struck during his %s he lets go of it" % id, before > 0.9 and _shown(TOOLS[id]) < 0.05, [before, _shown(TOOLS[id]), f.state])
