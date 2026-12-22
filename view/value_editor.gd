extends PanelContainer
## Live editor for the character, its moves and the shared rules. A change
## applies on the next simulation frame. Save writes everything back to the files.

const GameData := preload("res://sim/game_data.gd")

var main
var _status := Label.new()
var _list := VBoxContainer.new()
var _pick := OptionButton.new()


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", panel_style())
	set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	offset_left = -370
	offset_top = 10
	offset_right = -10
	offset_bottom = -10
	var box := VBoxContainer.new()
	add_child(box)
	var bar := HBoxContainer.new()
	box.add_child(bar)
	for b in [["Save to file", _save], ["Reload from file", _reload]]:
		var button := Button.new()
		button.text = b[0]
		button.focus_mode = FOCUS_NONE
		button.pressed.connect(b[1])
		bar.add_child(button)
	_status.text = "Live. Click the stage to play."
	box.add_child(_status)
	_pick.focus_mode = FOCUS_NONE
	_pick.item_selected.connect(func(_i): _build())
	box.add_child(_pick)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_list)
	rebuild()


static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.05, 0.09, 0.92)
	s.set_content_margin_all(12)
	return s


func is_typing() -> bool:
	return visible and get_viewport().gui_get_focus_owner() is LineEdit


## Clicking the game gives the keyboard back to the character.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and is_typing() and not get_global_rect().has_point(event.position):
		get_viewport().gui_release_focus()


func rebuild() -> void:
	var was := maxi(_pick.selected, 0)
	_pick.clear()
	_pick.add_item(main.character.name)
	_pick.add_item("Shared rules")
	for id in main.character.moves:
		_pick.add_item("Move: " + main.character.moves[id].name)
	_pick.select(was if was < _pick.item_count else 0)
	_build()


func _build() -> void:
	for child in _list.get_children():
		child.queue_free()
	match _pick.selected:
		0:
			_add_section(main.character.attributes, main.character.flat)
		1:
			_add_section(main.data.common_groups, main.data.common)
		_:
			_add_move(main.character.moves.values()[_pick.selected - 2])


func _add_head(text: String) -> void:
	var head := Label.new()
	head.text = text
	head.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	_list.add_child(head)


func _add_section(groups: Dictionary, flat: Dictionary) -> void:
	for g in groups:
		_add_head(g)
		for key in groups[g]:
			_add_number(key, groups[g], key, GameData.is_integer_key(key), func(v): flat[key] = v)


func _add_move(move: Dictionary) -> void:
	_add_head(move.name)
	_add_numbers(move)
	for part in ["throw", "pummel"] + GameData.SPECIAL_PARTS:
		if move.has(part):
			_add_head(part.capitalize())
			_add_numbers(move[part])
			for thrown in [move[part], move[part].get("blast", {})]:
				if thrown.has("box"):
					_add_head("What %s hits with" % part)
					_add_numbers(thrown.box)
	for box in move.hitboxes:
		_add_head("Hitbox %d%s" % [box.id, "  on " + box.at if box.has("at") else ""])
		_add_numbers(box)


## A row for every number in a move or hitbox. Pairs get one row per half.
func _add_numbers(d: Dictionary) -> void:
	for key in d:
		if key == "id":
			continue
		if d[key] is bool:
			_add_check(key, d)
			continue
		if key == "autocancel" or key == "refresh":
			for i in d[key].size():
				if key == "refresh":
					_add_number("refresh %d, frame" % (i + 1), d[key][i], "frame", true)
					continue
				for j in 2:
					_add_number("autocancel %d, %s" % [i + 1, ["first", "last"][j]], d[key][i], j, true)
			continue
		if d[key] is int or d[key] is float:
			_add_number(key, d, key, d[key] is int)
		elif key == "active" or key == "pos":
			var halves := ["first", "last"] if key == "active" else ["forward", "up"]
			for i in 2:
				_add_number("%s, %s" % [key, halves[i]], d[key], i, key == "active")


func _add_check(key: String, d: Dictionary) -> void:
	var check := CheckBox.new()
	check.text = key
	check.button_pressed = d[key]
	check.focus_mode = FOCUS_NONE
	check.add_theme_font_size_override("font_size", 14)
	check.add_theme_color_override("checkbox_unchecked_color", Color(5, 5, 5))
	check.toggled.connect(func(on):
		d[key] = on
		_status.text = "%s = %s (not saved)" % [key, on])
	_list.add_child(check)


## Edits holder[key] in place, where holder is a dictionary or a list.
func _add_number(text: String, holder: Variant, key: Variant, whole: bool, also := Callable()) -> void:
	var row := HBoxContainer.new()
	_list.add_child(row)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 14)
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = -100 if holder is Array else -360 if holder[key] < 0 else 0
	spin.max_value = 1000
	spin.step = 1.0 if whole else 0.0001
	spin.custom_arrow_step = 1.0 if whole else 0.01 if absf(holder[key]) < 4.0 else 1.0
	spin.value = holder[key]
	spin.value_changed.connect(func(v):
		holder[key] = int(v) if whole else v
		if also.is_valid():
			also.call(holder[key])
		_status.text = "%s = %s (not saved)" % [text, holder[key]])
	spin.get_line_edit().text_submitted.connect(func(_t): get_viewport().gui_release_focus.call_deferred())
	row.add_child(spin)


func _save() -> void:
	get_viewport().gui_release_focus()
	var c: Dictionary = main.character
	var file := {"name": c.name, "description": c.description, "attributes": c.attributes, "hurtboxes": c.hurtboxes}
	var ok := GameData.save_json("res://data/characters/%s.json" % c.id, file)
	ok = GameData.save_json("res://data/common.json", main.data.common_groups) and ok
	if not c.moves.is_empty():
		ok = GameData.save_json("res://data/moves/%s.json" % c.id, c.moves) and ok
	_status.text = "Saved to the data folder" if ok else "Could not write the files"


## Fills the existing dictionaries, because the fighters hold references to them.
func _reload() -> void:
	var fresh := GameData.load_character(main.character.id)
	_copy(fresh.attributes, main.character.attributes, main.character.flat)
	var common := GameData.load_json("res://data/common.json")
	GameData.flatten(common)
	_copy(common, main.data.common_groups, main.data.common)
	main.character.moves.clear()
	main.character.moves.merge(fresh.moves)
	rebuild()
	_status.text = "Reloaded from file"


func _copy(from: Dictionary, groups: Dictionary, flat: Dictionary) -> void:
	for g in from:
		for k in from[g]:
			groups[g][k] = from[g][k]
			flat[k] = from[g][k]
