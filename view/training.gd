extends PanelContainer
## The training dummy's settings. Its key (T, unless changed) shows or hides the panel, and the dummy.

const ValueEditor := preload("res://view/value_editor.gd")
const LABEL_SIZE := 14

var main
## What the dummy uses. The world reads this same dictionary.
var options := {"percent": 0.0, "weight": 0.0, "reset": true, "reset_frames": 45, "meteor_cancel": false,
	"di": "none", "sdi": "none", "crouch": false, "attack": "none", "player_percent": 0.0,
	"shield": "none", "shield_hp": 60.0, "mash": false, "tech": "none", "getup": "none", "place": "stage"}

const DI := [["None", "none"], ["Best for survival", "survive"], ["In, toward attacker", "in"], ["Out, away", "out"], ["Up", "up"], ["Down", "down"], ["Random", "random"]]
const SDI := [["None", "none"], ["In, toward attacker", "in"], ["Out, away", "out"], ["Up", "up"], ["Down", "down"]]
const ATTACKS := [["Nothing", "none"], ["Jab", "jab"], ["Forward tilt", "ftilt"], ["Up tilt", "utilt"], ["Forward smash", "fsmash"],
	["Up smash", "usmash"], ["Down smash", "dsmash"], ["Shine", "shine"], ["Neutral special", "nspecial"], ["Side special", "sspecial"], ["Up special", "uspecial"], ["Down special", "dspecial"], ["Neutral air", "nair"],
	["Grab and pummel", "grab"], ["Forward throw", "fthrow"], ["Back throw", "bthrow"], ["Up throw", "uthrow"], ["Down throw", "dthrow"],
	["At the stage wall", "wall"]]
const PLACE := [["Mid-stage", "stage"], ["On the right ledge", "ledge"]]
const TECH := [["Never", "none"], ["In place", "stay"], ["Roll in, toward you", "in"], ["Roll out, away", "out"], ["Random, or miss", "random"]]
const GETUP := [["Lie still", "none"], ["Stand up", "stand"], ["Roll in, toward you", "in"], ["Roll out, away", "out"], ["Getup attack", "attack"], ["Random", "random"]]
const SHIELD := [["Down", "none"], ["Always up", "hold"], ["Up after each hit", "after"]]


func _ready() -> void:
	add_theme_stylebox_override("panel", ValueEditor.panel_style())
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	grow_horizontal = GROW_DIRECTION_BEGIN
	offset_top = 10
	offset_right = -10
	var box := VBoxContainer.new()
	add_child(box)
	var head := Label.new()
	head.text = "Training dummy"
	head.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	box.add_child(head)
	_add_choice(box, "Stands", "place", PLACE)
	_add_number(box, "Percent", "percent", 999, "%")
	_add_number(box, "Weight (0 = its own)", "weight", 400, "")
	_add_choice(box, "DI", "di", DI)
	_add_choice(box, "SDI", "sdi", SDI)
	_add_choice(box, "Tech", "tech", TECH)
	_add_choice(box, "On the floor", "getup", GETUP)
	_add_check(box, "Crouch", "crouch")
	_add_choice(box, "Shield", "shield", SHIELD)
	_add_number(box, "Shield health", "shield_hp", main.data.common.shield_max, "")
	_add_check(box, "Mash out of grabs", "mash")
	_add_choice(box, "Hits you with", "attack", ATTACKS)
	_add_number(box, "Your percent", "player_percent", 999, "%")
	_add_check(box, "Reset percents after each combo", "reset")
	_add_check(box, "Jump out of meteors", "meteor_cancel")
	_add_check(box, "Slow motion on KO hits", "ko_slow_motion", main.data.settings)
	var who := Button.new()
	who.text = "Change character"
	who.focus_mode = FOCUS_NONE
	who.add_theme_font_size_override("font_size", LABEL_SIZE)
	who.pressed.connect(func(): main.change_dummy())
	box.add_child(who)


func _add_check(box: Control, text: String, key: String, store: Dictionary = options) -> void:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = store[key]
	check.focus_mode = FOCUS_NONE
	check.add_theme_font_size_override("font_size", LABEL_SIZE)
	check.add_theme_color_override("checkbox_unchecked_color", Color(5, 5, 5))
	check.toggled.connect(func(on): store[key] = on)
	box.add_child(check)


func _add_choice(box: Control, text: String, key: String, choices: Array) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", LABEL_SIZE)
	row.add_child(label)
	var pick := OptionButton.new()
	pick.focus_mode = FOCUS_NONE
	pick.add_theme_font_size_override("font_size", LABEL_SIZE)
	for choice in choices:
		pick.add_item(choice[0])
	pick.select(choices.find_custom(func(choice): return choice[1] == options[key]))
	pick.item_selected.connect(func(i):
		options[key] = choices[i][1]
		if key == "place":
			main._place_dummy()
		elif key == "attack" and i > 0 and choices[i][1] != "wall":
			main.give_dummy_attacks(choices[i][1])
		elif choices[i][1] == "attack":
			main.give_dummy_attacks("getup_attack"))
	row.add_child(pick)


func _add_number(box: Control, text: String, key: String, most: float, suffix: String) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", LABEL_SIZE)
	row.add_child(label)
	var spin := SpinBox.new()
	spin.max_value = most
	spin.step = 1
	spin.custom_arrow_step = 10
	spin.suffix = suffix
	spin.value = options[key]
	spin.value_changed.connect(_changed.bind(key))
	spin.get_line_edit().text_submitted.connect(func(_t): get_viewport().gui_release_focus.call_deferred())
	row.add_child(spin)


func _changed(v: float, key: String) -> void:
	options[key] = v
	if key == "percent" and main.world.fighters.size() > 1:
		main.world.fighters[1].percent = v
	elif key == "shield_hp" and main.world.fighters.size() > 1:
		main.world.fighters[1].shield_hp = maxf(v, 1.0)
	elif key == "player_percent":
		main.world.fighters[0].percent = v


func is_typing() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return is_visible_in_tree() and focus is LineEdit and is_ancestor_of(focus)


## Clicking the game gives the keyboard back to the character.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and is_typing() and not get_global_rect().has_point(event.position):
		get_viewport().gui_release_focus()


func _process(delta: float) -> void:
	var in_use := get_global_rect().has_point(get_global_mouse_position()) or is_typing()
	modulate.a = main.see_through(modulate.a, Rect2() if in_use else get_global_rect(), delta)
	# The value editor uses the same corner.
	visible = main.mode == "training" and not main.world.training.is_empty() and not main.editor.visible
