extends RefCounted
## Fonts, colours and shapes shared by the menus and the match display.

const GOLD := Color(1.0, 0.82, 0.35)
const DIM := Color(0.72, 0.76, 0.84)
const DARK := Color(0.04, 0.05, 0.09)
const HOT := Color(1.0, 0.36, 0.26)
const GOOD := Color(0.45, 1.0, 0.55)
## Player one to player four.
const PLAYER := [Color(1.0, 0.40, 0.28), Color(0.32, 0.64, 1.0), Color(1.0, 0.84, 0.18), Color(0.36, 0.84, 0.42)]
## In a team battle everybody has the colour of his team.
const TEAM := [Color(1.0, 0.33, 0.24), Color(0.28, 0.60, 1.0)]
const TEAM_NAMES := ["Red team", "Blue team"]

static var _heavy: Font
static var _plain: Font
static var _bold: Font


## Tall leaning letters for titles, names and numbers.
static func heavy() -> Font:
	if _heavy == null:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Arial Black"])
		var lean := FontVariation.new()
		lean.base_font = base
		lean.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.17, 1.0), Vector2.ZERO)
		lean.spacing_glyph = 1
		_heavy = lean
	return _heavy


static func plain() -> Font:
	if _plain == null:
		_plain = ThemeDB.fallback_font
	return _plain


## Letters printed on keys and buttons.
static func bold() -> Font:
	if _bold == null:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Segoe UI", "Arial", "Helvetica Neue", "Noto Sans"])
		base.font_weight = 700
		_bold = base
	return _bold


static func width(s: String, size: int, font := heavy()) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## align is 0 for left, 0.5 for centered on the spot, and 1 for ending there. at is on the baseline.
static func write(on: CanvasItem, at: Vector2, s: String, size: int, col := Color.WHITE, align := 0.0, outline := 0, font := heavy()) -> void:
	at.x -= width(s, size, font) * align
	if outline > 0:
		on.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.02, 0.02, 0.05, col.a))
	on.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## "12,300"
static func thousands(n: int) -> String:
	var out := str(absi(n))
	for i in range(out.length() - 3, 0, -3):
		out = out.insert(i, ",")
	return ("-" if n < 0 else "") + out


## "1st"
static func place(n: int) -> String:
	return ["1st", "2nd", "3rd", "4th"][clampi(n, 1, 4) - 1]


## A bar with leaning ends.
static func bar(on: CanvasItem, r: Rect2, col: Color, lean := 14.0) -> void:
	on.draw_colored_polygon(PackedVector2Array([r.position + Vector2(lean, 0), Vector2(r.end.x + lean, r.position.y), r.end - Vector2(lean, 0) + Vector2(lean, 0), Vector2(r.position.x, r.end.y)]), col)


## The outline of such a bar.
static func frame(on: CanvasItem, r: Rect2, col: Color, thick := 2.0, lean := 14.0) -> void:
	on.draw_polyline(PackedVector2Array([r.position + Vector2(lean, 0), Vector2(r.end.x + lean, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position + Vector2(lean, 0)]), col, thick, true)


## Lets go of the fonts when the game closes.
static func forget() -> void:
	_heavy = null
	_plain = null
	_bold = null


## A pressure gauge for a punch that is wound up or put away. Full, it glows. Nothing to see while it is empty.
static func gauge(on: CanvasItem, at: Vector2, share: float, frame: int) -> void:
	if share <= 0.0:
		return
	var full := share >= 1.0
	var beat := 0.5 + 0.5 * sin(frame * 0.16)
	if full:
		on.draw_circle(at, 11.0 + 2.0 * beat, Color(1.0, 0.42, 0.08, 0.35))
	on.draw_circle(at, 8.5, Color(0.10, 0.10, 0.14))
	on.draw_arc(at, 6.2, PI * 0.75, PI * 0.75 + PI * 1.5 * share, 20, Color(1.0, 0.55, 0.14).lerp(Color(1.0, 0.92, 0.62), beat if full else 0.0), 3.6, true)
	on.draw_line(at, at + Vector2.from_angle(PI * 0.75 + PI * 1.5 * share) * 5.0, Color.WHITE, 1.4, true)
