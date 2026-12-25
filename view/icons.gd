extends RefCounted
## Draws keys and controller buttons. A key is named as in view/controls.gd ("Space"), and so is a button ("lt").
## Sticks are "ls" and "rs", with "_up", "_down", "_side", "_tall" (up and down) or "_any" for where to push them.
##
## style is "keys", or the kind of controller: "xbox", "playstation", "nintendo" or "gamecube". The names stand for
## places on the controller, so "a" is always the lowest of the four face buttons, whatever is printed on it.

const Style := preload("res://view/style.gd")
const STYLES := ["xbox", "playstation", "nintendo", "gamecube"]

const PLATE := Color(0.17, 0.19, 0.27)
const RIM := Color(0.47, 0.52, 0.64)
const PAPER := Color(0.95, 0.96, 0.99)
const PAPER_EDGE := Color(0.52, 0.56, 0.67)
const INK := Color(0.09, 0.10, 0.16)
const LIT := Color(1.0, 0.82, 0.35)

## What is printed on the button, its colour, and the colour of the print.
const FACES := {
	"xbox": {"a": ["A", Color(0.33, 0.66, 0.22)], "b": ["B", Color(0.83, 0.20, 0.18)], "x": ["X", Color(0.13, 0.42, 0.85)], "y": ["Y", Color(0.93, 0.66, 0.08)]},
	"nintendo": {"a": ["B", Color(0.30, 0.32, 0.40)], "b": ["A", Color(0.30, 0.32, 0.40)], "x": ["Y", Color(0.30, 0.32, 0.40)], "y": ["X", Color(0.30, 0.32, 0.40)]},
	"gamecube": {"a": ["A", Color(0.05, 0.60, 0.50)], "b": ["X", Color(0.55, 0.57, 0.64)], "x": ["B", Color(0.83, 0.16, 0.20)], "y": ["Y", Color(0.55, 0.57, 0.64)]},
}
const SHAPES := {"a": Color(0.52, 0.70, 1.0), "b": Color(1.0, 0.42, 0.42), "x": Color(1.0, 0.60, 0.85), "y": Color(0.35, 0.88, 0.68)}
const WORDS := {
	"xbox": {"lb": "LB", "rb": "RB", "lt": "LT", "rt": "RT", "l3": "LS", "r3": "RS"},
	"playstation": {"lb": "L1", "rb": "R1", "lt": "L2", "rt": "R2", "l3": "L3", "r3": "R3"},
	"nintendo": {"lb": "L", "rb": "R", "lt": "ZL", "rt": "ZR", "l3": "LS", "r3": "RS"},
	"gamecube": {"lb": "LB", "rb": "Z", "lt": "L", "rt": "R", "l3": "LS", "r3": "RS"},
}
## Keys whose own name is too long, or that carry a sign.
const KEY_WORDS := {"Space": "SPACE", "Escape": "ESC", "Backspace": "BKSP", "Kp Enter": "NUM ENTER", "CapsLock": "CAPS", "PageUp": "PG UP",
	"PageDown": "PG DN", "Delete": "DEL", "Insert": "INS", "Kp Add": "NUM +", "Kp Subtract": "NUM -", "Kp Multiply": "NUM *", "Kp Divide": "NUM /", "Kp Period": "NUM ."}
const ARROWS := {"Left": Vector2.LEFT, "Right": Vector2.RIGHT, "Up": Vector2.UP, "Down": Vector2.DOWN}

static var _box: StyleBoxFlat
static var _printed := {}


## What stands on this key, on the keyboard that is really there: the key right of Tab is A on a French one.
static func key_text(name: String) -> String:
	if not _printed.has(name):
		var text: String = KEY_WORDS.get(name, name.to_upper().replace("KP ", "NUM "))
		var code := OS.find_keycode_from_string(name)
		if code > 32 and code < 0x400000:
			var label := DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name() != "headless" else code
			text = String.chr(label if label > 32 and label < 0x400000 else code).to_upper()
		_printed[name] = text
	return _printed[name]


## How much room it takes at this height.
static func wide(name: String, size: float, style: String) -> float:
	if name == "":
		return size
	if style == "keys":
		if ARROWS.has(name):
			return size
		var text := key_text(name)
		return maxf(size, Style.width(text, _letters(text, size), Style.bold()) + size * 0.56)
	if name in ["lb", "rb", "lt", "rt"]:
		return size * 1.18
	if style == "gamecube" and name == "start" or name in ["p1", "p2", "p3", "p4"]:
		return size * 1.5
	return size


static func _letters(text: String, size: float) -> int:
	return int(size * (0.56 if text.length() == 1 else 0.45))


## at is the middle of its left edge.
static func put(on: CanvasItem, at: Vector2, name: String, size: float, style: String, alpha := 1.0, lit := false) -> void:
	var w := wide(name, size, style)
	var mid := at + Vector2(w * 0.5, 0.0)
	if name == "":
		_nothing(on, mid, size, alpha)
	elif style == "keys":
		_key(on, mid, w, name, size, alpha, lit)
	elif name.begins_with("ls") or name.begins_with("rs"):
		_stick(on, mid, name, size, style, alpha, lit)
	elif name in ["a", "b", "x", "y"]:
		_face(on, mid, name, size, style, alpha, lit)
	elif name in ["up", "down", "left", "right"]:
		_cross(on, mid, name, size, alpha, lit)
	elif name in ["lb", "rb", "lt", "rt"]:
		_shoulder(on, mid, w, name, size, style, alpha, lit)
	elif name in ["l3", "r3"]:
		_click(on, mid, name, size, style, alpha, lit)
	elif name in ["start", "back"]:
		_middle(on, mid, w, name, size, style, alpha, lit)
	else:
		_plate(on, Rect2(mid - Vector2(w * 0.5, size * 0.32), Vector2(w, size * 0.64)), size * 0.3, alpha, lit)
		_print(on, mid, name.to_upper(), size * 0.40, Color(INK if lit else PAPER, alpha))


# --- Parts ---

static func _round(on: CanvasItem, r: Rect2, corners: Array, col: Color, edge := Color.TRANSPARENT, thick := 0.0) -> void:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.anti_aliasing_size = 0.7
	_box.bg_color = col
	_box.corner_radius_top_left = int(corners[0])
	_box.corner_radius_top_right = int(corners[1])
	_box.corner_radius_bottom_right = int(corners[2])
	_box.corner_radius_bottom_left = int(corners[3])
	_box.border_color = edge
	_box.set_border_width_all(int(thick))
	on.draw_style_box(_box, r)


static func _plate(on: CanvasItem, r: Rect2, corner: float, alpha: float, lit: bool) -> void:
	_round(on, r, [corner, corner, corner, corner], Color(LIT if lit else PLATE, alpha), Color(LIT if lit else RIM, alpha), maxf(1.0, r.size.y * 0.06))


## Letters around this spot. Capitals sit a little high on their line.
static func _print(on: CanvasItem, mid: Vector2, text: String, size: float, col: Color) -> void:
	var font := Style.bold()
	var letters := int(size)
	on.draw_string(font, mid + Vector2(-Style.width(text, letters, font) * 0.5, letters * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, col)


static func _arrow(on: CanvasItem, tip: Vector2, way: Vector2, size: float, col: Color) -> void:
	var side := way.orthogonal() * size * 0.62
	var points := PackedVector2Array([tip, tip - way * size + side, tip - way * size - side])
	on.draw_colored_polygon(points, col)
	points.append(tip)
	on.draw_polyline(points, col, 1.0, true)


static func _disc(on: CanvasItem, mid: Vector2, r: float, col: Color, rim: Color, thick: float) -> void:
	on.draw_circle(mid, r, col, true, -1.0, true)
	on.draw_circle(mid, r - thick * 0.5, rim, false, thick, true)


# --- Keyboard ---

## A cap with its front edge showing. Pressed, it sinks and lights up.
static func _key(on: CanvasItem, mid: Vector2, w: float, name: String, size: float, alpha: float, lit: bool) -> void:
	var r := Rect2(mid - Vector2(w, size) * 0.5, Vector2(w, size)).grow(-size * 0.02)
	var corner := size * 0.20
	_round(on, r, [corner, corner, corner, corner], Color(LIT.darkened(0.45) if lit else PAPER_EDGE, alpha))
	var sunk := size * (0.05 if lit else 0.0)
	var top := Rect2(r.position + Vector2(size * 0.06, size * 0.03 + sunk), r.size - Vector2(size * 0.12, size * 0.19))
	_round(on, top, [corner * 0.8, corner * 0.8, corner * 0.8, corner * 0.8], Color(LIT if lit else PAPER, alpha))
	var ink := Color(INK, alpha)
	if ARROWS.has(name):
		_arrow(on, top.get_center() + ARROWS[name] * size * 0.17, ARROWS[name], size * 0.32, ink)
		return
	var text := key_text(name)
	_print(on, top.get_center(), text, _letters(text, size), ink)


## An empty slot.
static func _nothing(on: CanvasItem, mid: Vector2, size: float, alpha: float) -> void:
	on.draw_line(mid - Vector2(size * 0.16, 0), mid + Vector2(size * 0.16, 0), Color(RIM, 0.55 * alpha), maxf(1.0, size * 0.08), true)


# --- Controllers ---

static func _face(on: CanvasItem, mid: Vector2, name: String, size: float, style: String, alpha: float, lit: bool) -> void:
	var r := size * 0.47
	if style == "playstation":
		_disc(on, mid, r, Color(LIT if lit else PLATE, alpha), Color(LIT if lit else RIM, alpha), maxf(1.0, size * 0.06))
		var col := Color(INK if lit else SHAPES[name], alpha)
		var thick := maxf(1.5, size * 0.09)
		var s := size * 0.19
		match name:
			"a":
				on.draw_line(mid + Vector2(-s, -s), mid + Vector2(s, s), col, thick, true)
				on.draw_line(mid + Vector2(-s, s), mid + Vector2(s, -s), col, thick, true)
			"b":
				on.draw_circle(mid, s * 1.18, col, false, thick, true)
			"x":
				on.draw_polyline(PackedVector2Array([mid + Vector2(0, -s), mid + Vector2(s, -s), mid + Vector2(s, s), mid + Vector2(-s, s), mid + Vector2(-s, -s), mid + Vector2(0, -s)]), col, thick, true)
			"y":
				var low := s * 0.85
				on.draw_polyline(PackedVector2Array([mid + Vector2(0, low), mid + Vector2(s * 1.2, low), mid + Vector2(0, -s * 1.2), mid + Vector2(-s * 1.2, low), mid + Vector2(0, low)]), col, thick, true)
		return
	var face: Array = FACES[style][name]
	# Pressed it keeps its colour, as that is its name, and gets a ring.
	var body: Color = face[1].lightened(0.18) if lit else face[1]
	if lit:
		on.draw_circle(mid, r + size * 0.07, Color(1, 1, 1, alpha), true, -1.0, true)
	_disc(on, mid, r, Color(body.darkened(0.42), alpha), Color(body.darkened(0.42), alpha), 1.0)
	on.draw_circle(mid - Vector2(0, size * 0.025), r * 0.88, Color(body, alpha), true, -1.0, true)
	on.draw_arc(mid - Vector2(0, size * 0.025), r * 0.74, PI * 1.18, PI * 1.82, 14, Color(1, 1, 1, 0.28 * alpha), maxf(1.0, size * 0.05), true)
	_print(on, mid - Vector2(0, size * 0.02), face[0], size * 0.58, Color(1, 1, 1, alpha))


## Bumpers are flat, triggers are tall. The outer corner is the round one.
static func _shoulder(on: CanvasItem, mid: Vector2, w: float, name: String, size: float, style: String, alpha: float, lit: bool) -> void:
	var tall := name.ends_with("t")
	var high := size * (0.90 if tall else 0.62)
	var r := Rect2(mid - Vector2(w, high) * 0.5, Vector2(w, high)).grow_individual(-size * 0.04, 0, -size * 0.04, 0)
	var big := size * (0.46 if tall else 0.34)
	var small := size * (0.24 if tall else 0.12)
	var low := size * (0.10 if tall else 0.16)
	var body := Color(LIT if lit else Color(0.36, 0.24, 0.62) if style == "gamecube" and name == "rb" else PLATE, alpha)
	_round(on, r, [big, small, low, low] if name.begins_with("l") else [small, big, low, low], body, Color(LIT if lit else RIM, alpha), maxf(1.0, size * 0.05))
	_print(on, mid + Vector2(0, size * (0.06 if tall else 0.0)), WORDS[style][name], size * 0.44, Color(INK if lit else PAPER, alpha))


## The cap leans the way to push it, and arrows say so too.
static func _stick(on: CanvasItem, mid: Vector2, name: String, size: float, style: String, alpha: float, lit: bool) -> void:
	var ways: Array = {"up": [Vector2.UP], "down": [Vector2.DOWN], "left": [Vector2.LEFT], "right": [Vector2.RIGHT], "side": [Vector2.LEFT, Vector2.RIGHT], "tall": [Vector2.UP, Vector2.DOWN],
		"any": [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]}.get(name.get_slice("_", 1) if "_" in name else "", [])
	var yellow := style == "gamecube" and name.begins_with("rs")
	var r := size * (0.44 if ways.is_empty() else 0.34)
	_disc(on, mid, r, Color(PLATE.darkened(0.35), alpha), Color(LIT if lit else RIM, alpha), maxf(1.0, size * 0.06))
	var cap: Vector2 = mid + (ways[0] * size * 0.09 if ways.size() == 1 else Vector2.ZERO)
	on.draw_circle(cap, r * 0.70, Color(LIT if lit or yellow else RIM.darkened(0.25), alpha), true, -1.0, true)
	_print(on, cap, "C" if yellow else name.left(1).to_upper(), size * (0.42 if ways.is_empty() else 0.32), Color(INK if lit or yellow else Color.WHITE, alpha))
	for way in ways:
		_arrow(on, mid + way * size * 0.50, way, size * 0.13, Color(LIT, alpha))


## Pressing the stick in: the stick from above, and a mark that pushes down on it.
static func _click(on: CanvasItem, mid: Vector2, name: String, size: float, style: String, alpha: float, lit: bool) -> void:
	_disc(on, mid, size * 0.46, Color(LIT if lit else PLATE, alpha), Color(LIT if lit else RIM, alpha), maxf(1.0, size * 0.06))
	_print(on, mid + Vector2(0, size * 0.10), WORDS[style][name], size * 0.36, Color(INK if lit else PAPER, alpha))
	_arrow(on, mid + Vector2(0, -size * 0.12), Vector2.DOWN, size * 0.16, Color(INK if lit else LIT, alpha))


static func _cross(on: CanvasItem, mid: Vector2, name: String, size: float, alpha: float, lit: bool) -> void:
	var arm := size * 0.31
	var long := size * 0.92
	var c := size * 0.07
	for s in [Vector2(arm, long), Vector2(long, arm)]:
		_round(on, Rect2(mid - s * 0.5, s).grow(1.0), [c, c, c, c], Color(RIM, alpha))
	for s in [Vector2(arm, long), Vector2(long, arm)]:
		_round(on, Rect2(mid - s * 0.5, s), [c, c, c, c], Color(PLATE, alpha))
	var way: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[name]
	var reach := (long - arm) * 0.5
	var at := mid + way * (arm + reach) * 0.5
	var part := Vector2(arm, reach) if way.x == 0.0 else Vector2(reach, arm)
	_round(on, Rect2(at - part * 0.5, part), [c, c, c, c], Color(LIT if not lit else Color.WHITE, alpha))


## The small ones in the middle of the controller.
static func _middle(on: CanvasItem, mid: Vector2, w: float, name: String, size: float, style: String, alpha: float, lit: bool) -> void:
	var ink := Color(INK if lit else PAPER, alpha)
	var line := maxf(1.2, size * 0.07)
	if style == "gamecube" and name == "start":
		_plate(on, Rect2(mid - Vector2(w * 0.5, size * 0.27), Vector2(w, size * 0.54)), size * 0.27, alpha, lit)
		_print(on, mid, "START", size * 0.32, ink)
		return
	if style == "playstation":
		# A narrow upright pill: three lines for Options, rays for Create.
		_plate(on, Rect2(mid + Vector2(-size * 0.17, -size * 0.20), Vector2(size * 0.34, size * 0.62)), size * 0.17, alpha, lit)
		for i in 3:
			var x := (i - 1) * size * 0.16
			if name == "start":
				var y := -size * 0.46 + i * size * 0.09
				on.draw_line(mid + Vector2(-size * 0.15, y), mid + Vector2(size * 0.15, y), Color(PAPER, alpha), line * 0.7, true)
			else:
				on.draw_line(mid + Vector2(x * 0.8, -size * 0.28), mid + Vector2(x * 1.5, -size * 0.46), Color(PAPER, alpha), line * 0.8, true)
		return
	_disc(on, mid, size * 0.42, Color(LIT if lit else PLATE, alpha), Color(LIT if lit else RIM, alpha), maxf(1.0, size * 0.06))
	var s := size * 0.18
	if style == "nintendo":
		on.draw_line(mid + Vector2(-s, 0), mid + Vector2(s, 0), ink, line * 1.4, true)
		if name == "start":
			on.draw_line(mid + Vector2(0, -s), mid + Vector2(0, s), ink, line * 1.4, true)
	elif name == "start":
		for i in 3:
			on.draw_line(mid + Vector2(-s, (i - 1) * s * 0.72), mid + Vector2(s, (i - 1) * s * 0.72), ink, line, true)
	else:
		# Two windows, one over the other.
		on.draw_rect(Rect2(mid + Vector2(-s, -s * 0.8), Vector2(s * 1.3, s)), ink, false, line)
		_round(on, Rect2(mid + Vector2(-s * 0.35, -s * 0.2), Vector2(s * 1.4, s * 1.1)), [0, 0, 0, 0], ink)


static func forget() -> void:
	_box = null
	_printed.clear()
