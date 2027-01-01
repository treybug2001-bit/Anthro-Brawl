extends Node
## How much work goes into the picture: three levels, a mix of your own, or whatever this computer can keep up with.
## The levels are in data/picture.json. Nothing in here touches the game itself.

const GameData := preload("res://sim/game_data.gd")
const PARTS := ["sharpness", "edges", "shadows", "light"]
const CHOICES := ["auto", "low", "medium", "high", "own"]

var main
var how: Dictionary
## Has the picture been slow for a while? Seconds since the last change, and the frames seen since then.
var _age := 0.0
var _frames := 0
var _time := 0.0
var _work: Array = []
var _is_measuring := false


func _ready() -> void:
	how = GameData.load_json("res://data/picture.json")
	_clean()
	if main.data.settings.picture_found != "high":
		# Maybe something else kept the computer busy last time. Too much is noticed within seconds.
		main.data.settings.picture_found = how.order[how.order.find(main.data.settings.picture_found) + 1]
	apply()


## Nothing but what there is, whatever a file says.
func _clean() -> void:
	var s: Dictionary = main.data.settings
	if not s.picture in CHOICES:
		s.picture = "auto"
	if not s.picture_found in how.order:
		s.picture_found = "high"
	for part in ["edges", "shadows", "light"]:
		if not how[part].has(s[part]):
			s[part] = how.levels.high[part]
	s.sharpness = clampi(int(s.sharpness), int(how.least_sharpness), 100)
	if how.frame_limits.find(float(s.frame_limit)) < 0:
		s.frame_limit = 0


## "low", "medium", "high" or "own".
func level() -> String:
	return main.data.settings.picture_found if main.data.settings.picture == "auto" else main.data.settings.picture


## What is drawn right now: {sharpness, edges, shadows, light, heads_every}
func now() -> Dictionary:
	if level() != "own":
		return how.levels[level()]
	var out := {"heads_every": how.own_heads_every}
	for part in PARTS:
		out[part] = main.data.settings[part]
	return out


func choose(which: String) -> void:
	main.data.settings.picture = which
	if which == "auto":
		main.data.settings.picture_found = "high"
	apply()


## One part changed by hand makes it a mix of one's own, with everything else as it is.
func change(part: String, value: Variant) -> void:
	var mine := now().duplicate()
	mine[part] = value
	for p in PARTS:
		main.data.settings[p] = mine[p]
	main.data.settings.picture = "own"
	apply()


func apply() -> void:
	var s: Dictionary = main.data.settings
	var p := now()
	var view := get_viewport()
	var edges: Dictionary = how.edges[p.edges]
	view.msaa_3d = int(edges.msaa) as Viewport.MSAA
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if edges.quick else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if p.sharpness < 100 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = p.sharpness / 100.0
	var shadows: Dictionary = how.shadows[p.shadows]
	if not shadows.is_empty():
		RenderingServer.directional_shadow_atlas_set_size(int(shadows.size), true)
		RenderingServer.directional_soft_shadow_filter_set_quality(int(shadows.softness) as RenderingServer.ShadowQuality)
		# The lamp over a ring. It is the only one that casts any, so it gets a quarter of the room.
		view.positional_shadow_atlas_size = int(shadows.size)
		view.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)
	Engine.max_fps = int(s.frame_limit)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if s.vsync else DisplayServer.VSYNC_DISABLED)
	main.portraits.set_quality(int(edges.msaa), int(p.heads_every))
	main.stage_view.light_up()
	look_again()


## The light of a stage, whenever one is put up.
func dress(env: Environment, sun: DirectionalLight3D) -> void:
	var p := now()
	env.glow_enabled = how.light[p.light].glow
	env.ssao_enabled = how.light[p.light].corners
	sun.shadow_enabled = not how.shadows[p.shadows].is_empty()
	look_again()


# --- Automatic ---

## Begins to watch afresh. The first moments after a change do not count.
func look_again() -> void:
	_age = 0.0
	_frames = 0
	_time = 0.0
	_work.clear()


func is_watching() -> bool:
	return main.data.settings.picture == "auto" and level() != how.order[0]


func _process(delta: float) -> void:
	var rid := get_viewport().get_viewport_rid()
	if is_watching() != _is_measuring:
		_is_measuring = is_watching()
		RenderingServer.viewport_set_measure_render_time(rid, _is_measuring)
	if _is_measuring:
		if get_window().has_focus():
			watch(delta, RenderingServer.viewport_get_measured_render_time_gpu(rid))
		else:
			# In the background everything may be slow.
			look_again()


## One more picture that took this long, and kept the graphics card busy for so many milliseconds. Too slow, and because of
## the graphics card? Then one level less will do.
func watch(delta: float, busy_ms: float) -> void:
	if not is_watching():
		return
	var a: Dictionary = how.automatic
	_age += delta
	if _age < a.settle_seconds:
		return
	_frames += 1
	_time += delta
	_work.append(busy_ms)
	if _time < a.look_seconds:
		return
	_work.sort()
	# The blur behind the menus is work that no match has to do.
	var most: float = a.busy_above_ms * (a.blurred_times if main.menus.is_blurred() else 1.0)
	var is_slow: bool = _frames / _time < a.slow_below_fps and _work[_work.size() / 2] > most
	_frames = 0
	_time = 0.0
	_work.clear()
	if is_slow:
		main.data.settings.picture_found = how.order[how.order.find(level()) - 1]
		apply()
		main.keep_choices()
