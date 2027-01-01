extends Node
## Pictures of the fighters, taken of the real models: one of each head for the menus and the stocks,
## a live head for each player's card in a match, and big live ones for the fighter select and the results.
## Each has a small world of its own.

const Wear := preload("res://view/skin.gd")
const Face := preload("res://view/face.gd")
## One for each who can play at once.
const MOST := 4
const HEAD_SIZE := Vector2i(160, 160)
const BODY_SIZE := Vector2i(560, 620)
## Where the camera of a big picture stands, and where it stands for a winner, who needs more room for his arms.
const NEAR := Vector3(0.0, 0.92, 4.7)
const WIDE := Vector3(0.0, 1.0, 5.3)
## What a fighter does when somebody picks him, and when he has won.
const PICKED := "antic"
const WON := "win"

var main
## {fighter id: texture}, each in his own colours.
var heads := {}
## The bosses, who are met once in an evening, if at all. They are fetched while nobody waits for them, and then stay: {id: model, or null}
var _bosses := {}
## For each side, the head of somebody who wears other ones.
var _others: Array = []
## The live pictures: [{view, holder, camera, player, id, color, face, mood}]
var _live: Array = []
## The same for the heads on the players' cards.
var _cards: Array = []
var _msaa := Viewport.MSAA_4X
## The heads on the cards are drawn again after so many ticks.
var _every := 1
## The skins a press away from those on show, for each big picture: {path: texture, or null while it is on its way}.
## A press would be felt if they were only fetched then.
var _near: Array = [{}, {}, {}, {}]
## Those on their way.
var _coming: Array = []


func _ready() -> void:
	for id in main.data.settings.roster:
		_keep_head(id)
	for id in main.data.settings.bosses:
		_bosses[id] = null
		ResourceLoader.load_threaded_request(_model_of(id))
	for i in MOST:
		var other := _studio(HEAD_SIZE)
		other.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_others.append(other)
		var card := _studio(HEAD_SIZE)
		card.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_cards.append(card)
		var set_ := _studio(BODY_SIZE)
		set_.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_.camera.fov = 26.0
		set_.camera.position = NEAR
		_live.append(set_)


func _model_of(id: String) -> String:
	return "res://models/%s.glb" % id


func _keep_head(id: String) -> void:
	var set_ := _studio(HEAD_SIZE)
	_take_head(set_, id, 0)
	heads[id] = set_.view.get_texture()


## The still head of anybody, in his own colours. Waits for a boss who is not there yet.
func still(id: String) -> Texture2D:
	if _bosses.has(id) and _bosses[id] == null:
		_bosses[id] = ResourceLoader.load_threaded_get(_model_of(id))
	if not heads.has(id):
		_keep_head(id)
	return heads[id]


func set_quality(msaa: int, every: int) -> void:
	_msaa = msaa as Viewport.MSAA
	_every = every
	for set_ in _live + _cards:
		set_.view.msaa_3d = _msaa


func _studio(size: Vector2i) -> Dictionary:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = _msaa
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.82)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	var room := WorldEnvironment.new()
	room.environment = env
	view.add_child(room)
	for l in [[Vector3(-38, 28, 0), Color(1.0, 0.94, 0.86), 2.0], [Vector3(-18, 200, 0), Color(1.0, 0.70, 0.45), 2.0]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = l[0]
		light.light_color = l[1]
		light.light_energy = l[2]
		view.add_child(light)
	var camera := Camera3D.new()
	view.add_child(camera)
	var holder := Node3D.new()
	view.add_child(holder)
	return {"view": view, "holder": holder, "camera": camera, "player": null, "id": "", "color": 0, "eye": null, "face": null, "last_face": null, "mood": "focus", "drawn": -1}


## One still of a head, with the look he likes best.
func _take_head(set_: Dictionary, id: String, color: int) -> void:
	_put(set_, id, color)
	set_.face.put_on(Face.eyes_of(id).get("portrait", "focus"))
	_frame_head(set_, id)
	set_.view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The still head of the fighter on this side, in the colours he wears.
func head(i: int, id: String, color: int) -> Texture2D:
	if color == 0:
		return still(id)
	var set_: Dictionary = _others[i]
	if set_.id != id or set_.color != color:
		_take_head(set_, id, color)
	return set_.view.get_texture()


func _put(set_: Dictionary, id: String, color := 0) -> void:
	for child in set_.holder.get_children():
		set_.holder.remove_child(child)
		child.queue_free()
	var model: Node3D = load(_model_of(id)).instantiate()
	model.rotation_degrees.y = -62.0
	set_.holder.add_child(model)
	set_.player = model.find_children("*", "AnimationPlayer")[0]
	# Moved by hand, or his clips would wipe the expression off his face again.
	set_.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	set_.id = id
	set_.color = color
	var idle: Animation = set_.player.get_animation("idle")
	idle.loop_mode = Animation.LOOP_LINEAR
	for clip in [PICKED, WON]:
		set_.player.set_blend_time(clip, "idle", 0.2)
	set_.player.play("idle")
	set_.player.advance(0.0)
	# The model before him is freed at the end of the frame, and needs his eyes until then.
	set_.last_face = set_.face
	set_.eye = Wear.dress(model, id, color)
	set_.face = Face.new(model.find_children("*", "Skeleton3D")[0], id, set_.eye)


## Fetches these skins without holding up the game, and lets go of the others.
func keep_near(slot: int, paths: Array) -> void:
	var had: Dictionary = _near[slot]
	_near[slot] = {}
	for path in paths:
		_near[slot][path] = had.get(path)
		if _near[slot][path] == null and not _coming.has(path):
			ResourceLoader.load_threaded_request(path)
			_coming.append(path)


## Everything that was sent for is taken in, even if nobody wants it any more.
func _collect() -> void:
	for path in _coming.filter(func(p): return ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		var skin := ResourceLoader.load_threaded_get(path)
		_coming.erase(path)
		for all in _near:
			if all.has(path):
				all[path] = skin
	for id in _bosses:
		if _bosses[id] == null and ResourceLoader.load_threaded_get_status(_model_of(id)) == ResourceLoader.THREAD_LOAD_LOADED:
			still(id)


## The big ones breathe, blink, and shout while they show off.
func _physics_process(delta: float) -> void:
	_collect()
	for set_ in _live:
		if set_.face and set_.view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			set_.player.advance(delta)
			set_.face.talk = main.sounds.voices.mouth_of(set_.id)
			var face: Array = set_.face.showing(set_.player.current_animation, set_.player.current_animation_position * 60.0)
			if face.is_empty():
				set_.face.ease_to(set_.mood)
			else:
				set_.face.ease_to(face[0], face[1])


## The head on a player's card. It wears the face the fighter himself is making.
func card(i: int, id: String, face: Face, color := 0) -> Texture2D:
	var set_: Dictionary = _cards[i]
	var tick := Engine.get_physics_frames()
	if set_.id != id or set_.color != color:
		_put(set_, id, color)
		_frame_head(set_, id)
	elif set_.drawn == tick or (tick + i) % _every != 0:
		# Never more often than a face can change, and with a lighter picture not every time. The two take turns.
		return set_.view.get_texture()
	set_.drawn = tick
	set_.view.render_target_update_mode = SubViewport.UPDATE_ONCE
	set_.face.copy(face)
	return set_.view.get_texture()


## Close up on the face, wherever the pose has it. A bigger head is seen from further away.
func _frame_head(set_: Dictionary, id: String) -> void:
	var skeleton: Skeleton3D = set_.holder.find_children("*", "Skeleton3D", true, false)[0]
	skeleton.force_update_all_bone_transforms()
	var head := skeleton.find_bone("head")
	var at: Vector3 = skeleton.get_parent().transform * skeleton.get_bone_global_pose(head).origin
	at = set_.holder.get_child(0).transform * at
	set_.camera.fov = 24.0
	set_.camera.position = at + Vector3(0.04, 0.16, 1.75) * float(Face.eyes_of(id).get("portrait_far", 1.0))


## Puts a fighter in one of the big pictures, seen from the left or the right, and returns it.
func live(slot: int, id: String, color := 0, wide := false) -> Texture2D:
	var set_: Dictionary = _live[slot]
	# Somebody very big is seen from further away.
	set_.camera.position = (WIDE if wide else NEAR) * float(Face.eyes_of(id).get("body_far", 1.0))
	if set_.id != id:
		_put(set_, id, color)
	elif set_.color != color:
		# He changes where he stands, without starting over.
		set_.color = color
		Wear.wear(set_.holder.get_child(0), id, color, set_.eye)
	set_.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return set_.view.get_texture()


## Shows off once, then goes back to standing, in this mood.
func show_off(slot: int, clip := PICKED, mood := "grin") -> void:
	var set_: Dictionary = _live[slot]
	set_.mood = mood
	if set_.player and set_.player.has_animation(clip):
		set_.player.play(clip, 0.15)
		set_.player.queue("idle")


## Nobody is looking at the big pictures any more, from this one on.
func rest(from := 0) -> void:
	for slot in range(from, _live.size()):
		_live[slot].view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		keep_near(slot, [])
