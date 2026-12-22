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
const Training := preload("res://view/training.gd")
const Effects := preload("res://view/effects.gd")
const Gear := preload("res://view/gear.gd")
const KoOverlay := preload("res://view/ko_overlay.gd")
const CameraRig := preload("res://view/camera_rig.gd")

const BUFFER_STEPS := [0, 3, 5, 10]
const HOLD_BEFORE_REPEAT := 20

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

var data = GameData.new()
var world
var devices = DeviceInput.new()
var character: Dictionary
var pads: Array = []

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
var _ticks_to_wait := 0
## From the second slow frame on, movement is drawn smoothly between frames.
var _smooth := false

var camera := Camera3D.new()
var camera_rig
## Keeps every model loaded, so switching character does not stall.
var _models: Array = []
var fighter_views: Array = []
var debug_draw = DebugDraw.new()
var hud = Hud.new()
var editor = Editor.new()
var help = Help.new()
var training = Training.new()
var effects = Effects.new()
var gear = Gear.new()
var ko_overlay = KoOverlay.new()


func _ready() -> void:
	Input.use_accumulated_input = false
	data.load_all()
	for id in data.settings.roster:
		_models.append(load("res://models/%s.glb" % id))
	character = GameData.load_character(data.settings.character)
	world = World.new(data)
	camera_rig = CameraRig.new(data.common, world.blast)

	var stage_view = StageView.new()
	stage_view.main = self
	add_child(stage_view)
	add_child(camera)
	effects.main = self
	add_child(effects)
	gear.main = self
	add_child(gear)
	# After the fighters have been placed for the picture, as needles and chain hang on their hands.
	gear.process_priority = 1
	camera.set_frustum(2.0 * tan(deg_to_rad(CAMERA_FOV * 0.5)) * CAMERA_NEAR, Vector2(0, -CAMERA_RAISE * CAMERA_NEAR), CAMERA_NEAR, 200.0)
	_aim_camera()

	var layer := CanvasLayer.new()
	add_child(layer)
	for panel in [ko_overlay, debug_draw, hud, training, editor, help]:
		panel.main = self
		layer.add_child(panel)
	_add_player(character)
	if data.settings.training_dummy:
		_toggle_dummy()


func world_scale() -> float:
	return data.settings.world_scale


## Game units to the 3D world. All play happens on the z = 0 plane.
func to_world(x: float, y: float) -> Vector3:
	return Vector3(x, y, 0.0) * world_scale()


## Game units to screen pixels, through the 3D camera. Used by the debug overlay.
func to_screen(x: float, y: float) -> Vector2:
	return camera.unproject_position(to_world(x, y))


func _add_player(char_data: Dictionary) -> void:
	var f = world.add_fighter(char_data)
	pads.append(devices.Pad.new())
	fighter_views.append(_make_view(f))


func _make_view(f):
	var v = FighterView.new()
	v.main = self
	v.fighter = f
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


func _recast(i: int, char_data: Dictionary) -> void:
	var f = world.fighters[i]
	world.projectiles.list.clear()
	f.character = char_data
	f.a = char_data.flat
	f.respawn()
	f.update_shapes()
	fighter_views[i].queue_free()
	fighter_views[i] = _make_view(f)


## A second fighter starts on the right ledge and hangs there, to test edgehogging.
func _toggle_second_player() -> void:
	if world.fighters.size() > 1:
		world.remove_last_fighter()
		pads.pop_back()
		fighter_views.pop_back().queue_free()
		return
	_add_player(GameData.load_character(_next_id(character.id)))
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
	if paused:
		_update_advance_repeat()
	if paused and not _step_requested:
		devices.clear_latched()
		return
	if _ticks_to_wait > 0 and not paused:
		# Presses made while waiting stay latched for the next frame.
		_ticks_to_wait -= 1
		return
	_step_requested = false
	var keyboard_free: bool = not _is_typing()
	for i in pads.size():
		pads[i] = devices.read(i, data.settings, keyboard_free)
	devices.clear_latched()
	world.step(pads)
	for v in fighter_views:
		v.tick()
	effects.tick()
	gear.tick()
	camera_rig.tick(world.events)
	hud.tick()
	_set_pace()


## There are no stocks yet, so every probable KO plays it, not just the last one.
func _set_pace() -> void:
	for e in world.events:
		if e.type == "hit" and e.doomed and data.settings.ko_slow_motion:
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
	_smooth = _pace > 1 and before > 1
	_ticks_to_wait = _pace - 1


func _is_typing() -> bool:
	return editor.is_typing() or training.is_typing()


func _update_advance_repeat() -> void:
	var held := Input.is_joy_button_pressed(0, JOY_BUTTON_BACK) \
		or (Input.is_physical_key_pressed(KEY_N) and not _is_typing())
	_advance_held = _advance_held + 1 if held else 0
	if _advance_held == 1 or (_advance_held > HOLD_BEFORE_REPEAT and _advance_held % 4 == 0):
		_step_requested = true


# --- Rendering ---

func _process(delta: float) -> void:
	var subjects := []
	for f in world.fighters:
		subjects.append(CameraRig.subject(f, draw_position(f)))
	# Close in only while the hit is frozen. The view opens up again as the launch begins.
	var frozen := _pace == KO_FREEZE_PACE
	ko_focus = lerpf(ko_focus, 1.0 if frozen else 0.0, 1.0 - exp((-14.0 if frozen else -6.0) * delta))
	camera_rig.update(delta, subjects, ko_spot if frozen else null, _aspect())
	_aim_camera()


func _aspect() -> float:
	var size := get_viewport().get_visible_rect().size
	return size.x / size.y


## The view height on the plane of play sets the distance.
func _aim_camera() -> void:
	var target := to_world(camera_rig.center.x, camera_rig.center.y)
	var away: float = camera_rig.height * world_scale() * 0.5 / tan(deg_to_rad(CAMERA_FOV * 0.5))
	camera.position = target + Vector3(0, away * CAMERA_RAISE, away)


## How far the picture has come from the last simulation frame to this one, 0 to 1.
func frame_share() -> float:
	if (data.settings.interpolate_rendering or _smooth) and not paused:
		return (_pace - 1 - _ticks_to_wait + Engine.get_physics_interpolation_fraction()) / _pace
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
	devices.handle(event)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		paused = not paused
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_P, KEY_ENTER:
			paused = not paused
		KEY_N:
			paused = true
		KEY_R:
			world.projectiles.list.clear()
			world.fighters[0].respawn()
			if not world.training.is_empty():
				_place_dummy()
		KEY_T:
			_toggle_dummy()
		KEY_1:
			show_boxes = not show_boxes
		KEY_2:
			hud.show_state = not hud.show_state
		KEY_3:
			hud.show_input = not hud.show_input
		KEY_4:
			editor.visible = not editor.visible
		KEY_5:
			var i := BUFFER_STEPS.find(int(data.settings.input_buffer_frames))
			data.settings.input_buffer_frames = BUFFER_STEPS[(i + 1) % BUFFER_STEPS.size()]
		KEY_6:
			data.settings.tap_jump = not data.settings.tap_jump
		KEY_7:
			data.settings.interpolate_rendering = not data.settings.interpolate_rendering
		KEY_8:
			if not world.training.is_empty():
				_toggle_dummy()
			_toggle_second_player()
		KEY_0:
			hud.show_report = not hud.show_report
		KEY_9:
			_switch_character()
		KEY_H:
			help.visible = not help.visible
