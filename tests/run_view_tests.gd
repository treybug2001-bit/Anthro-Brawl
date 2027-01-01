extends "res://tests/base.gd"
## How fighters are drawn: parts that swing, and Flak's mirror image. Run:
##   Godot --headless --path . --script res://tests/run_view_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
## Those nobody can pick. They are drawn like everybody else.
const BOSSES := ["magnus"]
const FighterView := preload("res://view/fighter_view.gd")
const SwingTrail := preload("res://view/swing_trail.gd")


## Models only come alive once the game is running, a moment after the start.
func _initialize() -> void:
	_begin.call_deferred()


func _begin() -> void:
	super._initialize()


## Enough of the game for a fighter to be drawn.
class Stage:
	func draw_position(q) -> Vector2: return Vector2(q.x, q.y)
	func frame_share() -> float: return 1.0
	func to_world(x: float, y: float) -> Vector3: return Vector3(x, y, 0.0) * 0.1
	func world_scale() -> float: return 0.1
	func to_screen(x: float, y: float) -> Vector2: return Vector2(x, -y)


## Runs and draws, and returns where these bones were on every frame, seen from where he stands.
func draw(id: String, side: int, frames: int, plan: Callable) -> Dictionary:
	who = id
	fresh(-30.0 * side)
	f.facing = side
	var view = FighterView.new()
	view.main = Stage.new()
	view.fighter = f
	root.add_child(view)
	var out := {"places": [], "steps": 0.0, "view": view}
	var last := NAN
	for i in frames:
		var p: Vector2 = plan.call(i)
		go(p.x * side, p.y)
		view.tick()
		var now := []
		for b in ["hand.L", "hand.R", "foot.L", "foot.R", "head", "ear2.L", "ear2.R", "scarf3"]:
			if view._skeleton.find_bone(b) >= 0:
				now.append(view.bone(b).origin)
		out.places.append(now)
		var x: float = view._model.global_position.x
		if not is_nan(last):
			out.steps = maxf(out.steps, absf(x - last))
		last = x
	return out


func test_mirrored() -> void:
	# Stand, run, turn back in a run, stop.
	var plan := func(i: int) -> Vector2: return Vector2(0.0 if i < 20 or i > 76 else (1.0 if i < 44 else -1.0), 0.0)
	var right := draw("flak", 1, 150, plan)
	var left := draw("flak", -1, 150, plan)
	var worst := 0.0
	var when := []
	for i in 150:
		for k in right.places[i].size():
			var off: float = (left.places[i][k] * Vector3(-1, 1, 1)).distance_to(right.places[i][k])
			if off > worst:
				worst = off
				when = [i, k]
	check("nobody fell off in this test", f.grounded and right.places.size() == 150, f.state)
	check("facing left Flak is drawn as his own mirror image, ears and scarf too", worst < 0.02, [worst, when])
	check("...and so are his meshes, lit from the right side", left.view._meshes.all(func(m): return "cull_back" in m.get_surface_override_material(0).shader.code), left.view._side)
	check("...with the model never jumping, so nothing whips about in a turn", right.steps < 0.4 and left.steps < 0.4, [right.steps, left.steps])
	# Back and forth on the spot. Any slower and he runs, and a running turn takes him off the stage in the end.
	var again := func(i: int) -> Vector2: return Vector2(1.0 if i / 9 % 2 == 0 else -1.0, 0.0)
	var dance := draw("flak", 1, 206, again)
	var apart: float = (dance.view._meshes[0].global_position - dance.view.global_position).length()
	check("after many turns he is still drawn where he is", apart < 0.001 and dance.steps < 0.4, [apart, dance.steps])
	check("his meshes are flipped only while he faces left", (dance.view._meshes[0].global_transform.basis.determinant() < 0.0) == (f.facing < 0), f.facing)
	for r in [right, left, dance]:
		r.view.free()
	for id in ["halvard", "talon", "yuzu", "bruno", "trotter"]:
		var other := draw(id, -1, 40, plan)
		check("%s still turns around instead" % id, other.view._side > 0.0 and other.view._meshes[0].global_transform.basis.determinant() > 0.0)
		other.view.free()
	who = "flak"


## The sword on the screen has to be where its hits are, also in the frame a move leaves the ground and
## changes from one animation to another. He is drawn turned toward the camera a little, so a cut that comes from
## the side is up to nine units off.
func test_sword_is_drawn_where_it_hits() -> void:
	for q in [["uspecial", Vector2(0, 1)], ["nspecial", Vector2(0, 0)], ["sspecial", Vector2(1, 0)], ["dspecial", Vector2(0, -1)]]:
		who = "halvard"
		fresh(-30.0)
		f.facing = 1
		var view = FighterView.new()
		view.main = Stage.new()
		view.fighter = f
		root.add_child(view)
		var worst := 0.0
		var when := 0
		var lit := 0.0
		for i in 40:
			go(q[1].x if i == 0 else 0.0, q[1].y if i == 0 else 0.0, Pad.SPECIAL if i == 0 or q[0] == "nspecial" else 0)
			view.tick()
			lit = maxf(lit, maxf(view.blade_light.power, view.blade_light.ready_glow))
			if f.move_id != q[0] or (f.hitboxes.is_empty() and not f.special.stands_ready() and f.special.wound < 5):
				continue
			var drawn: Vector3 = view.blade_light.at(1.0) * 10.0
			var tip: Vector2 = f.body_point("tip")
			var off := Vector2(drawn.x - tip.x, drawn.y - tip.y).length()
			if off > worst:
				worst = off
				when = f.state_frame
		check("%s: the point of the sword is drawn where it hits" % q[0], worst > 0.0 and worst < 9.5, [worst, when])
		check("...and the blade shines when it should", (lit > 0.0) == (q[0] in ["nspecial", "dspecial"]), lit)
		view.free()
	who = "flak"


## Bones that swing are looked up by name, and a wrong name would leave them stiff without a word.
func test_swinging_parts_exist() -> void:
	var found := {}
	for id in CAST + BOSSES:
		var model: Node = load("res://models/%s.glb" % id).instantiate()
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
		for i in FighterView.CLOTH.size():
			var c: Array = FighterView.CLOTH[i]
			if skeleton.find_bone(c[0]) >= 0 and skeleton.find_bone(c[1]) >= 0:
				found[i] = found.get(i, []) + [id]
		if id == "flak":
			for bone in ["palm.L", "palm.R", "fist.L", "fist.R", "gun.R"]:
				check("Flak has %s" % bone, skeleton.find_bone(bone) >= 0)
		if id == "bruno":
			for bone in ["palm.L", "palm.R", "fist.L", "fist.R", "grip.L", "grip.R", "bat.R", "chair.R", "hammer.R"]:
				check("Bruno has %s" % bone, skeleton.find_bone(bone) >= 0)
		if id == "trotter":
			for part in [["curl1", "hips"], ["tuft1", "head"], ["mirror", "head"]]:
				var on := skeleton.get_bone_parent(skeleton.find_bone(part[0]))
				check("Dr. Trotter's %s hangs on his %s" % part, on >= 0 and skeleton.get_bone_name(on) == part[1], on)
		model.free()
	for i in FighterView.CLOTH.size():
		check("somebody has %s to swing" % FighterView.CLOTH[i][0], found.has(i))
	check("Flak's ears are among them", "flak" in found.get(1, []) and "flak" in found.get(2, []), found)


## Fur and folds are only looks, but they may neither cost too much nor stick out of him like a part he can be hit on.
func test_bodies_stay_in_bounds() -> void:
	for id in CAST + BOSSES:
		var model: Node = load("res://models/%s.glb" % id).instantiate()
		var full := 0
		var far := 0
		for part in model.find_children("*", "MeshInstance3D"):
			for i in part.mesh.get_surface_count():
				var surface := RenderingServer.mesh_get_surface(part.mesh.get_rid(), i)
				full += surface.index_count / 3
				var least: int = surface.index_count / 3
				for level in surface.get("lods", []):
					least = mini(least, level.index_data.size() / (2 if surface.vertex_count <= 65535 else 4) / 3)
				far += least
		check("%s has no more than 650,000 triangles" % id, full > 100000 and full < 650000, full)
		# A boss is the only one of his kind in the ring, and the locks of a mane are hard to leave out.
		check("...and hardly any from afar", far > 0 and far < full * (0.05 if id in BOSSES else 0.04), far)
		model.free()
	var code: String = load("res://view/fighter.gdshader").code
	for light in ["edge_light", "shade_light"]:
		var found := RegEx.create_from_string("uniform float %s = ([0-9.]+);" % light).search(code)
		check("%s is on for everybody" % light, found != null and float(found.get_string(1)) > 0.0)


## In his up special Flak is drawn flying fist first, whichever way he goes. The pose stands still while he flies, so this
## also shows that a new clip is faded in all the way even then.
func test_flight_follows_the_fist() -> void:
	for side in [1, -1]:
		for way in [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0)]:
			who = "flak"
			fresh(0.0)
			f.facing = side
			var view = FighterView.new()
			view.main = Stage.new()
			view.fighter = f
			root.add_child(view)
			var worst := 0.0
			var seen := 0
			var flown := 0
			for i in 80:
				var before := Vector2(f.x, f.y)
				go(0.0 if i == 0 else way.x, 1.0 if i == 0 else way.y, Pad.SPECIAL if i == 0 else 0)
				view.tick()
				var moved := Vector2(f.x, f.y) - before
				if f.pose.clip != "uspecial_fly" or moved.length() < 0.5:
					continue
				flown += 1
				if flown < 8:
					continue
				var arm: Vector3 = view.bone("hand.L").origin - view.bone("hips").origin
				worst = maxf(worst, rad_to_deg(absf(Vector2(arm.x, arm.y).angle_to(moved))))
				seen += 1
			check("facing %d, flying %s: his fist is drawn ahead of him" % [side, way], seen > 5 and worst < 22.0, [seen, worst])
			view.free()


## Halvard's fist never lets go of the hilt: the sword keeps its length and its angle to the forearm in every frame of
## every animation he has.
func test_sword_stays_in_his_hand() -> void:
	var model: Node = load("res://models/halvard.glb").instantiate()
	root.add_child(model)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer")[0]
	var blade: Array = GameData.load_character("halvard").blade
	var hand := skeleton.find_bone("hand.R")
	var elbow := skeleton.find_bone("forearm.R")
	var guard := Vector3(blade[0][0], blade[0][1], blade[0][2])
	var point := Vector3(blade[1][0], blade[1][1], blade[1][2])
	var sizes := []
	var angles := []
	var loose := ""
	for clip in player.get_animation_list():
		player.play(clip)
		var long := player.get_animation(clip).length
		for i in 25:
			player.seek(long * i / 24.0, true)
			var at := skeleton.get_bone_global_pose(hand)
			var sword := at * point - at * guard
			sizes.append(sword.length())
			angles.append(rad_to_deg(sword.angle_to(at.origin - skeleton.get_bone_global_pose(elbow).origin)))
			if absf(sizes[-1] - sizes[0]) > 0.02 or absf(angles[-1] - angles[0]) > 3.0:
				loose = "%s %d/24" % [clip, i]
	check("the sword is as long in every pose", sizes.max() - sizes.min() < 0.02, [sizes.min(), sizes.max(), loose])
	check("...and his wrist stays straight", angles.max() - angles.min() < 3.0, [angles.min(), angles.max(), loose])
	model.free()


## Every point an attack trails has to know the joint behind it, and he has to have both.
func test_every_trail_can_be_drawn() -> void:
	var bad := []
	var trails := 0
	for id in CAST:
		var c: Dictionary = GameData.load_character(id)
		for move in c.moves:
			var limbs: Array = c.moves[move].get("trail", []).map(func(t): return t[0])
			for box in c.moves[move].get("hitboxes", []):
				if box.get("at", "").get_basename() in SwingTrail.JOINT:
					limbs.append(box.at)
			for limb in limbs:
				trails += 1
				var joint: String = SwingTrail.JOINT.get(limb.get_basename(), "?")
				var side: String = "." + limb.get_extension() if limb.get_extension() else ""
				if limb in SwingTrail.WEAPONS:
					continue
				if not c.poses.index.has(limb) or not c.poses.index.has(joint + side):
					bad.append([id, move, limb, joint + side])
	check("all %d trails hang on something" % trails, bad.is_empty() and trails > 100, bad)
