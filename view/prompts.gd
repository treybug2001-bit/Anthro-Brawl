extends RefCounted
## Text with keys and buttons in it: "{attack} hits". Shows whatever the player has set for that action, and
## for the device that was touched last, so the icons change the moment somebody picks up a controller.
##
## In the braces: an action from view/controls.gd, with "+" for every key it has and not only the first; "side" and
## "move" for directions; "rs" for the right stick; "ok", "back", "more", "color", "team", "extra", "fewer", "delete",
## "choose", "turn" and "steer" for the menus;
## or "=" and the plain name of a key or button.

const Style := preload("res://view/style.gd")
const Icons := preload("res://view/icons.gd")
const Controls := preload("res://view/controls.gd")
const KEYS := -1
const MENU_KEYS := {"ok": ["Enter"], "back": ["Escape"], "more": ["Tab"], "color": ["C"], "team": ["T"], "extra": ["E"], "fewer": ["Q"], "delete": ["Delete"], "choose": ["Up", "Down"], "turn": ["Left", "Right"], "steer": ["Up", "Down", "Left", "Right"]}
const MENU_BUTTONS := {"more": ["y"], "color": ["x"], "team": ["lb"], "extra": ["rt"], "fewer": ["lt"], "delete": ["x"], "choose": ["ls_tall"], "turn": ["ls_side"], "steer": ["ls_any"]}
const STICK := {"up": ["ls_up"], "down": ["ls_down"], "left": ["ls_side"], "right": ["ls_side"], "side": ["ls_side"], "move": ["ls_any"], "rs": ["rs_any"], "half": []}
## Icons that belong together. Between any others there is a slash.
const TOGETHER := ["move", "choose", "turn", "steer"]
## Parts of a controller's name that tell what is printed on it.
const MAKERS := {"gamecube": ["gamecube"], "nintendo": ["nintendo", "switch", "joy-con", "joycon"],
	"playstation": ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5", "wireless controller"]}
## Icons are this much taller than the letters around them.
const SIZE := 1.62

var main
## The parts of texts written before: {text: [[is icon, words]]}
var _parts := {}


## Who the icons are for right now: KEYS or the number of a gamepad.
func source() -> int:
	return main.devices.last_source


## Any gamepad, for texts about controllers in general.
func some_controller() -> int:
	if source() != KEYS:
		return source()
	var pads := Input.get_connected_joypads()
	return pads[0] if pads else 0


func style(from: int) -> String:
	if from == KEYS:
		return "keys"
	var wanted: String = main.data.settings.icons
	return wanted if wanted in Icons.STYLES else maker(Input.get_joy_name(from))


static func maker(name: String) -> String:
	for kind in MAKERS:
		if MAKERS[kind].any(func(part): return part in name.to_lower()):
			return kind
	return "xbox"


## The button that says yes in a menu: the lowest one, but the right one on a Nintendo controller, where that is A.
func ok_button(from: int) -> String:
	return "b" if style(from) == "nintendo" else "a"


func back_button(from: int) -> String:
	return "a" if style(from) == "nintendo" else "b"


## The keys or buttons behind a word in braces.
func icons_for(word: String, from: int) -> Array:
	if word.begins_with("="):
		return [word.substr(1)]
	if from == KEYS and MENU_KEYS.has(word):
		return MENU_KEYS[word]
	if from != KEYS:
		if word == "ok" or word == "back":
			return [ok_button(from) if word == "ok" else back_button(from)]
		if MENU_BUTTONS.has(word) or STICK.has(word):
			return MENU_BUTTONS.get(word, STICK.get(word, []))
	if word == "side" or word == "move":
		var out := []
		for way in ["left", "right"] if word == "side" else ["up", "left", "down", "right"]:
			out.append_array(main.controls.names("keyboard", way).slice(0, 1))
		return out if out else [""]
	var all := word.ends_with("+")
	var action := word.trim_suffix("+")
	var set_: String = main.devices.set_of(from)
	if not main.controls.sets[set_].has(action):
		# The keys for testing are on the keyboard only.
		set_ = "training"
	var names: Array = main.controls.names(set_, action)
	if names.is_empty():
		return [""]
	return names if all else names.slice(0, 1)


## Cuts a text into words and icons, once.
func _cut(text: String) -> Array:
	if not _parts.has(text):
		var pieces := text.split("{")
		var out := [[false, pieces[0]]]
		for piece in pieces.slice(1):
			out.append([true, piece.get_slice("}", 0)])
			out.append([false, piece.get_slice("}", 1)])
		_parts[text] = out
	return _parts[text]


func _style_of(word: String, from: int) -> String:
	# A test key is a key, also for somebody with a controller in hand.
	if from != KEYS and not word.begins_with("=") and not MENU_BUTTONS.has(word) and not STICK.has(word) and not word in ["ok", "back"]:
		if not main.controls.sets[main.devices.set_of(from)].has(word.trim_suffix("+")):
			return "keys"
	return style(from)


func width(text: String, size: int, from := source(), font := Style.plain()) -> float:
	return _go(null, Vector2.ZERO, text, size, Color.WHITE, from, font)


## Like Style.write: at is on the baseline, align 0 for left, 0.5 for centered and 1 for ending there.
func write(on: CanvasItem, at: Vector2, text: String, size: int, col := Color.WHITE, align := 0.0, from := source(), font := Style.plain()) -> void:
	if align != 0.0:
		at.x -= width(text, size, from, font) * align
	_go(on, at, text, size, col, from, font)


## Writes it, or only measures it with nothing to write on. Returns how wide it is.
func _go(on: CanvasItem, at: Vector2, text: String, size: int, col: Color, from: int, font: Font) -> float:
	var x := 0.0
	var high := size * SIZE
	# In a menu an icon and the words behind it can be clicked.
	var pointer = main.menus.pointer if on == main.menus else null
	var began := 0.0
	var word := ""
	for part in _cut(text):
		if not part[0]:
			if pointer and word != "":
				pointer.label(Rect2(at + Vector2(began, -high * 0.72), Vector2(x - began + Style.width(part[1].strip_edges(false), size, font), high)), word)
				word = ""
			if on:
				Style.write(on, at + Vector2(x, 0), part[1], size, col, 0.0, 0, font)
			x += Style.width(part[1], size, font)
			continue
		began = x
		word = part[1]
		var look := _style_of(part[1], from)
		var names := icons_for(part[1], from)
		for i in names.size():
			if on:
				Icons.put(on, at + Vector2(x, -size * 0.36), names[i], high, look, col.a)
			x += Icons.wide(names[i], high, look)
			if i < names.size() - 1:
				if part[1] in TOGETHER:
					x += high * 0.10
				else:
					# Any one of them will do.
					if on:
						Style.write(on, at + Vector2(x + size * 0.18, 0), "/", size, Color(col, col.a * 0.6), 0.0, 0, font)
					x += Style.width("/", size, font) + size * 0.36
	return x
