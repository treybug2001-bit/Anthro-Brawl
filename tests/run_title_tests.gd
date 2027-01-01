extends SceneTree
## Starts the real game and looks at the main menu: how the game opens, the rows and the way through them, runs that wait,
## who is to be seen beside each row, and that nothing of it is left running once a match begins.

const Combat := preload("res://sim/combat.gd")
const GameData := preload("res://sim/game_data.gd")
const KEYS := -1

var main
var m
var t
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


func frames(n: int) -> void:
	for i in n:
		await process_frame


func names() -> Array:
	return m.rows().map(func(r): return r.text)


func at() -> String:
	return names()[m._row[m.screen]]


func choose(text: String) -> void:
	check("there is a row %s in %s" % [text, m.screen], text in names(), names())
	m.stand_on(text)
	m.act(KEYS, "ok")


func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await physics_frame
		await physics_frame


func _run() -> void:
	m = main.menus
	t = m.title_screen
	await frames(5)
	await _opening()
	await _rows()
	await _kept()
	await _scenes()
	await _training()
	await _further_in()
	await _punch()
	await _leaving()
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _opening() -> void:
	check("a script that starts the game does not have to wait for the logo", m.screen == "title", m.screen)
	main.sounds.played.clear()
	m.open("opening")
	check("nothing can be chosen yet", m.rows().is_empty())
	await frames(3)
	check("at first it is quiet", main.sounds.played.is_empty() and t._heard == 0, main.sounds.played)
	var heard := []
	for since in [t.FIRST_WORD, t.SECOND_WORD, t.TEARS + 0.05]:
		t._open_age = since + 0.001
		await frames(2)
		heard.append(t._heard)
	check("each word lands with a blow, and the claws with two", heard == [1, 2, 4] and "hit_heavy" in main.sounds.played and "hit_launch" in main.sounds.played and "hit_slash" in main.sounds.played, [heard, main.sounds.played])
	check("they come one after the other, and then it asks for a button", 0.0 < t.FIRST_WORD and t.FIRST_WORD + 0.3 < t.SECOND_WORD and t.SECOND_WORD + 0.3 < t.TEARS and t.TEARS < t.ASKS and t.ASKS < 3.0)
	m.act(KEYS, "down")
	check("anything at all leads on", m.screen == "title", m.screen)
	m.open("opening")
	await key(KEY_F7)
	check("also a key that does nothing else, and long before the logo is done", m.screen == "title" and main.devices.last_source == KEYS, m.screen)
	m.open("opening")
	var e := InputEventJoypadButton.new()
	e.device = 2
	e.button_index = JOY_BUTTON_RIGHT_SHOULDER
	e.pressed = true
	Input.parse_input_event(e)
	await frames(3)
	check("with a controller, the icons are those of the controller", m.screen == "title" and main.prompts.source() == 2, [m.screen, main.prompts.source()])
	main.devices.last_source = KEYS
	for name in ["logo", "anthro", "brawl", "claws"]:
		var picture: Texture2D = load("res://view/logo/%s.png" % name)
		check("the picture %s has the size of the logo" % name, picture.get_size() == t.LOGO.get_size(), picture.get_size())


func _rows() -> void:
	m.open("title")
	check("four big rows, and three small ones", names() == ["VERSUS", "SOLO", "ONLINE", "TRAINING", "REPLAYS", "OPTIONS", "QUIT"], names())
	check("each says what it is, beginning with a capital letter", m.rows().all(func(r): return r.hint != "" and r.hint[0] == r.hint[0].to_upper()))
	m.stand_on("VERSUS")
	var way := []
	for i in 5:
		m.act(KEYS, "down")
		way.append(at())
	check("down goes through the big ones to the small ones, and round again", way == ["SOLO", "ONLINE", "TRAINING", "REPLAYS", "VERSUS"], way)
	m.act(KEYS, "up")
	way = [at()]
	for what in ["right", "right", "right", "left"]:
		m.act(KEYS, what)
		way.append(at())
	check("the small ones stand side by side", way == ["REPLAYS", "OPTIONS", "QUIT", "REPLAYS", "QUIT"], way)
	m.act(KEYS, "up")
	check("and up from any of them is the last big one", at() == "TRAINING", at())
	m.act(KEYS, "right")
	check("a big one has nobody beside it", at() == "TRAINING", at())
	m.stand_on("ONLINE")
	choose("ONLINE")
	m.act(KEYS, "back")
	check("whoever comes back stands where he was", at() == "ONLINE", at())
	m.act(KEYS, "back")
	check("from the title there is no way back", m.screen == "title", m.screen)
	m.stand_on("SOLO")
	await frames(40)
	var rects: Dictionary = m._row_rects
	check("every row is on the screen, above the last line", rects.size() == 7 and rects.values().all(func(r): return r.position.x > 0.0 and r.end.y < m.size.y - 38.0), rects)
	check("none lies on another", range(7).all(func(i): return range(i).all(func(k): return not rects[i].intersects(rects[k]))), rects)
	check("the chosen one is larger", rects[1].size.y > rects[0].size.y * 1.4 and rects[1].size.x > rects[0].size.x, [rects[0], rects[1]])


func _kept() -> void:
	var solo = main.solo
	solo.kept = {"fighter": "trotter", "color": 1, "difficulty": solo.how.difficulties[1].id, "fight": 4, "score": 12300, "continues": 0, "lost": false}
	m.open("solo")
	m.open("title")
	check("a run that waits is at the top", names()[0] == "GO ON WITH THE ARCADE" and names().size() == 8, names())
	check("but nobody is pushed into it", at() != "GO ON WITH THE ARCADE", at())
	m.stand_on("VERSUS")
	m.act(KEYS, "up")
	check("it is one step up from the first row", at() == "GO ON WITH THE ARCADE", at())
	check("and shows who is on his way", t.scene_for("title") == "arcade" and t.scene.cast_of("arcade") == [{"id": "trotter", "color": 1}], t.scene.cast_of("arcade"))
	solo.survival_kept = {"fighter": "yuzu", "color": 0, "round": 11, "beaten": 14, "percent": 63.0}
	check("so does the other kind of run", names().slice(0, 2) == ["GO ON WITH THE ARCADE", "GO ON WITH SURVIVAL"], names())
	m.act(KEYS, "right")
	check("the two stand side by side", at() == "GO ON WITH SURVIVAL" and t.scene_for("title") == "survival", at())
	await frames(30)
	check("and both fit beside each other", not m._row_rects[0].intersects(m._row_rects[1]) and m._row_rects[1].end.x < 540.0, m._row_rects)
	m.act(KEYS, "down")
	check("down leads back to the first row", at() == "VERSUS", at())
	solo.kept = {}
	solo.survival_kept = {}
	t._stood_on = "GO ON WITH SURVIVAL"
	m.open("options")
	t._stood_on = "GO ON WITH SURVIVAL"
	m.open("title")
	check("once they are over, he stands on the first row", at() == "VERSUS" and t.scene_for("title") == "versus", at())


func _scenes() -> void:
	var s = t.scene
	m.picks[0].merge({"id": "bruno", "color": 2}, true)
	m.picks[1].merge({"id": "bruno", "color": 2}, true)
	m.stand_on("VERSUS")
	check("beside a real match stands whoever was picked last, in his colors", t.scene_for("title") == "versus" and s.cast_of("versus") == [{"id": "bruno", "color": 2}], s.cast_of("versus"))
	m.stand_on("SOLO")
	check("beside the solo modes the boss", t.scene_for("title") == "solo" and s.cast_of("solo")[0].id == "magnus", s.cast_of("solo"))
	m.stand_on("ONLINE")
	var two: Array = s.cast_of("online")
	check("beside online play two face to face, never in the same colors", t.scene_for("title") == "online" and two.size() == 2 and two[0].color != two[1].color, two)
	m.stand_on("TRAINING")
	check("beside the training always Halvard and Flak, whoever was picked last", t.scene_for("title") == "training" and s.cast_of("training") == [{"id": "halvard", "color": 0}, {"id": "flak", "color": 0}], s.cast_of("training"))
	for text in ["REPLAYS", "OPTIONS", "QUIT"]:
		m.stand_on(text)
		check("%s leaves the picture as it is" % text.capitalize(), t.scene_for("title") == "training", t.scene_for("title"))
	for id in main.data.settings.roster:
		m.picks[0].merge({"id": id, "color": 0}, true)
		m.stand_on("VERSUS")
		await frames(30)
		var it: Dictionary = s._scenes.versus
		check("%s stands there, and breathes" % id.capitalize(), it.cast[0].id == id and it.shown == 1.0 and it.root.visible and it.actors[0].player.is_playing(), [it.cast, it.shown])
		var head: Vector3 = it.actors[0].home + Vector3(0, 1, 0)
		check("%s has his feet at the edge of the picture, and his head in it" % id.capitalize(), it.actors[0].home.z < s._studio.camera.position.z - 2.5 and absf(it.actors[0].home.y) < 0.6, it.actors[0].home)
	m.stand_on("SOLO")
	await frames(3)
	check("the one before leaves while the next one waits", s._scenes.versus.shown < 1.0 and s.shown("solo") < 1.0, [s._scenes.versus.shown, s.shown("solo")])
	await frames(40)
	check("and then only the next one is there", s._scenes.versus.shown == 0.0 and not s._scenes.versus.root.visible and s.shown("solo") == 1.0)
	for i in 12:
		# Somebody in a hurry.
		m.act(KEYS, "down")
		await frames(2)
	await frames(50)
	check("whoever runs through the rows still gets the right picture in the end", s.wanted == t.scene_for("title") and s._scenes.keys().filter(func(k): return s._scenes[k].shown > 0.0) == [s.wanted], s.wanted)


## What Halvard shows, against what his sword really does.
func _training() -> void:
	var s = t.scene
	m.stand_on("SOLO")
	await frames(30)
	m.stand_on("TRAINING")
	var hit: Dictionary = GameData.load_character("halvard").moves.fsmash.hitboxes[0]
	var weight: float = GameData.load_character("flak").flat.weight
	var kb := Combat.knockback(hit.damage, hit.damage, weight, hit.kbg, hit.bkb)
	check("the numbers are the real ones", s.blow.damage == int(hit.damage) and s.blow.launch == roundi(kb) and s.blow.name == "Forward smash", s.blow)
	var clips := {}
	var farthest := 0.0
	var landed := 0
	var before := -1.0
	for i in 420:
		await process_frame
		if not s._scenes.has("training") or s.shown("training") < 1.0:
			continue
		var a: Array = s._scenes.training.actors
		clips[a[0].player.current_animation] = true
		farthest = maxf(farthest, a[1].holder.position.x - a[1].home.x)
		landed += int(s.since_blow >= 0.0 and before < 0.0)
		before = s.since_blow
	check("he strikes, again and again", landed >= 1 and clips.has("fsmash") and clips.has("idle"), [landed, clips.keys()])
	check("Flak flies out of the picture", farthest > 2.0, farthest)
	s._begin(s._scenes.training)
	s._round = s.ROUND - 0.06
	await frames(1)
	check("and is back in his place before the next blow", s._scenes.training.actors[1].holder.position.distance_to(s._scenes.training.actors[1].home) < 0.05)


func _further_in() -> void:
	m.stand_on("TRAINING")
	choose("TRAINING")
	check("the training has the lessons and the dummy", m.screen == "training" and names() == ["LESSONS", "FREE TRAINING", "BACK"], names())
	check("in front of the same picture", t.scene_for("training") == "training" and t.scene_for("lessons") == "training")
	choose("LESSONS")
	check("the lessons", m.screen == "lessons", m.screen)
	m.act(KEYS, "back")
	check("lead back to it", m.screen == "training" and at() == "LESSONS", [m.screen, at()])
	choose("FREE TRAINING")
	check("the dummy waits behind the fighter select", m.screen == "select" and m.picking_for == "training", m.screen)
	m.act(KEYS, "back")
	check("which leads back as well", m.screen == "training" and at() == "FREE TRAINING", [m.screen, at()])
	choose("BACK")
	check("and then the title", m.screen == "title" and at() == "TRAINING", m.screen)
	choose("OPTIONS")
	check("the options begin with the controls", names().slice(0, 2) == ["CONTROLS", "CHANGE CONTROLS"], names())
	await frames(40)
	check("all of them are on the screen", m._row_rects.size() == names().size() and m._row_rects.values().all(func(r): return r.end.y < m.size.y - 60.0), m._row_rects)
	m.act(KEYS, "back")
	choose("SOLO")
	check("the solo menu keeps the boss beside it", t.scene_for("solo") == "solo")
	m.act(KEYS, "back")
	for screen in ["solo", "online", "training", "lessons"]:
		m.go_to(screen)
		await frames(40)
		var all: Array = m._row_rects.values()
		check("the rows of %s are left of the fighters, and above the last line" % screen, all.size() == names().size() and all.all(func(r): return r.end.x < m.size.x * 0.49 and r.end.y < m.size.y - 60.0), all)
	m.open("title")


func _punch() -> void:
	m.stand_on("VERSUS")
	await frames(30)
	main.sounds.played.clear()
	m.act(KEYS, "ok")
	check("a big row is picked with a blow", "hit_light" in main.sounds.played and "menu_ok" in main.sounds.played, main.sounds.played)
	check("what was pressed flashes", m._pressed.has_area(), m._pressed)
	check("the next menu is there at once", m.screen == "select", m.screen)
	m.act(KEYS, "back")
	m.go_to("options")
	m.stand_on("SOUND")
	m.act(KEYS, "right")
	check("so does a value that is changed", m._age - m._pressed_at < 0.01)
	m.act(KEYS, "left")
	m.open("title")
	check("without a graphics card nothing is swept, and nothing breaks", not main.wipe.is_on() or RenderingServer.get_rendering_device() != null)


func _leaving() -> void:
	var s = t.scene
	await frames(5)
	check("the fight behind the title is out of focus", m._behind.visible)
	check("the fighters are drawn", s._studio.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS and s._studio.view.size != Vector2i(16, 16), s._studio.view.size)
	m.pick_fighters("versus")
	m.close()
	main.begin_versus(m.picks)
	await frames(3)
	check("in a match none of it is left running", s.wanted == "" and s._studio.view.render_target_update_mode == SubViewport.UPDATE_DISABLED and s._studio.view.size == Vector2i(16, 16) and not m._behind.visible, [s.wanted, s._studio.view.size])
	main._open_pause()
	m.go_to("options")
	await frames(3)
	check("nor in its pause menu", s.wanted == "" and not m._behind.visible)
	m.open("pause")
	main.to_title()
	await frames(20)
	check("on the title it is all there again", s.wanted != "" and s._studio.view.size != Vector2i(16, 16) and m._behind.visible, s.wanted)
	m.go_to("picture")
	await frames(3)
	check("where somebody sets the picture, he sees it as it is", not m._behind.visible)
