extends SceneTree
## The stages in the real game: choosing one, what is drawn, and whether it matches what the fighters stand on.
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_stage_view_tests.gd [-- picture|menu]

const KEYS := -1
const KEPT := "user://test_choices.json"

var main
var m
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " + what if ok else "  FAIL  %s   got: %s" % [what, got])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func choose(text: String) -> void:
	var at: int = m.rows().map(func(r): return r.text).find(text)
	check("there is a row %s in %s" % [text, m.screen], at >= 0, m.screen)
	m._row[m.screen] = maxi(at, 0)
	m.act(KEYS, "ok")


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(3)
	m = main.menus
	var part := OS.get_cmdline_user_args()
	if part.is_empty() or "picture" in part:
		await _what_is_drawn()
		await _movers_follow()
	if part.is_empty() or "menu" in part:
		await _stage_select()
		await _random_stages()
		await _changing_stage()
		_remembering()
	_shapes.clear()
	main.queue_free()
	await frames(20)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


# --- The picture and the simulation ---

## How high the model reaches on the plane of play at this x, from above, or -INF. In game units.
func _top(model: Node3D, x: float, from: float, to: float) -> float:
	var best := -INF
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if n.name.begins_with("StageFar") or n.name.begins_with("StageCity") or n.name.begins_with("StageLeaf"):
			continue
		var t: TriangleMesh = _shapes[n.mesh]
		var into: Transform3D = n.global_transform.affine_inverse()
		var hit := t.intersect_segment(into * main.to_world(x, from), into * main.to_world(x, to))
		if not hit.is_empty():
			best = maxf(best, (n.global_transform * hit.position).y / main.world_scale())
	return best


var _shapes := {}


## What the eye sees as floor is the floor, and it ends where the floor ends.
func _what_is_drawn() -> void:
	for id in main.data.settings.stages:
		main.show_stage(id)
		await frames(3)
		var model: Node3D = main.stage_view._built[id].root.get_child(0)
		for n in model.find_children("*", "MeshInstance3D", true, false):
			_shapes[n.mesh] = n.mesh.generate_triangle_mesh()
		var w = main.world
		var off := []
		for i in w.surfaces.size():
			var s: Dictionary = w.surfaces[i]
			for k in 21:
				var x := lerpf(s.left + 0.4, s.right - 0.4, k / 20.0)
				# There are gaps between boards.
				var top := maxf(_top(model, x - 0.13, s.y + 6.0, s.y - 6.0), _top(model, x + 0.13, s.y + 6.0, s.y - 6.0))
				if absf(top - s.y) > 0.35:
					off.append([i, x, top - s.y])
			for x in [s.left - 0.8, s.right + 0.8]:
				if _top(model, x, s.y + 6.0, s.y - 3.0) > -INF:
					off.append([i, x, "goes on past the end"])
		check("%s: every floor is drawn where it is, and as long as it is" % id, off.is_empty(), off.slice(0, 4))
		check("...with a picture for the menu", m._card_of(id).picture.get_size() == Vector2(480, 270))
		check("...and the camera and the lights know which one it is", main.camera_rig.blast == w.data.stage.blast and main.stage_view._key.is_inside_tree())


func _movers_follow() -> void:
	main.stage_choice = "rooftop"
	main.begin_training("flak", "yuzu")
	await frames(2)
	var movers: Dictionary = main.stage_view._built.rooftop.movers
	check("three platforms of the model can move", movers.size() == 3, movers.size())
	var worst := 0.0
	var way := 0.0
	var before: float = movers[2].position.x
	for n in 700:
		await process_frame
		for i in 3:
			var s: Dictionary = main.world.surfaces[1 + i]
			worst = maxf(worst, movers[i].position.distance_to(main.to_world((s.left + s.right) * 0.5, s.y)))
		way += absf(movers[2].position.x - before)
		before = movers[2].position.x
	check("they are drawn right where the simulation has them", worst < 0.05, worst)
	check("...and go somewhere", way > 5.0, way)
	main.paused = true
	await frames(3)
	var still: Vector3 = movers[2].position
	await frames(10)
	check("they stand still while the game is paused", movers[2].position == still)
	main.paused = false


# --- Choosing one ---

func _stage_select() -> void:
	main.stage_choice = "airstrip"
	main.to_title()
	m.picks[0].source = KEYS
	m.pick_fighters("versus")
	m.picks[0].id = "flak"
	m.picks[1].id = "talon"
	m._touched = true
	for i in 3:
		m.act(KEYS, "ok")
	check("after the fighters comes the stage", m.screen == "stage", m.screen)
	check("...and opens on the last one", main.data.stage.id == "airstrip" and m._stage_at == 0)
	check("...with the real stage behind it, and nobody on it", main.sightseeing and main.world.fighters.is_empty())
	await frames(10)
	m.act(KEYS, "right")
	await frames(5)
	check("right goes to the next one, and shows it", main.data.stage.id == "springs" and main.stage_view._shown == "springs", main.data.stage.id)
	m.act(KEYS, "right")
	var from: float = main.world.surfaces[1].y
	await frames(200)
	check("platforms move there already", main.world.surfaces[1].y != from and main.stage_view._shown == "rooftop")
	m.act(KEYS, "back")
	check("back leads to the fighters", m.screen == "select" and not m.picks[0].ready)
	for i in 3:
		m.act(KEYS, "ok")
	check("...where only a pick counts as a choice", main.stage_choice == "airstrip" and main.data.stage.id == "airstrip", main.stage_choice)
	m.act(KEYS, "left")
	m.act(KEYS, "left")
	m.act(KEYS, "ok")
	await frames(3)
	check("ok starts the match right there", main.mode == "versus" and main.data.stage.id == "rooftop" and main.stage_choice == "rooftop" and not main.sightseeing, [main.mode, main.data.stage.id])
	var starts: Array = main.data.stage.starts
	check("...with both on their marks", main.world.fighters[0].x == starts[0][0] and main.world.fighters[1].x == starts[1][0])
	check("...and the blast lines of that stage", main.world.blast.right == 212.0 and main.camera_rig.blast.right == 212.0)
	main.rematch()
	check("a rematch stays there", main.data.stage.id == "rooftop")
	check("only one stage is in the scene", main.stage_view.get_child_count() == 1, main.stage_view.get_child_count())
	await frames(200)
	check("the match runs", main.world.versus.phase == "play" and main.world.frame > 190, main.world.frame)


func _random_stages() -> void:
	main.stage_choice = ""
	var seen := {}
	var twice := 0
	for i in 12:
		var before: String = main.data.stage.id
		main.rematch()
		seen[main.data.stage.id] = true
		twice += int(main.data.stage.id == before)
	check("random brings every stage, never the same one twice in a row", seen.size() == 3 and twice == 0, [seen.keys(), twice])
	main.to_title()
	m.picking_for = "versus"
	m._from.stage = "select"
	m.open("stage")
	check("the menu then opens on the question mark", m._stages()[m._stage_at] == "", m._stage_at)
	var first: String = main.data.stage.id
	for i in 130:
		await process_frame
	check("...and shows one after the other", main.data.stage.id != first, first)


func _changing_stage() -> void:
	main.stage_choice = "springs"
	main.rules.set_length = 3
	main.begin_versus(m.picks)
	await frames(2)
	main.wins = [1, 0]
	main.world.versus.winner = 0
	main.world.versus.ended_by = "stocks"
	m.open("results")
	m._screen_age = 1.0
	choose("CHANGE STAGE")
	check("the results lead to the stages", m.screen == "stage" and main.data.stage.id == "springs", m.screen)
	m.act(KEYS, "right")
	m.act(KEYS, "ok")
	await frames(2)
	check("...and the set goes on where it was", main.mode == "versus" and main.wins == [1, 0] and main.data.stage.id == "rooftop", [main.wins, main.data.stage.id])
	main._open_pause()
	choose("CHANGE STAGE")
	m.act(KEYS, "left")
	m.act(KEYS, "ok")
	await frames(2)
	check("from the pause menu it is a new match", main.mode == "versus" and main.wins == [0, 0] and main.data.stage.id == "springs" and not main.paused, [main.wins, main.data.stage.id])
	main.rules = main.data.rules.duplicate()
	main.begin_training("halvard", "yuzu")
	main._switch_character()
	main._open_pause()
	choose("CHANGE STAGE")
	m.act(KEYS, "right")
	m.act(KEYS, "ok")
	await frames(2)
	check("training moves house with whoever is there", main.mode == "training" and main.world.fighters[0].character.id == "talon" and main.world.fighters[1].character.id == "yuzu" and main.data.stage.id == "rooftop",
		[main.mode, main.world.fighters.map(func(f): return f.character.id), main.data.stage.id])


func _remembering() -> void:
	main.choices_path = KEPT
	for id in ["springs", ""]:
		main.stage_choice = id
		main.keep_choices()
		main.stage_choice = "airstrip"
		main._recall_choices()
		check("the stage is remembered: %s" % (id if id != "" else "random"), main.stage_choice == id, main.stage_choice)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEPT))
	main.choices_path = ""
