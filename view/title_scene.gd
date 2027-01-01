extends Node
## The fighters on the right of the main menu, in a small world of their own with one camera: whoever was picked last, the
## boss of the Arcade, two face to face, and Halvard who shows on Flak what training is about. When another row is
## chosen, some leave and others come in. Decoration only.

const Combat := preload("res://sim/combat.gd")
const GameData := preload("res://sim/game_data.gd")
const Colors := preload("res://view/colors.gd")

const FOV := 26.0
## So much of the world is in the picture where they stand, from top to bottom, in metres. And how high the camera is.
const TALL := 2.8
const EYE := 1.28
## The picture begins here, as a part of the width of the screen, and goes on to the right edge.
const LEFT := 0.34
## In a window narrower than this the camera sees more, so that two still fit beside each other.
const SHAPE := 16.0 / 9.0

## Who stands where, in metres from the middle of the picture, and which way he looks: 0 is right at the camera's left.
## Whoever stands alone is nearer.
const ALONE := [[Vector3(0.375, 0.236, 1.46), -112.0]]
## That is right for somebody whose head begins this high. Smaller ones come nearer still, but not so much that they look as
## tall. Their feet stay so far below the middle of the picture, as a part of its height.
const ALONE_TALL := 1.30
const NEARER := 0.55
## Tall ones step back only a little: they may fill the picture.
const STEPS_BACK := 1.05
const FEET := 0.49
const PLACES := {
	"versus": ALONE, "arcade": ALONE, "survival": ALONE,
	# Far enough back for the hand that he lifts above his hat.
	"solo": [[Vector3(0.56, -0.26, -0.80), -112.0]],
	"online": [[Vector3(-0.30, 0.0, 0.10), -40.0], [Vector3(1.02, 0.0, -0.20), -136.0]],
	"training": [[Vector3(-0.42, -0.06, -0.55), -48.0], [Vector3(1.00, -0.06, -0.55), -132.0]],
}
## Always these two, whoever was picked last.
const TEACHER := "halvard"
const PUPIL := "flak"

## They come in from so far out, and are there after so many seconds. Those before them leave quicker.
const AWAY := 3.0
const COMES := 0.30
const LEAVES := 0.13
## The next ones wait until those before them are this far out.
const MAKES_ROOM := 0.45
## They show off a moment after they have come, and then again after so many seconds.
const FIRST_ANTIC := 0.45
const NEXT_ANTIC := 9.0

# What Halvard shows, in seconds from the beginning of each round.
const MOVE := "fsmash"
const SWINGS := 0.85
## The blade is at its best on this frame, before the tip comes down in front of him.
const LANDS := 11.3
## Flak comes back after so long, and the next round begins.
const RETURNS := 1.05
const RETURN_TAKES := 0.50
const ROUND := 3.1
## How fast he flies, in metres a second for each point of knockback, and how steeply.
const FLIES := 0.088
const STEEP := 0.42
const FALLS := 4.5

var main
## Which one is wanted right now: a name from PLACES, or "" for none.
var wanted := ""
## What was there when the blow landed: {name, damage, launch}
var blow := {}
## Seconds since it landed, or -1 before.
var since_blow := -1.0

var _studio: Dictionary = {}
## {name: {root, cast: [{id, color}], actors, shown: 0 to 1, age, antic}}
var _scenes := {}
var _round := 0.0
## The frames in which nobody moves as the blow lands.
var _freeze := 0.0


func _ready() -> void:
	_studio = main.portraits.studio(Vector2i(16, 16))
	_studio.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera: Camera3D = _studio.camera
	camera.fov = FOV
	camera.position = Vector3(0.0, EYE, TALL * 0.5 / tan(deg_to_rad(FOV * 0.5)))
	blow = _blow()


## The blow in numbers, from the move itself, on somebody without a scratch.
func _blow() -> Dictionary:
	var move: Dictionary = GameData.load_character(TEACHER).moves[MOVE]
	var hit: Dictionary = move.hitboxes[0]
	var kb := Combat.knockback(hit.damage, hit.damage, GameData.load_character(PUPIL).flat.weight, hit.kbg, hit.bkb)
	return {"name": move.name, "damage": int(hit.damage), "launch": roundi(kb), "at": LANDS / 60.0, "hold": Combat.hitlag(hit.damage) / 60.0, "length": move.frames / 60.0}


# --- Who is there ---

func cast_of(scene: String) -> Array:
	var solo = main.solo
	match scene:
		"versus":
			return _played().slice(0, 1)
		"online":
			return _played()
		"solo":
			return [{"id": main.data.settings.bosses[0], "color": 0}]
		"training":
			return [{"id": TEACHER, "color": 0}, {"id": PUPIL, "color": 0}]
		"arcade":
			return [{"id": solo.kept.fighter, "color": solo.kept.color}] if solo.has_kept() else []
		"survival":
			return [{"id": solo.survival_kept.fighter, "color": solo.survival_kept.color}] if solo.survival_kept else []
	return []


## The first two of the last match, in what they wore.
func _played() -> Array:
	var two: Array = main.menus.everyone().slice(0, 2)
	var worn := Colors.apart(two)
	return range(2).map(func(i): return {"id": two[i].id, "color": int(worn[i])})


func show(scene: String) -> void:
	if scene == wanted:
		return
	wanted = scene
	if scene == "":
		_studio.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		# A picture of this size is not worth keeping during a match.
		_studio.view.size = Vector2i(16, 16)
		for s in _scenes.values():
			s.shown = 0.0
			s.root.visible = false
		return
	_studio.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Puts up those of this scene, unless they stand there already, dressed as they should be.
func _ensure(scene: String) -> Dictionary:
	var cast := cast_of(scene)
	if _scenes.has(scene):
		if _scenes[scene].cast == cast:
			return _scenes[scene]
		_scenes[scene].root.queue_free()
	var root := Node3D.new()
	root.visible = false
	_studio.holder.add_child(root)
	var actors := []
	for i in cast.size():
		var spot: Array = PLACES[scene][i]
		var holder := Node3D.new()
		holder.rotation_degrees.y = spot[1]
		root.add_child(holder)
		var a: Dictionary = main.portraits.actor(holder, cast[i].id, cast[i].color)
		a.merge({"holder": holder, "home": spot[0] if PLACES[scene] != ALONE else _place_alone(a.model), "mood": "focus"})
		holder.position = a.home
		actors.append(a)
	_scenes[scene] = {"root": root, "cast": cast, "actors": actors, "shown": 0.0, "age": 0.0, "antic": FIRST_ANTIC, "turn": 0}
	return _scenes[scene]


func _place_alone(model: Node3D) -> Vector3:
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
	var tall: float = (skeleton.get_parent().transform * skeleton.get_bone_global_rest(skeleton.find_bone("head")).origin).y
	var camera: Vector3 = _studio.camera.position
	var usual: Vector3 = ALONE[0][0]
	var far := (camera.z - usual.z) * lerpf(1.0, minf(tall / ALONE_TALL, STEPS_BACK), NEARER)
	return Vector3(usual.x, EYE - FEET * 2.0 * far * tan(deg_to_rad(FOV * 0.5)), camera.z - far)


## While nothing else goes on, gets the others ready one by one, so that no row has to wait for its picture.
func prepare() -> void:
	for scene in ["training", "online", "solo", "versus"]:
		var cast := cast_of(scene)
		if not _scenes.has(scene) or _scenes[scene].cast != cast:
			if cast.all(func(c): return main.portraits.is_there(c.id)):
				_ensure(scene)
			return


# --- Moving ---

## wide and high: the screen, in the units of the menus. pixels: how many real ones each of them has.
func age(delta: float, wide: float, high: float, pixels: float) -> void:
	if wanted == "":
		return
	delta = minf(delta, 0.05)
	var sharp: float = pixels * main.picture.now().sharpness / 100.0
	var size := Vector2i(Vector2(wide * (1.0 - LEFT), high) * sharp)
	if _studio.view.size != size:
		_studio.view.size = size
	_studio.view.msaa_3d = main.portraits.edges()
	var camera: Camera3D = _studio.camera
	var usual := tan(deg_to_rad(FOV * 0.5))
	var half := usual * maxf(SHAPE / (wide / high), 1.0)
	camera.fov = rad_to_deg(atan(half)) * 2.0
	# Without lifting their feet off the lower edge.
	camera.v_offset = (half - usual) * camera.position.z
	var now := _ensure(wanted)
	var crowd := 0.0
	for name in _scenes:
		if name != wanted:
			crowd = maxf(crowd, _scenes[name].shown)
	var is_resting := true
	for name in _scenes:
		var s: Dictionary = _scenes[name]
		if name != wanted:
			s.shown = move_toward(s.shown, 0.0, delta / LEAVES)
		elif crowd <= MAKES_ROOM:
			if s.shown == 0.0:
				_begin(s)
			s.shown = move_toward(s.shown, 1.0, delta / COMES)
		is_resting = is_resting and s.shown in [0.0, 1.0]
		s.root.visible = s.shown > 0.0
		if not s.root.visible:
			continue
		s.root.position.x = AWAY * pow(1.0 - s.shown, 2.6)
		s.age += delta
		if name == "training":
			_drill(s, delta)
		else:
			_pass_time(s, delta)
	if is_resting and now.shown == 1.0 and now.age > 0.8:
		prepare()


func _begin(s: Dictionary) -> void:
	s.age = 0.0
	s.antic = FIRST_ANTIC
	s.turn = 0
	_round = 0.0
	since_blow = -1.0
	_freeze = 0.0
	for a in s.actors:
		a.holder.position = a.home
		a.mood = "focus"
		a.player.clear_queue()
		a.player.play("idle", 0.0)


## They breathe, and take turns in showing off.
func _pass_time(s: Dictionary, delta: float) -> void:
	if s.age >= s.antic:
		var a: Dictionary = s.actors[s.turn % s.actors.size()]
		s.turn += 1
		s.antic = s.age + NEXT_ANTIC / s.actors.size()
		a.mood = "grin"
		a.player.play(main.portraits.PICKED, 0.15)
		a.player.queue("idle")
	for a in s.actors:
		_move(a, delta)


func _move(a: Dictionary, delta: float) -> void:
	a.player.advance(delta)
	var face: Array = a.face.showing(a.player.current_animation, a.player.current_animation_position * 60.0)
	if face.is_empty():
		a.face.ease_to(a.mood)
	else:
		a.face.ease_to(face[0], face[1])


## One blow after the other. Flak takes it, flies out of the picture, and comes back for more.
func _drill(s: Dictionary, delta: float) -> void:
	var he: Dictionary = s.actors[0]
	var other: Dictionary = s.actors[1]
	if _freeze > 0.0:
		_freeze -= delta
		since_blow += delta
		# He shakes where he stands.
		other.holder.position.x = other.home.x + 0.035 * (1.0 if int(_freeze * 60.0) % 4 < 2 else -1.0)
		he.face.ease_to("roar")
		other.face.ease_to("pain")
		return
	var was := _round
	_round += delta
	if was < SWINGS and _round >= SWINGS:
		he.player.play(MOVE, 0.06)
		he.player.advance(0.0)
	var lands: float = SWINGS + blow.at
	if was < lands and _round >= lands:
		since_blow = 0.0
		_freeze = blow.hold
		other.player.play("hurt_ground", 0.0)
		other.player.advance(0.05)
		other.face.put_on("pain")
	elif since_blow >= 0.0:
		since_blow += delta
	var flown := _round - lands
	var back := _round - lands - RETURNS
	if was >= lands and flown < RETURNS:
		if was - lands < delta:
			other.player.play("tumble" if other.player.has_animation("tumble") else "hurt_air", 0.05)
		var fast: float = blow.launch * FLIES
		other.holder.position = other.home + Vector3(fast * flown, fast * STEEP * flown - FALLS * flown * flown * 0.5, 0.0)
	elif back >= 0.0:
		if back - delta < 0.0:
			other.player.play("run", 0.0)
		var t := minf(back / RETURN_TAKES, 1.0)
		other.holder.position = other.home + Vector3(AWAY * (1.0 - t) * (1.0 - t * 0.35), 0.0, 0.0)
		if t >= 1.0 and other.player.current_animation == "run":
			other.player.play("idle", 0.16)
	if he.player.current_animation == MOVE and _round >= SWINGS + blow.length * 0.9:
		he.player.play("idle", 0.22)
	he.mood = "focus"
	other.mood = "focus" if back >= 0.0 or flown < 0.0 else "pain"
	_move(he, delta)
	_move(other, delta)
	if _round >= ROUND:
		_round = 0.0
		since_blow = -1.0


# --- For whoever draws it ---

func picture() -> Texture2D:
	return _studio.view.get_texture()


## Is anybody to be seen?
func is_on() -> bool:
	return wanted != "" and _scenes.values().any(func(s): return s.shown > 0.0)


## How much of this one is there, 0 to 1.
func shown(scene: String) -> float:
	return _scenes[scene].shown if _scenes.has(scene) else 0.0


## Where somebody's feet are in the picture, for his shadow: [[spot, radius], ...], in parts of the picture's size.
func feet() -> Array:
	var out := []
	var view: SubViewport = _studio.view
	for s in _scenes.values():
		if s.shown == 0.0:
			continue
		for a in s.actors:
			var at: Vector3 = a.holder.global_position
			var ground := Vector3(at.x, a.home.y, at.z)
			var spot: Vector2 = _studio.camera.unproject_position(ground) / Vector2(view.size)
			var side: Vector2 = _studio.camera.unproject_position(ground + Vector3(0.42, 0, 0)) / Vector2(view.size)
			out.append([spot, (side.x - spot.x) * clampf(1.0 - (at.y - a.home.y) * 0.6, 0.0, 1.0)])
	return out


## Where the blow lands, in parts of the picture's size.
func contact() -> Vector2:
	return _studio.camera.unproject_position(PLACES.training[1][0] + Vector3(-0.22, 0.80, 0.35)) / Vector2(_studio.view.size)


func scene_age() -> float:
	return _scenes[wanted].age if _scenes.has(wanted) else 0.0
