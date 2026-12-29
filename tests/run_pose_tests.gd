extends "res://tests/base.gd"
## Do bodies hang together: feet under their knees, and nobody frozen in the middle of an attack. Run:
##   Godot --headless --path . --script res://tests/run_pose_tests.gd

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
## He waits in these on purpose, or cannot be seen: the counter, the wind-up of the flight, the vanishing.
const WAITS := {"halvard": ["dspecial"], "flak": ["uspecial"], "yuzu": ["uspecial"]}

var skeleton: Skeleton3D
var player: AnimationPlayer
var model: Node


## Models only come alive once the game is running, a moment after the start.
func _initialize() -> void:
	_begin.call_deferred()


func _begin() -> void:
	super._initialize()


func enter(id: String) -> void:
	if model:
		model.free()
	model = load("res://models/%s.glb" % id).instantiate()
	root.add_child(model)
	skeleton = model.find_children("*", "Skeleton3D")[0]
	player = model.find_children("*", "AnimationPlayer")[0]


## How far the foot points past the knee above it, in degrees round the shin. -1 while the leg is too straight, or the foot too much in line with it, to tell.
func twist(side: String) -> float:
	var at := func(b: String) -> Transform3D: return skeleton.get_bone_global_pose(skeleton.find_bone(b + "." + side))
	var hip: Vector3 = at.call("thigh").origin
	var knee: Vector3 = at.call("shin").origin
	var ankle: Vector3 = at.call("foot").origin
	var thigh := (knee - hip).normalized()
	var shin := (ankle - knee).normalized()
	if thigh.angle_to(shin) < deg_to_rad(28.0):
		return -1.0
	# Blender's bones run along their own y axis.
	var foot: Vector3 = at.call("foot").basis.y.normalized()
	var flat := foot - shin * foot.dot(shin)
	if flat.length() < 0.45:
		return -1.0
	return rad_to_deg(flat.angle_to(thigh - shin * thigh.dot(shin)))


## The most a foot is twisted in a clip for three pictures or longer.
func worst(clip: String) -> float:
	player.play(clip)
	var most := 0.0
	for side in ["L", "R"]:
		var last := [0.0, 0.0, 0.0]
		for i in int(player.current_animation_length * 60.0) + 1:
			player.seek(i / 60.0, true)
			last = [last[1], last[2], twist(side)]
			most = maxf(most, last.min())
	return most


func test_stances() -> void:
	for id in CAST:
		enter(id)
		var bad := {}
		for clip in ["idle", "crouch", "shield", "walk"]:
			if player.has_animation(clip) and worst(clip) > 50.0:
				bad[clip] = worst(clip)
		check("%s stands with his feet under his knees" % id, bad.is_empty(), bad)


func test_attacks() -> void:
	for id in CAST:
		enter(id)
		var bad := {}
		var seen := 0
		var moves: Dictionary = GameData.load_character(id).moves
		for move in moves:
			var clip: String = moves[move].get("clip", move)
			if player.has_animation(clip):
				seen += 1
				var most := worst(clip)
				if most > 75.0:
					bad[clip] = most
		check("%s keeps his feet under his knees in all his attacks" % id, seen > 15 and bad.is_empty(), [seen, bad])


## Something goes on moving in every attack from the first picture to the last.
func test_nobody_freezes() -> void:
	for id in CAST:
		var who_ := GameData.load_character(id)
		var bad := {}
		for move in who_.moves:
			var clip: Dictionary = who_.poses.clips.get(who_.moves[move].get("clip", move), {})
			if clip.is_empty() or move in WAITS.get(id, []):
				continue
			var still := 0
			var most := 0
			for k in range(1, clip.keys.size()):
				var gone := 0.0
				for i in clip.keys[k].size():
					gone = maxf(gone, absf(clip.keys[k][i] - clip.keys[k - 1][i]))
				still = 0 if gone / clip.step >= 0.05 else still + int(clip.step)
				most = maxi(most, still)
			if most > 8:
				bad[move] = most
		check("%s never freezes in an attack" % id, bad.is_empty(), bad)
