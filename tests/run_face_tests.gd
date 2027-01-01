extends "res://tests/combat_base.gd"
## Faces and skins: every fighter can move his face, shows what he feels at the right moment, and does not shine. Run:
##   Godot --headless --path . --script res://tests/run_face_tests.gd

const FighterView := preload("res://view/fighter_view.gd")
const Face := preload("res://view/face.gd")
const Wear := preload("res://view/skin.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
## Those with a face of their own whom nobody can pick.
const BOSSES := ["magnus"]
const G := Pad.GRAB
const FACE_BONES := ["jaw", "lid_up.L", "lid_up.R", "lid_low.L", "lid_low.R", "brow.L", "brow.R"]
const HURTS := ["wince", "pain", "dread"]

var _views: Array = []


## Models only come alive once the game is running, a moment after the start.
func _initialize() -> void:
	_begin.call_deferred()


func _begin() -> void:
	super._initialize()


## Enough of the game for two fighters to be drawn.
class Stage:
	func draw_position(q) -> Vector2: return Vector2(q.x, q.y)
	func frame_share() -> float: return 1.0
	func to_world(x: float, y: float) -> Vector3: return Vector3(x, y, 0.0) * 0.1
	func world_scale() -> float: return 0.1
	func to_screen(x: float, y: float) -> Vector2: return Vector2(x, -y)


## A fighter and his target, drawn.
func shown(id: String, gap := 11.0, target := "flak") -> void:
	for v in _views:
		v.free()
	_views.clear()
	who = id
	versus(gap, target)
	who = "flak"
	var stage := Stage.new()
	for q in [f, g]:
		var v = FighterView.new()
		v.main = stage
		v.fighter = q
		root.add_child(v)
		_views.append(v)


## One frame, simulated and drawn.
func show_frame(p = null, q = null) -> void:
	both(p, q)
	for v in _views:
		v.tick()


## How far a bone of the face has turned from the way the model is made, in degrees.
func turned(v, bone: String) -> float:
	var s: Skeleton3D = v._skeleton
	var b := s.find_bone(bone)
	return rad_to_deg(s.get_bone_pose(b).basis.get_rotation_quaternion().angle_to(s.get_bone_rest(b).basis.get_rotation_quaternion()))


func mouth(v) -> float:
	return Face.JAW_OPEN - turned(v, "jaw")


func test_everyone_has_a_face() -> void:
	for id in CAST + BOSSES:
		shown(id)
		var s: Skeleton3D = _views[0]._skeleton
		var wanted: Array = FACE_BONES + Face.eyes_of(id).get("slips", {}).keys()
		check("%s has every bone his face needs" % id, wanted.all(func(b): return s.find_bone(b) >= 0), wanted.filter(func(b): return s.find_bone(b) < 0))
		for i in 30:
			show_frame()
		# Dr. Trotter never quite stops smiling.
		check("...stands there with his eyes open and his mouth shut", turned(_views[0], "lid_up.L") > 15.0 and mouth(_views[0]) < (5.0 if id == "trotter" else 1.0), [turned(_views[0], "lid_up.L"), mouth(_views[0])])


func test_mouths_move_with_words() -> void:
	for id in CAST + BOSSES:
		shown(id)
		for i in 30:
			show_frame()
		var face = _views[0].face
		var shut := mouth(_views[0])
		face.talk = 1.0
		face._apply()
		var open := mouth(_views[0])
		face.talk = 0.0
		face._apply()
		var between := mouth(_views[0])
		check("%s opens his mouth when he speaks, and shuts it between the words" % id, open > shut + 8.0 and between < open - 8.0, [shut, open, between])


func test_every_state_has_a_mood() -> void:
	shown("flak")
	var face = _views[0].face
	var moods: Dictionary = Face.book().states
	var missing: Array = w.data.states.keys().filter(func(s): return not s.begins_with("_") and not moods.has(s) and not s in ["attack", "air_attack", "throw", "air_throw", "pummel", "gone"])
	check("every state has a mood of its own", missing.is_empty(), missing)
	var unknown: Array = moods.values().filter(func(m): return not face.knows(m))
	check("...and every one of those moods exists", unknown.is_empty(), unknown)


## Plays one attack at a close target and keeps what both faces did.
func trade(id: String, input, percent := 0.0) -> Dictionary:
	shown(id)
	g.percent = percent
	for i in 12:
		show_frame()
	var out := {"mine": {}, "his": {}, "first": "", "wait": 99, "widest": 0.0, "shut": true, "still": 0.0, "id": id}
	var since := -1
	var jaw := NAN
	show_frame(input)
	for i in 70:
		for e in w.events:
			if e.type == "hit" and since < 0:
				since = 0
				out.first = _views[1].face.mood
		var mine: String = _views[0].face.mood
		var his: String = _views[1].face.mood
		out.mine[mine] = int(out.mine.get(mine, 0)) + 1
		out.his[his] = int(out.his.get(his, 0)) + 1
		if since >= 0 and his in HURTS and out.wait == 99:
			out.wait = since
		if f.hitlag > 0:
			out.widest = maxf(out.widest, mouth(_views[0]))
			# A freeze must not leave him with the shut eyes his model is made with.
			out.shut = out.shut and turned(_views[0], "lid_up.L") < 8.0
			if not is_nan(jaw):
				out.still = maxf(out.still, absf(mouth(_views[1]) - jaw))
			jaw = mouth(_views[1]) if g.hitlag > 0 else NAN
		else:
			jaw = NAN
		if since >= 0:
			since += 1
		show_frame()
	return out


func test_attacks_and_blows_show() -> void:
	for id in CAST + BOSSES:
		var smash := trade(id, Pad.make(1, 0, A), 60.0)
		check("%s: his face winds up, then shouts with a smash attack" % id, smash.mine.has("windup") and (smash.mine.has("roar") or smash.mine.has("strike")), smash.mine)
		check("...with his mouth open and his eyes too while it lands", smash.widest > 6.0 and not smash.shut, [smash.widest, smash.shut])
		check("...the one who is hit shows it in the very frame of the blow", smash.first in HURTS, [smash.first, smash.wait])
		check("...and is in pain while he flies", smash.his.has("wince") and smash.his.has("pain"), smash.his)
		check("...with his face set hard during the freeze", smash.still < 0.01, smash.still)
		var jab := trade(id, Pad.make(0, 0, A))
		check("%s: a jab is hardly worth a shout" % id, not jab.mine.has("roar"), jab.mine)
		check("...but it does hurt, and passes", jab.first in HURTS and _views[1].face.mood in ["focus", "wince"], [jab.first, _views[1].face.mood])


func test_joy() -> void:
	for id in CAST:
		shown(id)
		g.percent = 90.0
		for i in 12:
			show_frame()
		show_frame(Pad.make(1, 0, A))
		var moods := {}
		for i in 170:
			show_frame()
			moods[_views[0].face.mood] = true
		check("%s enjoys sending somebody flying" % id, moods.has("grin"), moods.keys())
		check("...for a while", _views[0].face.mood == "focus", _views[0].face.mood)
	shown("flak", 90.0)
	f.pose.restless = true
	var seen_ := {}
	for i in int(w.data.animations.wait.after) + 100:
		show_frame()
		if f.pose.clip == "antic":
			seen_[_views[0].face.mood] = true
	check("a gesture has a face of its own", seen_.has("grin") and seen_.has("guard"), seen_.keys())


func test_other_feelings() -> void:
	shown("flak", 60.0)
	g.percent = 140.0
	for i in 40:
		show_frame()
	check("much damage tires him", _views[1].face.mood == "weary" and _views[0].face.mood == "focus", [_views[1].face.mood, _views[0].face.mood])
	for i in 20:
		show_frame(Pad.make(1, 0))
	check("he grits his teeth in a run", _views[0].face.mood == "rush", _views[0].face.mood)
	shown("talon")
	for i in 30:
		show_frame(Pad.make(0, 0, G) if i == 0 else null)
		if f.state == "hold":
			break
	for i in 3:
		show_frame()
	check("holding someone pleases him, and frightens the other", _views[0].face.mood == "grip" and _views[1].face.mood == "dread", [f.state, _views[0].face.mood, _views[1].face.mood])


func test_hats_and_glasses_come_loose() -> void:
	for q in [["halvard", "shades"], ["talon", "cap"], ["trotter", "mirror"]]:
		shown("flak", 11.0, q[0])
		g.percent = 90.0
		for i in 12:
			show_frame()
		var s: Skeleton3D = _views[1]._skeleton
		var b := s.find_bone(q[1])
		var place := s.get_bone_pose_position(b)
		var turned := s.get_bone_pose_rotation(b)
		var most := 0.0
		var tilt := 0.0
		show_frame(Pad.make(1, 0, A))
		for i in 60:
			show_frame()
			most = maxf(most, s.get_bone_pose_position(b).distance_to(place))
			tilt = maxf(tilt, rad_to_deg(s.get_bone_pose_rotation(b).angle_to(turned)))
		# The mirror sits on a hinge. It may tilt, but not leave its strap.
		check("a hard hit knocks the %s of %s loose" % [q[1], q[0]], tilt > 20.0 and most < 0.01 if q[1] == "mirror" else most > 0.02, [most, tilt])
		for i in 240:
			show_frame()
			if g.state == "wait" and i > 120:
				break
		g.percent = 0.0
		for i in 60:
			show_frame()
		var left := rad_to_deg(s.get_bone_pose_rotation(b).angle_to(turned))
		check("...and they are back in place afterwards", s.get_bone_pose_position(b).distance_to(place) < 0.002 and left < 2.0, [s.get_bone_pose_position(b).distance_to(place), left, g.state])


func test_nobody_shines() -> void:
	for id in CAST:
		shown(id)
		var bad := []
		var plain := []
		for m in _views[0]._meshes:
			for i in m.mesh.get_surface_count():
				var mat = m.get_surface_override_material(i)
				var kind: String = m.mesh.surface_get_material(i).resource_name
				if not mat is ShaderMaterial:
					plain.append(kind)
				elif kind != "Eye":
					var allowed: bool = Wear.SHEEN.has(kind)
					if mat.get_shader_parameter("rough") < (0.5 if allowed else 1.0) or mat.get_shader_parameter("shine") > (0.45 if allowed else 0.0):
						bad.append(kind)
					if mat.get_shader_parameter("skin") == null or mat.get_shader_parameter("relief") == null:
						plain.append(kind)
		check("%s wears his painted skin everywhere" % id, plain.is_empty(), plain)
		check("...and only his metal has any shine", bad.is_empty(), bad)


## Tall eyes are drawn out along an axis of the bone they sit on. If that leans, so do they, and both to the same side.
func test_tall_eyes_stand_upright() -> void:
	for id in CAST:
		if not Face.eyes_of(id).has("eye_tall"):
			continue
		shown(id)
		var s: Skeleton3D = _views[0]._skeleton
		var ups := []
		for side in ["L", "R"]:
			var axes := s.get_bone_global_rest(s.find_bone("socket." + side)).basis
			var up: Vector3 = (axes.x if absf(axes.x.y) > absf(axes.z.y) else axes.z).normalized()
			ups.append(up * signf(up.y))
		check("the tall eyes of %s stand upright" % id, ups.all(func(u): return u.y > 0.94), ups)
		check("...and are alike on both sides", ups[0].distance_to(ups[1] * Vector3(1, 1, -1)) < 0.02, ups)


## The same inputs give the same fight, drawn or not.
func test_faces_change_nothing() -> void:
	var ends := []
	for drawn in [false, true]:
		shown("yuzu", 14.0, "halvard")
		for i in 200:
			var p = Pad.make(1 if i % 40 < 12 else 0, 0, A if i % 17 == 0 else 0)
			var q = Pad.make(-1 if i % 31 < 9 else 0, 0, B if i % 53 == 0 else 0)
			if drawn:
				show_frame(p, q)
			else:
				both(p, q)
		ends.append([f.x, f.y, f.percent, f.state, g.x, g.y, g.percent, g.state])
	check("a fight ends the same whether faces are drawn or not", ends[0] == ends[1], ends)
	for v in _views:
		v.free()
	_views.clear()
