extends SceneTree
## Rumble and the picture settings, in the real game. Orders to the motors are written down instead of sent, so
## no controller in the room moves.
##
## Run with "-- rumble" or "-- picture", or with nothing for both.

const Menus := preload("res://view/menus.gd")
const DeviceInput := preload("res://view/device_input.gd")
const GameData := preload("res://sim/game_data.gd")
const KEYS := -1
const CHOICES := "user://feel_test_%s.json"

var main
var m
var r
## [[device, weak, strong, seconds], ...]
var orders: Array = []
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var parts := Array(OS.get_cmdline_user_args())
	if parts.is_empty():
		parts = ["rumble", "picture"]
	for part in parts:
		await _open(part)
		if part == "rumble":
			await _rumble()
		else:
			await _picture()
		await _close()
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _open(part: String) -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = CHOICES % part
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.choices_path))
	r = main.rumble
	r.send = func(device, weak, strong, seconds): orders.append([device, weak, strong, seconds])
	root.add_child(main)
	m = main.menus
	await frames(10)


func _close() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.choices_path))
	main.choices_path = ""
	main.queue_free()
	await frames(20)
	# The sound thread needs a moment of real time to let go of the last song.
	OS.delay_msec(200)
	await frames(2)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func row(text: String) -> Dictionary:
	var at: int = m.rows().find_custom(func(one): return one.text == text)
	m._row[m.screen] = maxi(at, 0)
	return m.rows()[at] if at >= 0 else {}


func turn(text: String, way := "right") -> String:
	row(text)
	m.act(KEYS, way)
	return row(text).get("value", "")


# --- Rumble ---

func event(type: String, more: Dictionary) -> void:
	var e := {"type": type, "x": 0.0, "y": 0.0}
	e.merge(more)
	main.world.events = [e]
	r.tick()
	main.world.events = []


func hit(victim: int, damage := 10.0, doomed := false) -> void:
	event("hit", {"victim": victim, "attacker": 1 - victim, "damage": damage, "doomed": doomed})


## The strongest order each device got: {device: [weak, strong]}
func most() -> Dictionary:
	var out := {}
	for o in orders:
		var before: Array = out.get(o[0], [0.0, 0.0])
		out[o[0]] = [maxf(before[0], o[1]), maxf(before[1], o[2])]
	return out


## Lets everything die down and starts a new list.
func calm() -> void:
	r.stop()
	orders.clear()


## A match with the first two controllers, standing still so that only what the test says is felt.
func match_of_two() -> void:
	m.close()
	main.begin_versus([{"id": "flak", "source": 0, "level": 5}, {"id": "talon", "source": 1, "level": 5}])
	main.devices.set("seats", [[KEYS, 0, 2], [1]])
	main.set_physics_process(false)
	for f in main.world.fighters:
		r._seen[f.index] = f.state_count
	main.devices._touch(1)
	main.devices._touch(0)
	calm()


func _rumble() -> void:
	var states := GameData.load_json("res://data/states.json")
	var known: Array = states.get("states", states).keys()
	check("every state in the file is one of the game", r.how.states.keys().all(func(s): return s in known), r.how.states.keys().filter(func(s): return not s in known))
	check("...and leads to something that can be felt", r.how.states.values().all(func(k): return r.how.kinds.has(k)))
	await frames(60)
	check("the fight behind the title is not felt", orders.is_empty(), orders.size())

	match_of_two()
	hit(1)
	await frames(2)
	var felt := most()
	check("a hit is felt by both", felt.has(0) and felt.has(1), felt)
	check("...and much more by the one who takes it", felt[1][1] > felt[0][1] * 1.8, felt)
	check("each order ends by itself before long", orders.all(func(o): return o[3] <= 0.5), orders)
	await frames(90)
	check("it dies down", orders[-1][1] == 0.0 and orders[-1][2] == 0.0, orders[-1])
	var last := {}
	for o in orders:
		last[o[0]] = o
	check("...for both of them", last.values().all(func(o): return o[1] == 0.0 and o[2] == 0.0), last)
	var done: int = orders.size()
	await frames(30)
	check("...and then there is silence", orders.size() == done, orders.size() - done)

	calm()
	hit(1, 4.0)
	await frames(2)
	var small: float = most()[1][1]
	calm()
	hit(1, 20.0)
	await frames(2)
	check("a strong hit is felt more than a weak one", most()[1][1] > small + 0.2, [small, most()[1][1]])
	calm()
	hit(1, 200.0)
	hit(1, 200.0)
	await frames(2)
	check("no order is ever more than all there is", orders.all(func(o): return o[1] <= 1.0 and o[2] <= 1.0), most())

	calm()
	main.data.settings.rumble = 10
	hit(1)
	await frames(2)
	var full: float = most()[1][1]
	calm()
	main.data.settings.rumble = 3
	hit(1)
	await frames(2)
	check("the option makes it weaker", most()[1][1] < full * 0.45 and most()[1][1] > 0.0, [full, most()])
	calm()
	main.data.settings.rumble = 0
	hit(1, 20.0, true)
	event("ko", {"victim": 0})
	await frames(4)
	check("...and off is off", orders.is_empty(), orders)
	main.data.settings.rumble = 7

	calm()
	hit(0, 15.0, true)
	await frames(2)
	check("a hit that does not decide the match is a hit like any other", most()[0][1] < 0.7, most())
	calm()
	main.world.versus.stocks = [1, 1]
	hit(0, 15.0, true)
	await frames(2)
	check("the last one shakes both with all there is", most()[0][1] >= 0.7 and most()[1][1] >= 0.7, most())
	calm()
	event("ko", {"victim": 0})
	await frames(2)
	check("a knockout is felt most by whoever is out", most()[0][1] > most()[1][1] * 1.5, most())

	for one in [["shield", {"victim": 0, "damage": 12.0}, [0]], ["counter", {"fighter": 1}, [1]], ["clash", {"fighters": [0, 1]}, [0, 1]]]:
		calm()
		event(one[0], one[1])
		await frames(2)
		check("%s reaches the right hands" % one[0], most().keys().size() == one[2].size() and one[2].all(func(d): return most().has(d)), most())
	calm()
	event("clash", {"small": true})
	await frames(2)
	check("needles that meet are not felt", orders.is_empty(), orders)

	for state in r.how.states:
		calm()
		main.world.fighters[0].state = state
		main.world.fighters[0].state_count += 1
		r.tick()
		r.tick()
		await frames(2)
		check("%s is felt once, and only by him" % state, most().keys() == [0] and most()[0].max() > 0.0, most())
	calm()
	main.world.fighters[0].state = "wait"
	main.world.fighters[0].charge = 5
	r.tick()
	await frames(2)
	var early: float = most()[0][0]
	calm()
	main.world.fighters[0].charge = 55
	r.tick()
	await frames(2)
	check("a smash attack hums while it is charged, more and more", early > 0.0 and most()[0][0] > early, [early, most()])
	main.world.fighters[0].charge = 0

	# Whose hands?
	calm()
	main.devices._touch(2)
	hit(0)
	await frames(2)
	check("only the controller touched last shakes, not the other one of the same player", most().has(2) and not most().has(0), most())
	calm()
	main.devices._touch(KEYS)
	hit(0)
	await frames(2)
	check("whoever plays on the keyboard leaves no controller buzzing on the table", most().keys() == [1], most())
	main.devices._touched.clear()
	calm()
	hit(0)
	await frames(2)
	check("...nor one nobody has touched", orders.is_empty(), most())
	main.devices._touch(0)
	main.devices._touch(1)
	main.cpus[1] = main.Cpu.new(1, 3, 1)
	calm()
	hit(1)
	await frames(2)
	check("the computer needs no controller", most().keys() == [0], most())
	main.cpus[1] = null

	# When it has to stop.
	calm()
	hit(0, 20.0)
	await frames(2)
	main.paused = true
	await frames(2)
	check("a pause stops it at once", orders[-1][1] == 0.0 and orders[-1][2] == 0.0 and r._pulses.is_empty(), orders[-1])
	main.paused = false
	hit(0, 20.0)
	await frames(2)
	r.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("so does another window in front", orders[-1][1] == 0.0 and r._told.is_empty(), orders[-1])
	orders.clear()
	hit(0)
	await frames(3)
	check("...and nothing comes while it is there", orders.is_empty(), orders)
	r.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	hit(0)
	await frames(2)
	check("...but afterwards", not orders.is_empty())
	calm()
	main.set_physics_process(true)

	# Training, lessons and online.
	main.begin_training("flak", "talon")
	main.set_physics_process(false)
	main.devices.set("seats", [[0], [1]])
	await frames(2)
	calm()
	hit(1)
	await frames(2)
	check("the dummy in training has no hands", most().keys() == [0], most())
	main.set_physics_process(true)
	main.begin_lesson("attacks")
	main.set_physics_process(false)
	main.devices.set("seats", [[0], []])
	calm()
	hit(1)
	await frames(2)
	check("lessons are felt", most().keys() == [0], most())
	calm()
	main.show_step()
	hit(1)
	await frames(2)
	check("...but not while the computer shows something", orders.is_empty(), orders)
	main.set_physics_process(true)
	main.begin_online("airstrip", ["flak", "talon"], [{}, {}], 1, [0, 0])
	main.set_physics_process(false)
	main.devices.set("seats", [[], [0]])
	calm()
	hit(1)
	await frames(2)
	check("online everybody feels only his own side", most().keys() == [0] and most()[0][1] > 0.3, most())
	main.set_physics_process(true)

	# The option.
	main.to_title()
	m.go_to("options")
	calm()
	main.devices._touch(0)
	check("the option goes down", turn("RUMBLE", "left") == "6")
	await frames(3)
	check("...and lets you feel how much that is", most().has(0) and most()[0][1] > 0.2, most())
	calm()
	main.devices._touch(KEYS)
	turn("RUMBLE", "right")
	await frames(3)
	check("...only with a controller in hand", orders.is_empty(), orders)
	check("the hint says what it does", "0 to 10" in row("RUMBLE").hint, row("RUMBLE").hint)
	for i in 12:
		turn("RUMBLE", "left")
	check("it goes down to off and stays there", row("RUMBLE").value == "Off" and main.data.settings.rumble == 0, row("RUMBLE").value)
	main.data.settings.rumble = 4.0
	main._recall_choices()
	check("it is remembered", main.data.settings.rumble == 0, main.data.settings.rumble)


# --- Picture ---

func _picture() -> void:
	var p = main.picture
	var s: Dictionary = main.data.settings
	var view: Viewport = root.get_viewport()
	check("at first it is automatic, and as good as it gets", s.picture == "auto" and p.level() == "high", [s.picture, p.level()])
	check("...with everything on", view.msaa_3d == Viewport.MSAA_4X and view.scaling_3d_scale == 1.0 and main.stage_view._env.ssao_enabled and main.stage_view._env.glow_enabled and main.stage_view._key.shadow_enabled)
	for level in p.how.order:
		var l: Dictionary = p.how.levels[level]
		check("%s says something about everything" % level, p.PARTS.all(func(part): return l.has(part)) and p.how.edges.has(l.edges) and p.how.shadows.has(l.shadows) and p.how.light.has(l.light), l)

	m.go_to("options")
	row("PICTURE")
	m.act(KEYS, "ok")
	check("the options lead to it", m.screen == "picture", m.screen)
	await frames(3)
	check("the frame rate can be seen there", main.frame_counter.visible and main.frame_counter.text().ends_with("fps"))
	check("the quality can be turned to low", turn("QUALITY") == "Low", row("QUALITY").value)
	check("...which does less of everything", is_equal_approx(view.scaling_3d_scale, 0.7) and view.msaa_3d == Viewport.MSAA_DISABLED and view.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA and not main.stage_view._env.ssao_enabled and not main.stage_view._env.glow_enabled)
	check("...and the rows say so", row("SHARPNESS").value == "70%" and row("SHADOWS").value == "Plain" and row("LIGHT").value == "Plain", [row("SHARPNESS").value, row("SHADOWS").value])
	for stage in s.stages:
		main.show_stage(stage)
		check("%s is lit the same way" % stage, not main.stage_view._env.glow_enabled and main.stage_view._key.shadow_enabled)
	check("the heads in the cards are drawn less often", main.portraits._every == 4 and main.portraits._cards[0].view.msaa_3d == Viewport.MSAA_DISABLED)
	check("medium and high follow", turn("QUALITY") == "Medium" and turn("QUALITY") == "High", row("QUALITY").value)
	check("high is what it was", view.msaa_3d == Viewport.MSAA_4X and view.scaling_3d_scale == 1.0 and main.stage_view._env.ssao_enabled)

	turn("QUALITY", "left")
	check("changing one part makes it your own", turn("SHADOWS", "left") == "Off" and row("QUALITY").value == "Your own", [row("SHADOWS").value, row("QUALITY").value])
	check("...and leaves the others as they were", row("EDGES").value == "Smooth" and row("LIGHT").value == "With glow" and not main.stage_view._key.shadow_enabled, [row("EDGES").value, row("LIGHT").value])
	turn("QUALITY", "left")
	turn("QUALITY", "right")
	check("your own mix is still there after a look at another", row("SHADOWS").value == "Off" and row("EDGES").value == "Smooth", row("SHADOWS").value)
	for i in 9:
		turn("SHARPNESS", "left")
	check("sharpness has a floor", row("SHARPNESS").value == "50%", row("SHARPNESS").value)
	for i in 9:
		turn("SHARPNESS", "right")
	check("...and a ceiling", row("SHARPNESS").value == "100%", row("SHARPNESS").value)
	check("the frame limit can be set", turn("FRAME LIMIT") == "60 a second" and Engine.max_fps == 60, Engine.max_fps)
	turn("FRAME LIMIT", "left")
	check("...and taken away", Engine.max_fps == 0 and row("FRAME LIMIT").value == "None", Engine.max_fps)
	turn("WAIT FOR THE SCREEN")
	turn("SHOW THE FRAME RATE")
	m.act(KEYS, "back")
	await frames(40)
	check("back leads to the options, and the counter stays if asked to", m.screen == "options" and main.frame_counter.visible, m.screen)
	var rects: Array = m._row_rects.values()
	check("every row fits above the foot of the screen, with room for the line below", rects.size() == m.rows().size() and rects.all(func(r): return r.end.y + 30 < m.size.y - 38) and rects.all(func(r): return r.size.y > 28), rects)

	# The next time.
	var before := {}
	for key in ["picture", "sharpness", "edges", "shadows", "light", "frame_limit", "vsync", "show_frame_rate"]:
		before[key] = s[key]
	for key in before:
		s[key] = GameData.load_json("res://data/settings.json")[key]
	main._recall_choices()
	p._clean()
	check("all of it is remembered", before.keys().all(func(key): return s[key] == before[key]), [before, s])
	s.merge({"picture": "best", "edges": "9x", "shadows": "", "light": "sun", "sharpness": 900, "frame_limit": 7, "picture_found": "?"}, true)
	p._clean()
	check("nonsense in the file does no harm", s.picture == "auto" and s.edges == "4x" and s.shadows == "fine" and s.light == "full" and s.sharpness == 100 and s.frame_limit == 0 and s.picture_found == "high", s)

	# Automatic. It is told how long each picture took and how busy the graphics card was.
	p.set_process(false)
	p.choose("auto")
	_watch(p, 600, 1.0 / 144.0, 3.0)
	check("a fast computer keeps everything", p.level() == "high", p.level())
	_watch(p, 300, 1.0 / 30.0, 2.0)
	check("if something else is slow, a plainer picture would not help", p.level() == "high", p.level())
	_watch(p, 300, 1.0 / 60.0, 15.0)
	check("busy but in time is fine", p.level() == "high", p.level())
	p.look_again()
	_watch(p, 20, 1.0 / 20.0, 40.0)
	check("the first second does not count, as everything is new then", p.level() == "high", p.level())
	_watch(p, 40, 1.0 / 20.0, 40.0)
	check("a slow one goes down a level", p.level() == "medium" and view.msaa_3d == Viewport.MSAA_2X, p.level())
	check("...and the menu tells which", _value("QUALITY") == "Automatic, medium", _value("QUALITY"))
	_watch(p, 60, 1.0 / 30.0, 25.0)
	check("...or two within seconds", p.level() == "low", p.level())
	_watch(p, 400, 1.0 / 20.0, 40.0)
	check("lower than low there is nothing", p.level() == "low" and not p.is_watching(), p.level())
	check("what it has found is kept", JSON.parse_string(FileAccess.get_file_as_string(main.choices_path)).options.picture_found == "low")
	p.choose("high")
	_watch(p, 400, 1.0 / 20.0, 40.0)
	check("a level chosen by hand stays, however slow", p.level() == "high", p.level())
	s.picture = "auto"
	s.picture_found = "low"
	p._ready()
	check("the next start tries one better, in case it was only a bad day", p.level() == "medium", p.level())
	p.choose("auto")
	check("picking automatic again starts from the top", p.level() == "high", p.level())
	var prints := GameData.fingerprints()
	p.choose("low")
	check("none of this keeps two games apart online", GameData.fingerprints() == prints)
	p.choose("auto")
	main.to_title()
	await frames(3)
	p.look_again()
	_watch(p, 120, 1.0 / 40.0, 12.0)
	check("a little too busy does not count while the menus blur the fight behind them", m.is_blurred() and p.level() == "high", [m.is_blurred(), p.level()])
	m.go_to("picture")
	await frames(3)
	p.look_again()
	_watch(p, 120, 1.0 / 40.0, 12.0)
	check("without the blur it does", p.level() == "medium", p.level())
	p.choose("auto")


func _watch(p, count: int, delta: float, busy: float) -> void:
	for i in count:
		p.watch(delta, busy)


func _value(text: String) -> String:
	m.open("picture")
	return row(text).value
