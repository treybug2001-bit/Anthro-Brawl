extends SceneTree
## The scenes of the Arcade: everybody has all of his, everything they need is there, and everything fits the screen. Run:
## Godot --headless --path . --script res://tests/run_scene_tests.gd
## How a scene is played, skipped and left is in tests/run_solo_tests.gd, and that each line is recorded in run_voice_tests.gd.

const GameData := preload("res://sim/game_data.gd")
const Scenes := preload("res://view/scenes.gd")
const Style := preload("res://view/style.gd")

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const BOSS := "magnus"

var main
var s
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	s = main.menus.run_screens.scenes
	for i in 10:
		await physics_frame
	_all_are_there()
	_everything_they_need()
	_it_fits()
	await _close_up()
	main.queue_free()
	for i in 10:
		await physics_frame
	OS.delay_msec(300)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _all_are_there() -> void:
	var arcade: Dictionary = GameData.load_json("res://data/arcade.json")
	for id in CAST:
		check("%s has something to say to his rival and to the boss" % id, s.has_talk("rival", id) and s.has_talk("boss", id))
		for kind in ["rival", "boss"]:
			var foe: String = BOSS if kind == "boss" else arcade.rivals[id]
			var who: Array = s.how[kind][id].map(func(l): return l.who)
			check("...%s: both speak, and nobody else" % kind, who.has(id) and who.has(foe) and who.all(func(w): return w in [id, foe]), [who, foe])
			check("...and the other one begins, and he has the last word", who[0] != who[-1], who)
		var shots: Array = s.how.ending[id]
		check("%s has an ending, with the lion and then without him" % id, shots.size() == 2 and shots[0].get("foe") == BOSS and not shots[1].has("foe"), shots.size())
		check("...and nobody speaks who is not in the picture", shots.all(func(x): return x.lines.all(func(l): return l.has("tell") or l.who in [id, x.get("foe", "")])))
	check("before the other fights they just fight", not ["duel", "tag", "crowd", "mirror"].any(func(k): return CAST.any(func(id): return s.has_talk(k, id))))


func _everything_they_need() -> void:
	var faces: Dictionary = GameData.load_json("res://data/faces.json")
	var wrong := []
	for id in CAST:
		for kind in ["rival", "boss", "ending"]:
			for shot in s._shots_of(kind, id):
				if shot.has("stage") and not ResourceLoader.exists("res://data/stages/%s.json" % shot.stage) and not FileAccess.file_exists("res://data/stages/%s.json" % shot.stage):
					wrong.append([id, kind, shot.stage])
				if shot.has("hat") and shot.hat != BOSS and not faces.fighters[shot.hat].has("hat"):
					wrong.append([id, kind, "hat", shot.hat])
				if shot.has("foe_clip") and not GameData.load_character(shot.foe).poses.clips.has(shot.foe_clip):
					wrong.append([id, kind, shot.foe_clip])
				for l in shot.lines:
					if l.has("tell"):
						continue
					if not faces.moods.has(l.get("face", "focus")):
						wrong.append([id, kind, "face", l.face])
					if l.get("clip", "") != "" and not GameData.load_character(l.who).poses.clips.has(l.clip):
						wrong.append([id, kind, "clip", l.clip])
	check("all stages, hats, faces and gestures exist", wrong.is_empty(), wrong)
	for id in CAST:
		# A marshal always stands like that.
		if id != "talon":
			check("%s can stand at ease" % id, faces.fighters[id].has("ease") and GameData.load_character(id).poses.clips[faces.fighters[id].ease.clip].frames >= faces.fighters[id].ease.to, faces.fighters[id].get("ease"))


func _it_fits() -> void:
	var wrong := []
	for id in CAST:
		for kind in ["rival", "boss", "ending"]:
			for shot in s._shots_of(kind, id):
				for l in shot.lines:
					var letters: int = Scenes.LETTERS - (3 if l.has("tell") else 0)
					var text: String = l.get("tell", l.get("say", ""))
					var rows: Array = Scenes.in_lines(text, letters)
					if rows.size() > 2 or " ".join(rows) != text or rows.any(func(r): return Style.width(r, letters, Style.bold()) > Scenes.WIDE):
						wrong.append([id, kind, rows])
	check("every sentence fits on two lines", wrong.is_empty(), wrong)
	var two: Array = Scenes.in_lines("By morning every paper wrote about the lion. Not one of them wrote about a wolf.", Scenes.LETTERS - 3)
	check("and none of them leaves a word alone", two.size() == 2 and two[1].length() > two[0].length() * 0.5, two)


## The camera comes close, and nobody's head, horns or hat are cut off.
func _close_up() -> void:
	var p = main.portraits
	for who in [["flak", "flak"], ["bruno", "bruno"], ["trotter", "trotter"], [BOSS, BOSS], [BOSS, "flak"], ["halvard", BOSS], ["talon", BOSS], ["yuzu", BOSS]]:
		p.close_up(0, who[0], 0, "idle", who[1])
		await process_frame
		var set_: Dictionary = p._live[0]
		var skeleton: Skeleton3D = set_.face._skeleton
		var head: Vector3 = set_.holder.get_child(0).transform * (skeleton.get_parent().transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin)
		var top: float = set_.camera.position.y + set_.camera.position.z * tan(deg_to_rad(set_.camera.fov * 0.5))
		check("%s with the hat of %s on is in the picture" % who, top - head.y > 0.55 and top - head.y < 1.6, top - head.y)
		check("...and it is on the right head", (set_.hat != null) == (who[0] == who[1] and who[0] != BOSS) and (set_.bare >= 0) == (who[0] == BOSS and who[1] != BOSS), [set_.hat, set_.bare])
	var n: int = p._live[0].holder.get_child(0).find_children("*", "BoneAttachment3D", true, false).size()
	p.live(0, "yuzu", 0)
	await process_frame
	check("the next picture is an ordinary one", p._live[0].view.size == p.BODY_SIZE and p._live[0].hat == null, n)
