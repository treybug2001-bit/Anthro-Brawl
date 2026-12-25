extends Control
## Pictures per second, in the corner. Always while the picture is being set up, otherwise on request.

const Style := preload("res://view/style.gd")

var main


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = main.data.settings.show_frame_rate or main.menus.screen == "picture"
	if visible:
		queue_redraw()


func text() -> String:
	return "%d fps" % roundi(Engine.get_frames_per_second())


func _draw() -> void:
	# Below the ping of a match online, and the version on the title.
	Style.write(self, Vector2(size.x - 14, 54), text(), 15, Style.GOOD if Engine.get_frames_per_second() >= 57.0 else Style.HOT, 1.0, 4, Style.plain())
