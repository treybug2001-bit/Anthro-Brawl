extends "res://tests/base.gd"
## What bodies do by themselves: feet that hold on to the floor, jumps he leans into, landings with weight, hips that go
## before the fist and heads that follow the opponent. Run:
##   Godot --headless --path . --script res://tests/run_manner_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const FighterView := preload("res://view/fighter_view.gd")
const Flow := preload("res://view/flow.gd")
const Manners := preload("res://view/manners.gd")
const A := Pad.ATTACK

var view


func _initialize() -> void:
	_begin.call_deferred()


func _begin() -> void:
	super._initialize()


class Stage:
	func draw_position(q) -> Vector2: return Vector2(q.x, q.y)
	func frame_share() -> float: return 1.0
	func to_world(x: float, y: float) -> Vector3: return Vector3(x, y, 0.0) * 0.1
	func world_scale() -> float: return 0.1


func watch(facing := 1) -> void:
	if view:
		view.free()
	f.facing = facing
	view = FighterView.new()
	view.main = Stage.new()
	view.fighter = f
	root.add_child(view)


func enter(id: String, px := 0.0, facing := 1) -> void:
	who = id
	fresh(px)
	watch(facing)
	for i in 20:
		step()


func step(x := 0.0, y := 0.0, held := 0) -> void:
	go(x, y, held)
	view.tick()


## A part of the body as it is drawn, seen from where he stands, in game units. x is ahead of him.
func part(bone: String) -> Vector3:
	var p: Vector3 = view.bone(bone).origin * 10.0 - Vector3(f.x, f.y, 0.0)
	return Vector3(p.x * f.facing, p.y, p.z)


## The ball of a foot on the floor, in the world.
func ball(side: String) -> Vector3:
	var i := 0 if side == "L" else 1
	var foot: Transform3D = view.bone("foot." + side)
	var rest: Transform3D = view._flow.rest_of_foot(i)
	return foot * (rest.affine_inverse() * (rest.origin + Vector3(view._gait._toe, -rest.origin.y, 0.0))) * 10.0


## How fast the feet that stand slide over the floor, as a share of how fast he goes, and how far a leg is from too long.
func slide(stick: float, wait: int, frames: int) -> Dictionary:
	for i in wait:
		step(stick)
	var was := {}
	var far := 0.0
	var gone := 0.0
	var longest := 0.0
	var low := INF
	var steps := 0
	for i in frames:
		var from: float = f.x
		step(stick)
		for k in 2:
			var side: String = ["L", "R"][k]
			var now := ball(side)
			low = minf(low, view.bone("foot." + side).origin.y * 10.0)
			if view._gait.stands[k]:
				if was.has(side):
					far += absf(now.x - was[side].x)
					gone += absf(f.x - from)
				else:
					steps += 1
				was[side] = now
			else:
				was.erase(side)
			longest = maxf(longest, view.bone("thigh." + side).origin.distance_to(view.bone("foot." + side).origin) / view._flow.leg_length())
	return {"slides": far / maxf(gone, 0.001), "longest": longest, "steps": steps, "low": low, "counted": gone}


func test_feet_hold_on() -> void:
	for id in CAST:
		var bad := {}
		var worst := 0.0
		for way in [1, -1]:
			for stick in [0.35, 0.55, 0.72]:
				enter(id, -60.0 * way, way)
				var got := slide(stick * way, 30, 60)
				worst = maxf(worst, got.slides)
				# It was 0.75 to 0.9 when they glided. What is left is mostly the sole rolling off.
				if f.state != "walk" or got.slides > 0.30 or got.longest > 1.001 or got.steps < 2 or got.low < view._gait._ankle * 10.0 - 0.6:
					bad["walk %s" % (stick * way)] = [f.state, got]
			enter(id, -75.0 * way, way)
			var ran := slide(1.0 * way, 26, 26)
			worst = maxf(worst, ran.slides)
			if f.state != "run" or ran.slides > 0.30 or ran.steps < 1 or ran.low < view._gait._ankle * 10.0 - 0.6:
				bad["run %d" % way] = [f.state, ran]
		check("%s puts his feet down and they stay there" % id, bad.is_empty(), [worst, bad])


## With somebody on his hands his feet still take steps, but the hands stay where the simulation has them.
func test_walking_with_a_load() -> void:
	who = "bruno"
	fresh(-20.0)
	watch()
	f._set_state("carry_walk", 0)
	var slid := 0.0
	var gone := 0.0
	var off := 0.0
	var was := {}
	for i in 60:
		f.state = "carry_walk"
		f.vx = 0.6
		f.x += 0.6
		f.pose.update()
		w.frame += 1
		f.pose.updated = w.frame
		view.tick()
		if i < 20:
			continue
		for k in 2:
			var side: String = ["L", "R"][k]
			if view._gait.stands[k] and was.has(side):
				slid += absf(ball(side).x - was[side])
				gone += 0.6
			was[side] = ball(side).x
			if not view._gait.stands[k]:
				was.erase(side)
		var hand := part("hand.L")
		view._flow.show("carry_walk", f.pose.time / 60.0, false)
		off = maxf(off, hand.distance_to(part("hand.L")))
	check("his feet hold on to the floor with a load too", view._playing == "carry_walk" and gone > 5.0 and slid / gone < 0.3, [view._playing, gone, slid / maxf(gone, 0.01)])
	check("...and his hands stay under it", off < 0.6, off)


## The floor itself can be on its way.
func test_walking_on_a_moving_platform() -> void:
	var tried := 0
	for way in [1, -1]:
		who = "talon"
		fresh()
		var d = GameData.new()
		d.load_all()
		d.settings.input_buffer_frames = 0
		d.use_stage("rooftop")
		w = World.new(d)
		f = w.add_fighter(GameData.load_character(who))
		var on := -1
		for i in 600:
			w.step([Pad.make()])
			on = -1
			for k in w.surfaces.size():
				if absf(w.surfaces[k].get("dx", 0.0)) > 0.05:
					on = k
			if on >= 0:
				break
		if on < 0:
			continue
		f.x = (w.surfaces[on].left + w.surfaces[on].right) / 2.0 - 8.0 * way
		f._stand_on(on)
		f.y = w.surfaces[on].y
		watch(way)
		var was := {}
		var slid := 0.0
		var gone := 0.0
		var carried := 0.0
		for i in 30:
			step(0.45 * way)
			if not f.grounded or f.surface != on:
				break
			carried += absf(w.surfaces[on].dx)
			for k in 2:
				var side: String = ["L", "R"][k]
				if not view._gait.stands[k]:
					was.erase(side)
					continue
				if was.has(side) and i > 12:
					slid += absf(ball(side).x - was[side] - w.surfaces[on].dx)
					gone += absf(f.vx)
				was[side] = ball(side).x
		tried += 1
		check("on a platform that moves his feet hold on to it, going %d" % way, carried > 1.0 and gone > 2.0 and slid / gone < 0.3, [carried, gone, slid / maxf(gone, 0.01)])
	check("there is such a platform", tried == 2, tried)


## Somebody faster takes longer steps, and quicker ones.
func test_steps_fit_the_speed() -> void:
	for id in CAST:
		var pace := []
		for stick in [0.35, 0.72]:
			enter(id, -60.0)
			var got := slide(stick, 30, 70)
			pace.append(got.steps)
		check("%s takes quicker steps when he hurries" % id, pace[1] > pace[0], pace)


func jump_pose(x: float, tall: bool, frames: int) -> Array:
	enter(who)
	for i in frames:
		step(x if i > 3 else 0.0, 0.0, J if i < (12 if tall else 2) else 0)
	return ["head", "chest", "hips", "hand.L", "hand.R", "foot.L", "foot.R"].map(part)


func test_leaning_into_a_jump() -> void:
	for id in CAST:
		who = id
		var up := jump_pose(0.0, true, 18)
		var ahead := jump_pose(1.0, true, 18)
		var back := jump_pose(-1.0, true, 18)
		# How far the head is ahead of the feet.
		var tilt := func(p: Array) -> float: return p[0].x - (p[5].x + p[6].x) / 2.0
		check("%s leans the way he jumps" % id, tilt.call(ahead) > tilt.call(up) + 0.8 and tilt.call(back) < tilt.call(up) - 0.5, [tilt.call(back), tilt.call(up), tilt.call(ahead)])
		var hop := jump_pose(0.0, false, 12)
		up = jump_pose(0.0, true, 12)
		var most := 0.0
		for k in up.size():
			most = maxf(most, up[k].distance_to(hop[k]))
		check("...and a hop looks different from a jump", most > 0.12, most)


func test_leaning_is_left_behind() -> void:
	for id in CAST:
		who = id
		jump_pose(1.0, true, 20)
		check("%s leans in the air" % id, absf(view._manners._lean) > 0.4, view._manners._lean)
		f.take_hit(60.0, 45.0, 1, 6)
		while f.hitlag > 0:
			step()
		for i in 4:
			step()
		check("...and not at all when he is struck", absf(view._manners._lean) + absf(view._manners._trail) < 0.15, [view._manners._lean, view._manners._trail])


## What can be hit is on the clip. What is seen may not be far from it.
func test_drawn_close_to_what_can_be_hit() -> void:
	for id in CAST:
		who = id
		var far := {}
		for x in [1.0, -1.0]:
			for frames in [14, 20, 28]:
				jump_pose(x, true, frames)
				var drawn := ["head", "chest", "hips", "foot.L", "foot.R"].map(part)
				view._flow.write(view._flow.turns())
				var made := ["head", "chest", "hips", "foot.L", "foot.R"].map(part)
				for k in drawn.size():
					far[k] = maxf(far.get(k, 0.0), drawn[k].distance_to(made[k]))
		check("%s: head, chest and hips stay near their hurtboxes" % id, far[0] < 1.6 and far[1] < 1.0 and far[2] < 0.5 and far[3] < 3.4 and far[4] < 3.4, far)


## How far his hips go down when he lands at this share of his fastest fall.
func landing(share: float) -> float:
	fresh()
	air(0.0, 14.0)
	watch()
	for i in 4:
		f.y = 14.0
		f.vy = -share * a.fast_fall_speed
		f.fast_falling = share > 0.9
		step()
	var low := INF
	for i in 40:
		if not f.grounded:
			f.vy = -share * a.fast_fall_speed
		step()
		if f.grounded:
			low = minf(low, part("hips").y)
	return view._flow._hips_at(view._flow._clips.land, 10.0).y * 10.0 - low


func test_landings_have_weight() -> void:
	for id in CAST:
		who = id
		var deep := [landing(0.55), landing(0.8), landing(1.0)]
		var crouch: float = (view._flow._hips_at(view._flow._clips.land, 10.0).y - view._flow._hips_at(view._flow._clips.crouch, 0.0).y) * 10.0
		check("%s goes down deeper the harder he lands" % id, deep[0] < deep[1] - 0.2 and deep[1] < deep[2] - 0.2, deep)
		check("...as deep as in a crouch when he falls as fast as he can", deep[2] > crouch * 0.8 and deep[2] < crouch * 1.5, [deep, crouch])
		var feet := minf(part("foot.L").y, part("foot.R").y)
		check("...and his feet stay on the floor", absf(feet - view._gait._ankle * 10.0) < 0.5, feet)


## Half of the way into the blow, in frames, for the turns of one bone.
func half_way(turns: Array) -> float:
	var steps := []
	for i in range(1, turns.size()):
		steps.append(turns[i].angle_to(turns[i - 1]))
	var all: float = steps.reduce(func(p, q): return p + q, 0.0)
	var sum := 0.0
	for i in steps.size():
		if sum + steps[i] >= all / 2.0:
			return i + (all / 2.0 - sum) / maxf(steps[i], 0.0001)
		sum += steps[i]
	return 0.0


func test_the_body_goes_first() -> void:
	for id in Manners.BODY_FIRST:
		enter(id)
		var flow: Flow = view._flow
		var earlier := 0
		var tried := 0
		var off := 0.0
		var turned := 0.0
		for move in ["ftilt", "fsmash", "usmash", "dsmash", "fair", "dair"]:
			var m: Dictionary = f.character.moves[move]
			var first := 999
			for h in m.hitboxes:
				first = mini(first, int(h.active[0]))
			var clip: String = m.get("clip", move)
			var hips := [[], []]
			var head := [[], []]
			var there := []
			for led in 2:
				flow.forget()
				flow.set_style(1.0, first if led else 0)
				flow.begin(clip, 0.0, 0.0, 0.0, not move.ends_with("air"))
				for t in first + 1:
					flow.show(clip, t / 60.0)
					hips[led].append(flow.whole(flow.turns(), flow.find("hips")))
					head[led].append(flow.whole(flow.turns(), flow.find("head")))
				there.append(flow.turns())
			for t in first + 1:
				turned = maxf(turned, rad_to_deg(head[0][t].angle_to(head[1][t])))
			for k in there[0].size():
				off = maxf(off, rad_to_deg(there[0][k].angle_to(there[1][k])))
			tried += 1
			if half_way(hips[1]) < half_way(hips[0]) - 0.1:
				earlier += 1
		check("%s: the hips go sooner than they did" % id, earlier >= tried - 1, [earlier, tried])
		check("...he is exactly where he was when it hits", off < 0.1, off)
		check("...and his eyes stay where they were", turned < 1.0, turned)


## Which way the face points, seen from the model.
func face() -> Vector3:
	var flow: Flow = view._flow
	var k: int = flow.find("head")
	var q := Quaternion.IDENTITY
	while k >= 0:
		q = view._skeleton.get_bone_pose_rotation(flow._bones[k]) * q
		k = flow.above(k)
	return q * flow.whole_at_rest(flow.find("head")).inverse() * Vector3.RIGHT


func test_heads_follow() -> void:
	for id in CAST:
		for side in [1, -1]:
			var looks := {}
			for at in {"level": [26.0, 0.0], "above": [6.0, 34.0], "below": [18.0, -24.0], "behind": [-26.0, 0.0]}:
				var way: Array = {"level": [26.0, 0.0], "above": [6.0, 34.0], "below": [18.0, -24.0], "behind": [-26.0, 0.0]}[at]
				who = id
				fresh()
				var o = w.add_fighter(GameData.load_character("halvard"))
				watch(side)
				for i in 40:
					o.x = way[0] * side
					o.y = way[1]
					w.step([Pad.make(), Pad.make()])
					o.x = f.x + way[0] * side
					o.y = way[1]
					view.tick()
				looks[at] = face()
				if at == "behind":
					# To the camera: whoever plays can see his face.
					looks.camera = view._to_camera()
				view.free()
				view = null
			var high := func(v: Vector3) -> float: return rad_to_deg(asin(clampf(v.y, -1.0, 1.0)))
			var up: float = high.call(looks.above) - high.call(looks.level)
			var down: float = high.call(looks.below) - high.call(looks.level)
			check("%s, facing %d, looks up and down at him" % [id, side], up > 15.0 and up < 45.0 and down < -5.0 and down > -25.0, [up, down])
			var round_: float = rad_to_deg(Vector2(looks.level.x, looks.level.z).angle_to(Vector2(looks.behind.x, looks.behind.z))) * signf(looks.camera)
			check("...and over his shoulder, toward the camera", round_ > 15.0 and round_ < 50.0, round_)


func test_heads_mind_their_own_business() -> void:
	who = "bruno"
	fresh()
	var o = w.add_fighter(GameData.load_character("flak"))
	watch()
	var stay := func() -> void:
		o.x = f.x + 4.0
		o.y = f.y + 34.0
		o.vy = 0.0
	for i in 40:
		stay.call()
		w.step([Pad.make(), Pad.make()])
		view.tick()
	check("he looks up at him", view._manners._pitch > 20.0, view._manners._pitch)
	f._chosen_move = "ftilt"
	f._chosen_facing = 1
	f.change_state("attack")
	var first: int = f.character.moves.ftilt.hitboxes[0].active[0]
	while f.state_frame < first:
		stay.call()
		w.step([Pad.make(), Pad.make()])
		view.tick()
	check("...but where he strikes when he strikes", absf(view._manners._pitch) < 4.0, view._manners._pitch)
	view.jump()
	check("somewhere else all of a sudden he starts anew", view._manners._pitch == 0.0 and view._gait._clip == "", view._manners._pitch)


## Looking at it all changes nothing in the fight.
func test_the_fight_is_the_same() -> void:
	var ends := []
	for seen in [false, true]:
		who = "yuzu"
		fresh()
		if seen:
			watch()
		for i in 200:
			go(1.0 if i % 90 < 40 else -0.5, 0.0, J if i % 50 < 6 else (A if i % 50 == 20 else 0))
			if seen:
				view.tick()
		ends.append([f.x, f.y, f.vx, f.vy, f.state, f.pose.clip, f.pose.time])
	check("he ends up in the same place, seen or not", ends[0] == ends[1], ends)
