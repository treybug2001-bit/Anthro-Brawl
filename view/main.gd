extends Node3D
## Owns the simulation and the 3D views. The only link between them: one physics
## tick runs one world.step(), and views read the result.

const GameData := preload("res://sim/game_data.gd")
const World := preload("res://sim/world.gd")
const DeviceInput := preload("res://view/device_input.gd")
const StageView := preload("res://view/stage_view.gd")
const FighterView := preload("res://view/fighter_view.gd")
const DebugDraw := preload("res://view/debug_draw.gd")
const Hud := preload("res://view/hud.gd")
const Editor := preload("res://view/value_editor.gd")
const Help := preload("res://view/help.gd")
const Wipe := preload("res://view/wipe.gd")
const Training := preload("res://view/training.gd")
const Effects := preload("res://view/effects.gd")
const Gear := preload("res://view/gear.gd")
const BossBrain := preload("res://sim/boss_brain.gd")
const Bag := preload("res://view/bag.gd")
const KoOverlay := preload("res://view/ko_overlay.gd")
const CameraRig := preload("res://view/camera_rig.gd")
const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const Menus := preload("res://view/menus.gd")
const MatchHud := preload("res://view/match_hud.gd")
const Portraits := preload("res://view/portraits.gd")
const Colors := preload("res://view/colors.gd")
const Sounds := preload("res://view/sounds.gd")
const Music := preload("res://view/music.gd")
const Controls := preload("res://view/controls.gd")
const Prompts := preload("res://view/prompts.gd")
const Online := preload("res://view/online.gd")
const Lesson := preload("res://sim/lesson.gd")
const LessonHud := preload("res://view/lesson_hud.gd")
const Rumble := preload("res://view/rumble.gd")
const Picture := preload("res://view/picture.gd")
const FrameCounter := preload("res://view/frame_counter.gd")
const Targets := preload("res://view/targets.gd")
const Replays := preload("res://view/replays.gd")
const Playback := preload("res://view/playback.gd")
const Solo := preload("res://view/solo.gd")
const Keeper := preload("res://sim/keeper.gd")
const Style := preload("res://view/style.gd")

const BUFFER_STEPS := [0, 4, 6, 9]
const HOLD_BEFORE_REPEAT := 20
const REVIVE_UNSEEN := 12

const CAMERA_FOV := 28.0
## How far the camera sits above the middle of the view, for each unit of distance. It looks
## straight ahead and shifts the picture down instead of tilting, so the plane of play is an
## exact rectangle on screen and the blast lines can lie right on its edges.
const CAMERA_RAISE := 0.107
const CAMERA_NEAR := 1.0

## A hit that no DI can survive slows time and closes in. Only the pace changes:
## how many physics ticks each simulation frame waits. What a frame does never does.
const KO_FREEZE_PACE := 4
const KO_FLIGHT_PACE := 3
const KO_FLIGHT_FRAMES := 8
## The end of a match goes by a little slower, for this many frames, and then the results come up.
const END_PACE := 2
const END_SLOW_FRAMES := 45
const END_FRAMES := 150
## On a course there is nobody to cheer at.
const END_FRAMES_COURSE := 80
## How much of a course is in the picture at least, in game units from top to bottom.
const COURSE_HEIGHT := 156.0
## While a lesson shows how something is done, everything goes at half speed.
const SHOW_PACE := 2
## Behind the title two computer players fight, this well.
const SHOW_LEVEL := 7
## Looking at a stage by itself: how much of it is in the picture, for each unit of its floor, and how far the view drifts.
const SIGHT_HEIGHT := 1.16
const SIGHT_DRIFT := 9.0
## What the players chose last time: rules, options and fighters. Tests set it to "" to leave it alone.
var choices_path := "user://choices.json"
const OLD_NAME := "Platform Fighter Prototype"
const KEPT_OPTIONS := ["volume", "music_volume", "voice_volume", "input_buffer_frames", "tap_jump", "ko_slow_motion", "interpolate_rendering", "icons", "online_delay_frames", "rumble",
	"picture", "picture_found", "sharpness", "edges", "shadows", "light", "frame_limit", "vsync", "show_frame_rate", "full_screen"]

var data = GameData.new()
var world
var devices = DeviceInput.new()
## Which key and button does what, and the icons for them.
var controls
var prompts = Prompts.new()
var character: Dictionary
var pads: Array = []
## For each player the computer that plays him, or null.
var cpus: Array = []
## The bodies of those who wait in a line for a place: {[place, number in the line]: view}. And who of his line has each
## place in the picture.
var _bench := {}
var _in_picture: Array = []
## "title", "training", "versus", "lesson" or "replay".
var mode := "title"
## The lesson being taught, or null. book has all of them, from data/lessons.json.
var lesson = null
var book: Dictionary = {}
## Nobody has ever played here before.
var is_first_time := false
## The stage the players have picked, or "" for a different one every time.
var stage_choice := ""
## Nobody is there, and the camera shows the stage by itself, for choosing one.
var sightseeing := false
## The rules for the next match, and matches won in this set.
var rules: Dictionary = {}
var wins: Array = [0, 0]
## "P1", "CPU 5"
var player_names: Array = ["P1", "P2"]
## Those who play the match, as they were picked, and the rules it is played by.
var _picks: Array = []
var _match_rules: Dictionary = {}
## The shared numbers as they were, while a replay is played with its own.
var _own_numbers := {}

var paused := false
var show_boxes := true
var _step_requested := false
var _advance_held := 0

## Where the KO hit landed, in game units, and how strong the red edges are, 0 to 1.
var ko_spot := Vector2.ZERO
var ko_focus := 0.0
var _ko_victim = null
var _ko_frames_left := 0
var _pace := 1
## A replay can be slower still, this many times.
var _slowly := 1
var _ticks_to_wait := 0
## From the second slow frame on, movement is drawn smoothly between frames.
var _smooth := false
## Nothing has moved on this tick, because a match online waits for the other side.
var still := false

var stage_view = StageView.new()
## The targets of a course, which are only there on one.
var targets = Targets.new()
var camera := Camera3D.new()
var camera_rig
## Keeps every model loaded, so switching character does not stall.
var _models: Array = []
## How the bosses fight, from data/bosses.json.
var bosses := {}
var fighter_views: Array = []
## What each fighter wears: numbers for view/colors.gd.
var colors := []
var debug_draw = DebugDraw.new()
var hud = Hud.new()
var editor = Editor.new()
var help = Help.new()
var wipe = Wipe.new()
var training = Training.new()
var effects
var gear
var bag
var ko_overlay = KoOverlay.new()
var menus = Menus.new()
var match_hud = MatchHud.new()
var lesson_hud = LessonHud.new()
var portraits = Portraits.new()
var sounds = Sounds.new()
var music = Music.new()
var rumble = Rumble.new()
var picture = Picture.new()
var frame_counter = FrameCounter.new()
var online = Online.new()
var replays
var playback
## The run through the Arcade, and best scores.
var solo


func _ready() -> void:
	Input.use_accumulated_input = false
	data.load_all()
	for id in data.settings.roster:
		_models.append(load("res://models/%s.glb" % id))
	bosses = GameData.load_json("res://data/bosses.json")
	rules = data.rules.duplicate()
	book = GameData.load_json("res://data/lessons.json")
	stage_choice = data.settings.stage
	stage_view.prepare(data.settings.stages + data.settings.courses)
	controls = Controls.new(GameData.load_json("res://data/controls.json"))
	devices.controls = controls
	prompts.main = self
	_recall_choices()
	character = GameData.load_character(data.settings.character)

	stage_view.main = self
	add_child(stage_view)
	targets.main = self
	add_child(targets)
	add_child(camera)
	portraits.main = self
	add_child(portraits)
	picture.main = self
	add_child(picture)
	if data.settings.full_screen:
		set_full_screen(true)
	sounds.main = self
	add_child(sounds)
	music.main = self
	add_child(music)
	rumble.main = self
	add_child(rumble)
	online.main = self
	add_child(online)
	replays = Replays.new(self)
	if get_tree().get_script() != null:
		replays.folder = ""
	playback = Playback.new(self)
	solo = Solo.new(self)
	if get_tree().get_script() != null:
		solo.path = ""
	solo.recall()
	_new_field(data.stage.id)
	camera.set_frustum(2.0 * tan(deg_to_rad(CAMERA_FOV * 0.5)) * CAMERA_NEAR, Vector2(0, -CAMERA_RAISE * CAMERA_NEAR), CAMERA_NEAR, 200.0)
	_aim_camera()

	var layer := CanvasLayer.new()
	add_child(layer)
	_add_player(character)
	for panel in [ko_overlay, debug_draw, hud, match_hud, lesson_hud, training, editor, menus, help, wipe, frame_counter]:
		panel.main = self
		layer.add_child(panel)
	Input.joy_connection_changed.connect(_controller_changed)
	to_title()
	if get_tree().get_script() == null:
		# A script that runs the game wants to get on with it.
		menus.open("opening")


## Whoever closes the game in the middle of a match still finds it among the replays.
func _exit_tree() -> void:
	replays.end(false)


# --- Title, training and matches ---

## An empty stage: a new world, and nothing left over from the last one.
func _new_field(stage: String) -> void:
	replays.end(false)
	playback.end()
	if not _own_numbers.is_empty():
		data.common = _own_numbers
		_own_numbers = {}
	for old in fighter_views + _bench.values():
		old.queue_free()
	fighter_views.clear()
	_bench.clear()
	_in_picture.clear()
	colors.clear()
	pads.clear()
	cpus.clear()
	lesson = null
	if data.stage.id != stage:
		data.use_stage(stage)
	world = World.new(data)
	stage_view.show_stage(data.stage)
	camera_rig = CameraRig.new(data.common, world.blast)
	_clear_effects()
	devices.set("seats", [])
	sightseeing = false
	paused = false
	ko_focus = 0.0


## Nothing flies, burns or glows any more, and time runs as usual.
func _clear_effects() -> void:
	for old in [effects, gear, bag]:
		if old:
			old.queue_free()
	effects = Effects.new()
	effects.main = self
	add_child(effects)
	gear = Gear.new()
	gear.main = self
	# After the fighters have been placed for the picture, as needles and chain hang on their hands.
	gear.process_priority = 1
	add_child(gear)
	bag = Bag.new()
	bag.main = self
	bag.process_priority = 1
	add_child(bag)
	_ko_victim = null
	_pace = 1
	_slowly = 1
	_ticks_to_wait = 0
	_smooth = false


## The match has jumped to another moment.
func clear_views() -> void:
	_clear_effects()
	_keep_up()
	for v in fighter_views:
		v.jump()
	camera_rig.forget()
	stage_view.forget()
	match_hud.clear()


## The stage to play on next. By chance it is never the same one twice in a row.
func next_stage() -> String:
	return stage_choice if stage_choice != "" else data.settings.stages.filter(func(id): return id != data.stage.id).pick_random()


func _show_panels() -> void:
	hud.visible = mode == "training"
	debug_draw.allowed = mode == "training"


## A stage with nobody on it, behind the menu that asks for one.
func show_stage(id: String) -> void:
	mode = "title"
	_new_field(id)
	sightseeing = true
	_show_panels()
	editor.visible = false


func to_title() -> void:
	online.leave()
	solo.leave()
	show_fight()
	menus.open("title")


## Two computer players fighting it out behind the title and the select.
func show_fight() -> void:
	mode = "title"
	_new_field(data.settings.stages.pick_random())
	var roster: Array = data.settings.roster.duplicate()
	roster.shuffle()
	# In anything they own.
	_start_match([{"id": roster[0], "level": SHOW_LEVEL, "color": randi() % Colors.count(roster[0])}, {"id": roster[1], "level": SHOW_LEVEL, "color": randi() % Colors.count(roster[1])}], {"stocks": 0, "minutes": 0, "tie": "percent", "start_percent": 0, "launch_rate": 1.0})
	world.versus.phase = "play"
	_show_panels()
	editor.visible = false


func begin_training(one := "", two := "", worn := [0, 0]) -> void:
	mode = "training"
	menus.screen = ""
	menus.visible = false
	_new_field(next_stage())
	character = GameData.load_character(one if one != "" else data.settings.character)
	_add_player(character, worn[0])
	world.fighters[0].pose.restless = true
	_show_panels()
	editor.rebuild()
	if data.settings.training_dummy:
		_toggle_dummy()
		if two != "" and (two != world.fighters[1].character.id or worn[1] != colors[1]):
			_recast(1, GameData.load_character(two), worn[1])
			_place_dummy()


func begin_lesson(which: String) -> void:
	mode = "lesson"
	_new_field(Lesson.stage_of(book, which))
	character = GameData.load_character(menus.lesson_fighter)
	# In the colours he last fought in.
	_add_player(character, menus.picks[0].color if menus.picks[0].id == character.id else 0)
	if book.lessons[which].get("dummy", true):
		_add_player(GameData.load_character(book.partner))
	player_names = ["YOU", "CPU 1"]
	# Everything plugged in works for the one who learns.
	devices.set("seats", [[Menus.KEYS] + Input.get_connected_joypads(), []])
	lesson = Lesson.new(world, book, which)
	lesson_hud.clear()
	match_hud.clear()
	_show_panels()
	editor.visible = false
	# It may begin standing still, and everybody has to be in his place by then.
	show_frame()


## The computer does this step once, for the player to see.
func show_step() -> void:
	lesson.show()
	lesson_hud.clear()


## picks: for each of the two to four who play {id, color, source, level, team}. See view/menus.gd.
func begin_versus(picks: Array) -> void:
	_picks = picks.duplicate(true)
	_new_set()
	rematch()


func _new_set() -> void:
	wins = _picks.map(func(_p): return 0)


## Plays the next match of the set, or starts a new set once this one is decided.
func rematch() -> void:
	if wins.max() >= wins_needed():
		_new_set()
	_match_rules = rules
	_set_up(next_stage())
	replays.begin()


## The next fight of the run he is on.
func begin_fight() -> void:
	_picks = solo.picks()
	# Whatever he has just pressed is what he plays with, and is missed if it is pulled out.
	_picks[0].source = devices.last_source
	_match_rules = solo.run.rules()
	_new_set()
	_set_up(solo.run.fight().stage)
	replays.begin()


## On a course: back to the start, and the clock to zero.
func retry() -> void:
	var s: Dictionary = solo.run.state
	solo.begin_course(s.course, s.fighter, colors[0], true)
	begin_fight()


func _set_up(stage: String) -> void:
	mode = "versus"
	_new_field(stage)
	_start_match(_picks, _match_rules)
	var seats := []
	player_names = []
	for i in _picks.size():
		var p: Dictionary = _picks[i]
		player_names.append(p.get("name", "CPU %d" % p.level if p.source == Menus.CPU else "P%d" % (i + 1)))
		seats.append([] if p.source == Menus.CPU else [p.source])
	if _picks.slice(1).all(func(p): return p.source == Menus.CPU):
		# Alone, the other controllers in the room work for him too.
		seats[0] = [Menus.KEYS] + Input.get_connected_joypads()
	devices.set("seats", seats)
	match_hud.clear()
	_show_panels()


## A match against others at their own computers. habits are the options each player brings along, me is our side, and
## teams says who is on which, if the rules want any. From here on view/online.gd moves the world.
func begin_online(stage: String, fighters: Array, habits: Array, me: int, worn: Array, teams: Array = []) -> void:
	mode = "versus"
	# All have to play by the numbers in the files, whatever was tried out in the value editor.
	data.load_play()
	_new_field(stage)
	_start_match(range(fighters.size()).map(func(i): return {"id": fighters[i], "source": Menus.AWAY, "color": worn[i], "team": teams[i] if i < teams.size() else i % 2}), rules)
	player_names = []
	var seats := []
	for i in fighters.size():
		world.fighters[i].habits = habits[i]
		player_names.append("YOU" if i == me else "FRIEND" if fighters.size() == 2 else "P%d" % (i + 1))
		seats.append([Menus.KEYS] + Input.get_connected_joypads() if i == me else [])
	devices.set("seats", seats)
	match_hud.clear()
	_show_panels()
	replays.begin(me)


## Shows this replay. From the results it leads back to them, otherwise to the list. False if it cannot be shown.
func watch(path: String, from_results := false) -> bool:
	var tape = replays.read(path)
	if tape == null:
		return false
	var back_to := {"stage": data.stage.id, "picture": Keeper.new(world).save(), "screen": menus.screen} if from_results else {}
	var h: Dictionary = tape.head
	mode = "replay"
	_new_field(h.stage)
	_own_numbers = data.common
	data.common = GameData.flatten(GameData.load_json("res://data/common.json"))
	for key in h.numbers:
		if data.common.has(key):
			data.common[key] = h.numbers[key]
	_start_match(range(h.fighters.size()).map(func(i): return {"id": h.fighters[i], "source": Menus.AWAY, "color": h.colors[i], "team": h.teams[i] if h.rules.get("teams", false) else 0}), h.rules)
	player_names = h.names.duplicate()
	devices.set("seats", player_names.map(func(_n): return []))
	match_hud.clear()
	_show_panels()
	editor.visible = false
	playback.begin(tape, back_to)
	menus.open("watch")
	return true


func leave_replay() -> void:
	var back_to: Dictionary = playback.back_to
	if back_to.is_empty():
		to_title()
		menus.go_to("replays")
		return
	# Everything as it was when the match had just ended.
	_set_up(back_to.stage)
	Keeper.new(world).restore(back_to.picture)
	_keep_up()
	menus.open(back_to.screen)


func _start_match(picks: Array, how: Dictionary) -> void:
	for i in picks.size():
		_add_player(GameData.load_character(picks[i].id), picks[i].get("color", 0))
		if picks[i].get("source", Menus.CPU) == Menus.CPU:
			cpus[i] = _mind(i, world.fighters[i].character, picks[i].level)
	character = world.fighters[0].character
	var sides := range(picks.size()).map(func(i): return picks[i].get("team", i % 2)) if how.get("teams", false) else []
	if sides and sides.min() == sides.max():
		# Somebody has to be on the other one.
		sides = range(picks.size()).map(func(i): return i % 2)
	world.versus = Versus.new(world, how, sides)
	_fill_bench()


## Somebody to play this one.
func _mind(i: int, who: Dictionary, level: int):
	if bosses.has(who.id):
		return BossBrain.new(i, level, bosses[who.id], randi())
	Cpu.learn(data, who)
	return Cpu.new(i, level, randi())


## Everybody who joins later has his body ready from the start, so that nothing stops when he does.
func _fill_bench() -> void:
	_in_picture = world.fighters.map(func(_f): return 0)
	for f in world.fighters:
		var line: Array = world.versus.line_of(f.index)
		var now: Dictionary = f.character
		for n in range(1, line.size()):
			f.character = world.versus.cast[line[n].id]
			f.a = f.character.flat
			if cpus[f.index] and not bosses.has(line[n].id):
				Cpu.learn(data, f.character)
			_bench[[f.index, n]] = _make_view(f, Colors.clean(line[n].id, line[n].color))
			_show_view(_bench[[f.index, n]], false)
		f.character = now
		f.a = now.flat


func _show_view(v, on: bool) -> void:
	v.visible = on
	v.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Somebody new has taken the place of one who is out, or in a replay the other way round: he gets his own body, his
## clothes, his name, and a mind of his own.
func _keep_up() -> void:
	for i in _in_picture.size():
		var n: int = world.versus.turn[i]
		if n == _in_picture[i]:
			continue
		var who: Dictionary = world.versus.line_of(i)[n]
		_bench[[i, _in_picture[i]]] = fighter_views[i]
		_show_view(fighter_views[i], false)
		fighter_views[i] = _bench[[i, n]]
		_bench.erase([i, n])
		_show_view(fighter_views[i], true)
		fighter_views[i].jump()
		_in_picture[i] = n
		colors[i] = fighter_views[i].color
		player_names[i] = "CPU %d" % who.level
		if cpus[i]:
			cpus[i] = _mind(i, world.fighters[i].character, who.level)


## The colour a player is known by: his own, or the one of his team.
func color_of(i: int) -> Color:
	return Style.TEAM[world.versus.team[i]] if in_teams() else Style.PLAYER[i]


func in_teams() -> bool:
	return world.versus != null and world.versus.in_teams()


## Everybody's number from left to right, wherever they are shown in a row: teammates side by side, the red ones first.
func in_order() -> Array:
	var all := range(world.fighters.size())
	return all.filter(func(i): return world.versus.team[i] == 0) + all.filter(func(i): return world.versus.team[i] != 0) if in_teams() else all


## Everybody who holds a controller is out, and the computers fight on among themselves.
func only_computers_left() -> bool:
	return mode == "versus" and not online.is_on() and world.versus.phase == "play" and cpus.any(func(q): return q == null) \
		and world.versus.still_in().all(func(i): return cpus[i] != null)


func wins_needed() -> int:
	return 1 if solo.is_on() else (int(rules.set_length) + 1) / 2


func fighter_name(id: String) -> String:
	if not _names.has(id):
		_names[id] = GameData.load_character(id).name
	return _names[id]


var _names := {}


## The match is over and the winner has stood there for a moment.
func is_match_done() -> bool:
	return mode == "versus" and world.versus.phase == "over" and world.versus.age >= (END_FRAMES_COURSE if world.targets else END_FRAMES)


func finish_match() -> void:
	for i in wins.size():
		wins[i] += int(world.versus.has_won(i))
	replays.end(true)
	if solo.is_on():
		if solo.is_survival():
			menus.survival_screens.after_round()
			return
		if solo.is_targets():
			menus.target_screens.after_course()
			return
		solo.finish(world.versus)
		menus.open("tally" if solo.outcome.won else "run")
		return
	menus.open("results")


func _controller_changed(device: int, connected: bool) -> void:
	if not connected and devices.last_source == device:
		devices.last_source = devices.KEYS
	if not connected:
		menus.unplugged(device)
	if not connected and mode == "versus" and not online.is_on() and not menus.is_open() and world.versus.phase != "over" and _picks.any(func(p): return p.source == device):
		paused = true
		menus.open("pause")


func _open_pause() -> void:
	if mode == "versus" and world.versus.phase == "over":
		return
	# Nobody can stop a match online.
	paused = not online.is_on()
	menus.open("pause")
	if only_computers_left():
		menus.stand_on("END IT HERE")


## Remembers rules, options, controls and fighters for the next time.
func keep_choices() -> void:
	if choices_path == "":
		return
	var options := {}
	for key in KEPT_OPTIONS:
		options[key] = data.settings[key]
	# As a guest online we play by somebody else's rules, and friends sit on the other seats. They are not ours to keep.
	var all: Array = online.own_picks() if online.is_on() else menus.everyone()
	GameData.save_json(choices_path, {"rules": rules if not online.is_on() or online.is_host() else online.own_rules(), "options": options, "stage": stage_choice, "controls": controls.sets,
		"fighters": all.map(func(p): return p.id), "colors": all.map(func(p): return p.color), "levels": all.map(func(p): return p.level), "teams": all.map(func(p): return p.team), "many": menus.many,
		"lessons": {"learned": menus.learned, "fighter": menus.lesson_fighter}})


func _recall_choices() -> void:
	if choices_path == "":
		return
	if not FileAccess.file_exists(choices_path):
		# The game had another name before, and Godot keeps a folder for each name.
		var before := OS.get_user_data_dir().get_base_dir().path_join(OLD_NAME).path_join(choices_path.get_file())
		if not FileAccess.file_exists(before) or DirAccess.copy_absolute(before, ProjectSettings.globalize_path(choices_path)) != OK:
			is_first_time = true
			return
	var kept = JSON.parse_string(FileAccess.get_file_as_string(choices_path))
	if not kept is Dictionary:
		return
	for key in kept.get("rules", {}):
		if rules.has(key) and typeof(kept.rules[key]) == typeof(rules[key]):
			rules[key] = kept.rules[key]
	for key in kept.get("options", {}):
		if key in KEPT_OPTIONS and typeof(kept.options[key]) == typeof(data.settings[key]):
			data.settings[key] = kept.options[key]
	if kept.get("options") is Dictionary and not kept.options.has("voice_volume"):
		# From before they had voices. Whoever plays without sound does not want to be shouted at.
		data.settings.voice_volume = data.settings.volume
	if kept.get("stage") is String and kept.stage in data.settings.stages + [""]:
		stage_choice = kept.stage
	controls.recall(kept.get("controls"))
	var all: Array = menus.everyone()
	for i in mini(kept.get("fighters", []).size(), all.size()):
		if kept.fighters[i] in data.settings.roster:
			all[i].id = kept.fighters[i]
			var worn = kept.get("colors")
			if worn is Array and i < worn.size() and worn[i] is float:
				all[i].color = Colors.clean(kept.fighters[i], int(worn[i]))
	# Before there were matches for more than two, only one level was kept.
	var levels = kept.get("levels", [5, kept.get("level")])
	for i in mini(levels.size(), all.size()) if levels is Array else 0:
		if levels[i] is float:
			all[i].level = clampi(int(levels[i]), 1, Cpu.BEST)
	var sides = kept.get("teams")
	for i in mini(sides.size(), all.size()) if sides is Array else 0:
		if sides[i] is float:
			all[i].team = clampi(int(sides[i]), 0, 1)
	if kept.get("many") is float:
		menus.many = clampi(int(kept.many), 2, all.size())
	var taught = kept.get("lessons")
	if taught is Dictionary:
		if taught.get("fighter") in data.settings.roster:
			menus.lesson_fighter = taught.fighter
		if taught.get("learned") is Array:
			menus.learned = taught.learned.filter(func(key): return key is String)


func is_full_screen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func set_full_screen(on: bool) -> void:
	data.settings.full_screen = on
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func world_scale() -> float:
	return data.settings.world_scale


## Game units to the 3D world. All play happens on the z = 0 plane.
func to_world(x: float, y: float) -> Vector3:
	return Vector3(x, y, 0.0) * world_scale()


## Game units to screen pixels, through the 3D camera. Used by the debug overlay.
func to_screen(x: float, y: float) -> Vector2:
	return camera.unproject_position(to_world(x, y))


func _add_player(char_data: Dictionary, color := 0) -> void:
	var f = world.add_fighter(char_data)
	pads.append(devices.Pad.new())
	cpus.append(null)
	_dress(f, color)
	fighter_views.append(_make_view(f, colors[f.index]))


## He wears this set, or the next one if somebody of his kind has it on already.
func _dress(f, color: int) -> void:
	var id: String = f.character.id
	color = Colors.clean(id, color)
	var taken: Array = world.fighters.filter(func(q): return q != f and q.character.id == id).map(func(q): return colors[q.index])
	if color in taken:
		color = Colors.next(id, color, 1, taken)
	if colors.size() <= f.index:
		colors.resize(f.index + 1)
	colors[f.index] = color


func _make_view(f, color: int):
	var v = FighterView.new()
	v.main = self
	v.fighter = f
	v.color = color
	add_child(v)
	return v


## The roster entry some steps after this one.
func _next_id(id: String) -> String:
	var roster: Array = data.settings.roster
	return roster[(roster.find(id) + 1) % roster.size()]


func _switch_character() -> void:
	character = GameData.load_character(_next_id(character.id))
	_recast(0, character)
	editor.rebuild()


func change_dummy() -> void:
	_recast(1, GameData.load_character(_next_id(world.fighters[1].character.id)))
	_place_dummy()


## Makes the dummy someone who has this attack, if it is not one already.
func give_dummy_attacks(attack := "jab") -> void:
	if not world.fighters[1].character.moves.has(attack):
		for id in data.settings.roster:
			var char_data := GameData.load_character(id)
			if char_data.moves.has(attack):
				_recast(1, char_data)
				_place_dummy()
				return


func _recast(i: int, char_data: Dictionary, color := 0) -> void:
	var f = world.fighters[i]
	world.projectiles.list.clear()
	f.character = char_data
	f.a = char_data.flat
	f.respawn()
	f.update_shapes()
	fighter_views[i].queue_free()
	_dress(f, color)
	fighter_views[i] = _make_view(f, colors[i])


## A second fighter starts on the right ledge and hangs there, to test edgehogging.
func _toggle_second_player() -> void:
	if world.fighters.size() > 1:
		world.remove_last_fighter()
		pads.pop_back()
		cpus.pop_back()
		colors.pop_back()
		fighter_views.pop_back().queue_free()
		return
	_add_player(GameData.load_character(_next_id(character.id)))
	if world.ledges.is_empty():
		return
	var l: Dictionary = world.ledges[1]
	var g = world.fighters[1]
	if l.occupant < 0:
		g.x = l.x + 4.0
		g.y = l.y - 8.0
		g.facing = -1


## The training dummy stands mid-stage, facing the player.
func _toggle_dummy() -> void:
	var had_dummy: bool = not world.training.is_empty()
	if world.fighters.size() > 1:
		_toggle_second_player()
	if had_dummy:
		return
	_add_player(GameData.load_character(_next_id(character.id)))
	world.training = training.options
	_place_dummy()


func _place_dummy() -> void:
	var f = world.fighters[0]
	var d = world.fighters[1]
	d.respawn()
	d.x = 0.0
	d.percent = training.options.percent
	d.facing = 1 if f.x > d.x else -1
	d._stand_on(0)
	d._set_state("wait", 0)
	if training.options.place == "ledge":
		world.hang_dummy()
	d.update_shapes()


# --- Simulation clock ---

func _physics_process(_delta: float) -> void:
	if online.tick():
		return
	if mode == "replay":
		playback.tick()
		return
	if paused:
		_update_advance_repeat()
	if paused and not _step_requested:
		devices.clear_latched()
		return
	# Presses made while waiting stay latched for the next frame.
	if not paused and wait_a_tick():
		return
	if sightseeing:
		devices.clear_latched()
		world.step([])
		return
	_step_requested = false
	var keyboard_free: bool = not _is_typing()
	for i in pads.size():
		pads[i] = cpus[i].think(world) if cpus[i] else devices.read(i, data.settings, keyboard_free)
	devices.clear_latched()
	if lesson:
		if lesson.is_waiting(pads[0]):
			return
		pads = lesson.begin_frame(pads[0])
	replays.before_step(pads)
	world.step(pads)
	replays.after_step()
	if lesson:
		lesson.end_frame()
	show_frame()
	if mode != "title":
		sounds.tick()
		rumble.tick()
	set_pace()
	if is_match_done() and not menus.is_open():
		finish_match()
	if lesson and lesson.phase == "over" and not menus.is_open():
		menus.finish_lesson()


## All that is seen follows the world by one frame.
func show_frame() -> void:
	_keep_up()
	for v in fighter_views:
		v.tick()
	effects.tick()
	gear.tick()
	bag.tick()
	targets.tick()
	camera_rig.tick(world.events)
	stage_view.tick()
	hud.tick()
	match_hud.tick()
	lesson_hud.tick()


## Does this knockout deserve the slow motion? In training all of them do, in a match only the one that ends it.
func is_decisive(victim: int) -> bool:
	return mode != "title" and (world.versus == null or world.versus.on_last_stock(victim))


## True while a frame is shown for longer than one tick.
func wait_a_tick() -> bool:
	if _ticks_to_wait <= 0:
		return false
	_ticks_to_wait -= 1
	return true


## speed is for replays only. When they go faster than usual, nothing slows them down.
func set_pace(speed := 1.0) -> void:
	for e in world.events:
		if e.type == "hit" and (e.doomed and data.settings.ko_slow_motion and is_decisive(e.victim) or lesson and lesson.is_slow(e)):
			_ko_victim = world.fighters[e.victim]
			_ko_frames_left = KO_FLIGHT_FRAMES
			ko_spot = Vector2(e.x, e.y)
		elif e.type == "ko":
			_ko_victim = null
	var before := _pace
	_pace = 1
	if _ko_victim in world.fighters:
		if _ko_victim.hitlag > 0:
			_pace = KO_FREEZE_PACE
		elif _ko_frames_left > 0:
			_ko_frames_left -= 1
			_pace = KO_FLIGHT_PACE
		else:
			_ko_victim = null
	elif mode != "title" and world.versus != null and world.versus.phase == "over" and world.versus.age < END_SLOW_FRAMES and data.settings.ko_slow_motion:
		_pace = END_PACE
	if lesson and lesson.phase == "show":
		_pace = maxi(_pace, SHOW_PACE)
	if speed > 1.0:
		_pace = 1
	_slowly = maxi(roundi(1.0 / speed), 1)
	_smooth = _pace > 1 and before > 1 or _slowly > 1
	_ticks_to_wait = _pace * _slowly - 1


func _is_typing() -> bool:
	return editor.is_typing() or training.is_typing()


func _update_advance_repeat() -> void:
	var held: bool = Input.get_connected_joypads().any(func(device): return devices.holds(device, "step")) \
		or not _is_typing() and devices.holds(devices.KEYS, "step", "training")
	_advance_held = _advance_held + 1 if held else 0
	if _advance_held == 1 or (_advance_held > HOLD_BEFORE_REPEAT and _advance_held % 4 == 0):
		_step_requested = true


# --- Rendering ---

func _process(delta: float) -> void:
	var subjects := []
	for f in world.fighters:
		# Nobody has to be shown while he is out, or before his pad has come down into the picture.
		if not f.info().get("out_of_play", false) or f.state == "revive" and f.state_frame > REVIVE_UNSEEN:
			subjects.append(CameraRig.subject(f, draw_position(f)))
	# Close in only while the hit is frozen. The view opens up again as the launch begins.
	if sightseeing:
		if world.targets:
			var all: Dictionary = world.blast
			camera_rig.height = minf(all.top - all.bottom, (all.right - all.left) / _aspect())
			camera_rig.center = Vector2((all.left + all.right) * 0.5, lerpf(all.top - camera_rig.height * 0.5, all.bottom + camera_rig.height * 0.5, 0.5 - 0.5 * cos(Time.get_ticks_msec() * 0.00035)))
			_aim_camera()
			return
		var wide: float = world.surfaces[0].right - world.surfaces[0].left
		camera_rig.height = wide * SIGHT_HEIGHT
		camera_rig.center = Vector2(SIGHT_DRIFT * sin(Time.get_ticks_msec() * 0.0004), 0.0)
		_aim_camera()
		return
	var frozen := _pace == KO_FREEZE_PACE
	ko_focus = lerpf(ko_focus, 1.0 if frozen else 0.0, 1.0 - exp((-14.0 if frozen else -6.0) * delta))
	var heroes := _heroes()
	if heroes:
		subjects = heroes.map(func(f): return CameraRig.subject(f, draw_position(f)))
	camera_rig.course = COURSE_HEIGHT if world.targets else 0.0
	camera_rig.overview = _overview()
	# One stands large in the picture. Of a team all have to be in it.
	camera_rig.update(delta, subjects, ko_spot if frozen else null, _aspect(), heroes.size() == 1)
	_aim_camera()


## Before the first try at a course, while it counts down, the picture goes over all of it, and ends with him.
func _overview() -> float:
	if world.targets == null or world.versus == null or world.versus.phase != "count" or int(world.versus.rules.get("count", 3)) < 2:
		return 0.0
	var whole: float = data.common.match_count_frames * int(world.versus.rules.get("count", 3))
	return 1.0 - smoothstep(0.25, 0.92, (world.versus.age - 1.0 + frame_share()) / whole)


## Whoever has won and still stands, once one of them shows it and the fire of the last knockout has burned down.
## Nobody before that.
func _heroes() -> Array:
	if world.versus == null or world.targets or world.versus.phase != "over" or world.versus.age <= END_SLOW_FRAMES or world.versus.winner < 0:
		return []
	var all: Array = world.fighters.filter(func(f): return world.versus.has_won(f.index) and not f.info().get("out_of_play", false))
	return all if all.any(func(f): return f.pose.cheered and f.state == "wait") else []


func _aspect() -> float:
	var size := get_viewport().get_visible_rect().size
	return size.x / size.y


## The view height on the plane of play sets the distance.
func _aim_camera() -> void:
	var middle: Vector3 = camera_rig.shown(_aspect())
	var target := to_world(middle.x, middle.y)
	var away: float = middle.z * world_scale() * 0.5 / tan(deg_to_rad(CAMERA_FOV * 0.5))
	camera.position = target + Vector3(0, away * CAMERA_RAISE, away)


## How far the picture has come from the last simulation frame to this one, 0 to 1.
func frame_share() -> float:
	if (data.settings.interpolate_rendering or _smooth) and not paused and not still:
		return (_pace * _slowly - 1 - _ticks_to_wait + Engine.get_physics_interpolation_fraction()) / (_pace * _slowly)
	return 1.0


## Where to draw a fighter, in game units.
func draw_position(f) -> Vector2:
	var t := frame_share()
	if t < 1.0 and absf(f.x - f.prev_x) < 12.0 and absf(f.y - f.prev_y) < 15.0:
		return Vector2(lerpf(f.prev_x, f.x, t), lerpf(f.prev_y, f.y, t))
	return Vector2(f.x, f.y)


## The next opacity of a panel: it turns see-through while a fighter or a KO fire is behind it.
func see_through(alpha: float, area: Rect2, delta: float) -> float:
	var hidden := false
	for f in world.fighters:
		var p := draw_position(f)
		var body := Rect2(to_screen(p.x - 6.0, p.y), Vector2.ZERO).expand(to_screen(p.x + 6.0, p.y + 18.0))
		hidden = hidden or area.intersects(body)
	for k in camera_rig.knockouts:
		var fire := Rect2(to_screen(k.at.x - 26.0, k.at.y - 26.0), Vector2.ZERO).expand(to_screen(k.at.x + 26.0, k.at.y + 26.0))
		hidden = hidden or area.intersects(fire)
	return lerpf(alpha, 0.16 if hidden else 1.0, 1.0 - exp(-12.0 * delta))


# --- Debug controls ---

func _input(event: InputEvent) -> void:
	# In a menu it is the menu that takes them.
	if not menus.is_open():
		devices.take(event, data.settings.trigger_press)
		devices.handle(event)
		# The arrow of the mouse is only there for those who use it.
		if devices.fresh != "":
			menus.pointer.put_away()
		elif event is InputEventMouse:
			menus.pointer.wake()


func _unhandled_input(event: InputEvent) -> void:
	if menus.is_open() or devices.fresh == "" or event is InputEventMouse:
		return
	var what: String = devices.fresh_action()
	if devices.fresh == "Escape" or what == ("menu" if mode == "training" else "pause"):
		_open_pause()
	elif solo.is_targets():
		if what == ("reset" if devices.last_source == devices.KEYS else "step") and world.versus.phase != "over":
			retry()
	elif mode == "lesson":
		if what in ["menu", "help"]:
			show_step()
	elif mode != "versus":
		# The keys for testing would spoil a real match.
		_test(what)


func _test(what: String) -> void:
	match what:
		"pause":
			paused = not paused
		"step":
			paused = true
		"reset":
			world.projectiles.list.clear()
			world.fighters[0].respawn()
			if not world.training.is_empty():
				_place_dummy()
		"dummy":
			_toggle_dummy()
		"boxes":
			show_boxes = not show_boxes
		"state":
			hud.show_state = not hud.show_state
		"input":
			hud.show_input = not hud.show_input
		"editor":
			editor.visible = not editor.visible
		"buffer":
			var i := BUFFER_STEPS.find(int(data.settings.input_buffer_frames))
			data.settings.input_buffer_frames = BUFFER_STEPS[(i + 1) % BUFFER_STEPS.size()]
		"tap_jump":
			data.settings.tap_jump = not data.settings.tap_jump
		"smooth":
			data.settings.interpolate_rendering = not data.settings.interpolate_rendering
		"second":
			if not world.training.is_empty():
				_toggle_dummy()
			_toggle_second_player()
		"report":
			hud.show_report = not hud.show_report
		"character":
			_switch_character()
		"help":
			paused = true
			menus.go_to("controls")
