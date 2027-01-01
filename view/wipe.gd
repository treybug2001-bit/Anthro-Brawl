extends Control
## From one menu to the next: the old picture stays for a moment while the chosen row flashes, and is then swept off the
## screen along a leaning line. The next menu is there from the first moment and already takes what is pressed.

const Style := preload("res://view/style.gd")

## The flash, and then the sweep, in seconds.
const HOLDS := 0.07
const SWEEPS := 0.20
const LEAN := 150.0

var main
## The last picture of the old menu, kept on the graphics card.
var _old: Texture2DRD
var _copy := RID()
var _wide := Vector2i.ZERO
var _age := 9.0
## The row that was picked, or nothing. And whether it goes back, to the other side.
var _row := Rect2()
var _back := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	var device := RenderingServer.get_rendering_device()
	if _old:
		_old.texture_rd_rid = RID()
	if device and _copy.is_valid():
		device.free_rid(_copy)
	_copy = RID()


func is_on() -> bool:
	return visible


func begin(row := Rect2(), back := false) -> void:
	if not _take_picture():
		return
	_row = row
	_back = back
	_age = 0.0
	visible = true
	queue_redraw()


func stop() -> void:
	visible = false


## Copies what is on the screen right now. Nothing has to come back from the graphics card for it, so it takes no time.
func _take_picture() -> bool:
	var device := RenderingServer.get_rendering_device()
	if device == null:
		return false
	var screen := RenderingServer.texture_get_rd_texture(get_viewport().get_texture().get_rid())
	if not screen.is_valid():
		return false
	var format := device.texture_get_format(screen)
	var size_ := Vector2i(format.width, format.height)
	if not _copy.is_valid() or size_ != _wide:
		_let_go()
		var ours := RDTextureFormat.new()
		ours.width = format.width
		ours.height = format.height
		ours.format = format.format
		ours.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
		_copy = device.texture_create(ours, RDTextureView.new())
		if not _copy.is_valid():
			return false
		_wide = size_
		_old = Texture2DRD.new()
		_old.texture_rd_rid = _copy
	return device.texture_copy(screen, _copy, Vector3.ZERO, Vector3.ZERO, Vector3(size_.x, size_.y, 1), 0, 0, 0, 0) == OK


func _process(delta: float) -> void:
	if not visible:
		return
	# The first picture of the next menu may take longer. The sweep is not to be over by then.
	_age += minf(delta, 1.0 / 40.0)
	if _age >= HOLDS + SWEEPS:
		visible = false
	queue_redraw()


func _draw() -> void:
	var t := clampf((_age - HOLDS) / SWEEPS, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var edge := lerpf(-LEAN - 30.0, size.x + 60.0, t)
	if _back:
		edge = size.x - edge
	var top := Vector2(edge + LEAN * (1.0 if not _back else 0.0), 0.0)
	var low := Vector2(top.x - LEAN, size.y)
	var out := size.x + LEAN * 2.0 if not _back else -LEAN * 2.0
	var all := PackedVector2Array([top, Vector2(out, 0.0), Vector2(out, size.y), low])
	# Only what is on the screen: outside of it there is no picture.
	for piece in Geometry2D.intersect_polygons(all, PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])):
		var spots := PackedVector2Array()
		for p in piece:
			spots.append(p / size)
		draw_colored_polygon(piece, Color.WHITE, spots, _old)
	if _age < HOLDS + 0.05 and _row.has_area():
		_draw_flash(clampf(_age / HOLDS, 0.0, 1.0))
	if t > 0.0:
		var way := 1.0 if not _back else -1.0
		for n in 3:
			var off := Vector2(-way * (14.0 + n * 15.0), 0.0)
			draw_line(top + off, low + off, Color(1, 1, 1, 0.34 - n * 0.10), 8.0 - n * 2.0, true)
		draw_line(top, low, Style.GOLD, 9.0, true)


## As when a blow lands: white, a little too large, with spikes at both ends.
func _draw_flash(t: float) -> void:
	var r := _row.grow(3.0 + 5.0 * t)
	Style.bar(self, r, Color(1, 1, 1, 0.95 - 0.35 * t))
	for side in 2:
		var at := Vector2(r.position.x if side == 0 else r.end.x, r.get_center().y)
		for n in 5:
			var way := Vector2.from_angle((n - 2) * 0.42 + (PI if side == 0 else 0.0))
			var far: float = (26.0 + 34.0 * t) * (1.0 - absf(n - 2) * 0.17)
			var thick := way.orthogonal() * 5.5 * (1.0 - t * 0.6)
			draw_colored_polygon(PackedVector2Array([at + way * 8.0 - thick, at + way * 8.0 + thick, at + way * far]), Style.GOLD if n % 2 == 0 else Color.WHITE)
