extends Control
## State readout, input display, percents and the readout of the last hit.

const Pad := preload("res://sim/pad.gd")
const SIZE := 16
const DIM := Color(0.72, 0.76, 0.84)
const GOLD := Color(1.0, 0.82, 0.35)
const GOOD := Color(0.45, 1.0, 0.55)
const HOT := Color(1.0, 0.45, 0.35)
const FighterView := preload("res://view/fighter_view.gd")
const Icons := preload("res://view/icons.gd")
const Style := preload("res://view/style.gd")
const Steam := preload("res://view/steam.gd")

var main
var show_state := true
var show_input := true
var show_report := true
var _stick_label := ""
var _label_age := 99
## Each panel is its own node, so it can fade by itself. _on is the one being drawn.
var _panels: Array = []
var _on: CanvasItem


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_add_panel(_draw_bar, func(): return true, func(): return Rect2())
	_add_panel(_draw_state, func(): return show_state, func(): return Rect2(10, 10, 236, 416))
	_add_panel(_draw_input, func(): return show_input, func(): return Rect2(10, size.y - 200, 236, 190))
	_add_panel(_draw_report, func(): return show_report, func(): return Rect2() if main.world.report.is_empty() else Rect2(256, 10, 236, 246))
	_add_panel(_draw_percents, func(): return true, func(): return Rect2(size.x * 0.5 - 160, size.y - 96, 320, 54))


func _add_panel(paint: Callable, shown: Callable, area: Callable) -> void:
	var node := Control.new()
	node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.draw.connect(func():
		_on = node
		paint.call())
	add_child(node)
	_panels.append({"node": node, "shown": shown, "area": area})


## Names the last stick movement the way the simulation judged it.
func tick() -> void:
	var f = main.world.fighters[0]
	var c: Dictionary = main.data.common
	_label_age += 1
	if f.pad.smash_x(c) or (f.state == "dash" and f.state_frame == 1):
		_stick_label = "SMASH"
		_label_age = 0
	elif f.pad.x != 0.0 and _label_age > 20:
		_stick_label = "tilt"
	elif f.pad.x == 0.0 and _label_age > 20:
		_stick_label = ""


func _process(delta: float) -> void:
	for p in _panels:
		p.node.visible = p.shown.call()
		p.node.modulate.a = main.see_through(p.node.modulate.a, p.area.call(), delta)
		p.node.queue_redraw()


func _text(at: Vector2, s: String, col := Color.WHITE, size := SIZE) -> void:
	_on.draw_string(ThemeDB.fallback_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_bar() -> void:
	var f = main.world.fighters[0]
	if main.paused:
		# Clear of the last hit panel in a small window.
		var left := maxf(size.x / 2 - 166, 502)
		_on.draw_rect(Rect2(left, 10, 336, 34), Color(0.04, 0.05, 0.09, 0.78))
		main.prompts.write(_on, Vector2(left + 16, 34), "PAUSED     {step}  Next frame", 19, GOLD)
	var s: Dictionary = main.data.settings
	_on.draw_rect(Rect2(246, size.y - 34, size.x - 246, 26), Color(0.04, 0.05, 0.09, 0.62))
	main.prompts.write(_on, Vector2(256, size.y - 16), "%s     %s  Menu     {help}  Controls     {character}  Next fighter     {dummy}  Dummy     {buffer}  Buffer %d     {tap_jump}  Tap jump %s     %d fps" % [
		f.character.name, "{=Escape}" if main.prompts.source() == main.prompts.KEYS else "{menu}", s.input_buffer_frames, "on" if s.tap_jump else "off", Engine.get_frames_per_second()], 14, DIM)


func _draw_state() -> void:
	var f = main.world.fighters[0]
	_on.draw_rect(Rect2(10, 10, 236, 416), Color(0.04, 0.05, 0.09, 0.78))
	var d: int = f.duration()
	var freeze := "   hitlag %d" % f.hitlag if f.hitlag > 0 else "   hitstun %d" % f.hitstun if f.hitstun > 0 else "   charge %d" % f.charge if f.charge > 0 else "   charge %d" % f.special.wound if f.move.has("wind") or f.move.has("wound") else ""
	_text(Vector2(22, 38), f.label(), GOLD, 22)
	_text(Vector2(22, 60), "frame %d%s%s" % [f.state_frame, " / %d" % d if d > 0 else "", freeze])
	var rows := [
		["position", "%.2f, %.2f" % [f.x, f.y]],
		["velocity", "%.3f, %.3f" % [f.vx + f.kx, f.vy + f.ky]],
		["facing", "right" if f.facing > 0 else "left"],
		["on", "ledge" if f.ledge >= 0 else "ground" if f.grounded else "air, fast fall" if f.fast_falling else "air"],
		["jumps left", str(maxi(int(f.a.max_jumps) - f.jumps_used, 0))],
		["shield", "%.0f of %.0f" % [f.shield_hp, main.data.common.shield_max]],
		["intangible", ("%d frames" % f.invincible if f.invincible > 0 else "yes") if f.is_intangible() else "no"],
		["sim frame", str(main.world.frame)],
	]
	var y := 84.0
	for r in rows:
		_text(Vector2(22, y), r[0], DIM, 14)
		_text(Vector2(112, y), r[1], Color.WHITE, 14)
		y += 19
	_text(Vector2(22, y + 10), "last states", DIM, 14)
	_text(Vector2(178, y + 10), "frames", DIM, 14)
	y += 30
	for i in mini(f.history.size(), 8):
		var h: Array = f.history[-1 - i]
		var col := Color(1, 1, 1, 1.0 - i * 0.08)
		_text(Vector2(22, y), h[0], col, 14)
		_text(Vector2(190, y), str(h[1]), col, 14)
		y += 18
	if not f.errors.is_empty():
		_text(Vector2(260, 34), f.errors[-1], Color(1, 0.4, 0.4))


func _draw_input() -> void:
	var f = main.world.fighters[0]
	var c: Dictionary = main.data.common
	var p = f.pad.raw
	var top := size.y - 200
	_on.draw_rect(Rect2(10, top, 236, 190), Color(0.04, 0.05, 0.09, 0.78))
	var mid := Vector2(64, top + 72)
	var r := 44.0
	_on.draw_circle(mid, r, Color(0.16, 0.18, 0.25))
	var dz: float = c.axis_deadzone * r
	_on.draw_rect(Rect2(mid - Vector2(dz, dz), Vector2(dz, dz) * 2), Color(0.28, 0.31, 0.40))
	for side in [-1, 1]:
		var x: float = mid.x + side * c.smash_x * r
		var hgt := r * 0.6
		_on.draw_line(Vector2(x, mid.y - hgt), Vector2(x, mid.y + hgt), Color(GOLD, 0.6), 1.0)
	_on.draw_arc(mid, r, 0, TAU, 40, DIM, 1.5)
	var dot := mid + Vector2(p.sx, -p.sy) / 80.0 * r
	_on.draw_line(mid, dot, Color(1, 1, 1, 0.5), 2.0)
	_on.draw_circle(dot, 7, GOLD if _stick_label == "SMASH" else Color.WHITE)
	_text(Vector2(22, top + 152), "%+.2f  %+.2f" % [p.sx / 80.0, p.sy / 80.0], DIM, 14)
	_text(Vector2(22, top + 174), _stick_label, GOLD if _stick_label == "SMASH" else Color.WHITE, 16)

	# The player's own buttons. They light up on the frames in which the simulation sees them.
	var from: int = main.prompts.source()
	var look: String = main.prompts.style(from)
	var actions := ["attack", "special", "jump", "shield", "grab"]
	for i in actions.size():
		var y := top + 28 + i * 33
		var bits: Array = main.devices.BITS[actions[i]]
		var row: Array = main.controls.sets[main.devices.set_of(from)][actions[i]]
		_text(Vector2(120, y + 4), actions[i], DIM, 11)
		var x := 160.0
		for slot in row.size():
			if row[slot] != "" and x < 236.0:
				var down: bool = p.buttons & bits[slot] != 0
				Icons.put(_on, Vector2(x, y), row[slot], 21, look, 1.0 if down else 0.6, down)
				x += Icons.wide(row[slot], 21, look) + 3.0


## What the last hit, block or grab did. Advantage fills in once both sides can act.
func _draw_report() -> void:
	var r: Dictionary = main.world.report
	if r.is_empty():
		return
	var lines: Array = {"hit": _hit_lines, "shield": _shield_lines, "grab": _grab_lines}[r.kind].call(r)
	_on.draw_rect(Rect2(256, 10, 236, 246), Color(0.04, 0.05, 0.09, 0.78))
	_text(Vector2(268, 34), "%s  %s" % [r.move, ("TIP" if r.at == "tip" else "SWEETSPOT") if r.get("sweet", false) else "" if r.box == 0 else "(box %d)" % r.box], GOLD, 18)
	var y := 58.0
	for row in lines[0]:
		_text(Vector2(268, y), row[0], DIM, 14)
		_text(Vector2(368, y), row[1], Color.WHITE, 14)
		y += 19
	y = maxf(y, 229.0)
	_text(Vector2(268, y + 6), lines[1], lines[2], 14)


func _advantage() -> String:
	var edge: Variant = main.world.advantage()
	return "..." if edge == null else "%+d frames" % edge


## Each of these gives [rows, the line below them, its colour].
func _hit_lines(r: Dictionary) -> Array:
	var rows := [
		["damage", "%.1f, now %.1f%%" % [r.damage, r.percent]],
		["crouched KB" if r.crouched else "knockback", "%.1f%s" % [r.knockback, "  KO" if r.doomed else "  KO if no DI" if r.lethal else "  tumble" if r.tumble else ""]],
		["hitstun", "%d frames" % r.hitstun],
		["hitlag", "%d frames" % r.hitlag],
		["launch angle", "%.0f%s" % [r.angle, "" if absf(r.turn) < 0.05 else ", turned %.0f" % absf(r.turn)]],
		["SDI", "none" if r.sdi == 0 else "%d input%s, %.1f units" % [r.sdi, "" if r.sdi == 1 else "s", r.sdi_moved]],
		["launch speed", "%.2f" % r.speed],
		["tech", _tech_words(r)],
		["advantage", _advantage()],
	]
	if r.has("armor"):
		rows[1] = ["knockback", "%.1f, shrugged off" % r.armor]
		return [rows, "ARMOR", HOT]
	if r.combo:
		return [rows, "TRUE COMBO  %d hits, %.1f%%" % [r.hits, r.total], GOOD]
	if r.chased:
		return [rows, "tech chase: %d frames later" % r.late, GOLD]
	return [rows, "not a combo: free for %d frames" % r.late if r.late < 120 else "first hit", DIM]


## How the victim met the floor or a wall, and when they pressed shield for it.
func _tech_words(r: Dictionary) -> String:
	if not r.tumble:
		return "no tumble"
	var t: Dictionary = r.tech
	if t.is_empty():
		return "..."
	if t.ok:
		return t.where if t.before < 0 else "%s, %d before" % [t.where, t.before]
	if t.late >= 0:
		return "missed, %d late" % t.late
	if t.locked:
		return "missed, locked"
	return "missed, no press" if t.before < 0 else "missed, %d early" % t.before


func _shield_lines(r: Dictionary) -> Array:
	var rows := [
		["damage", "%.1f, blocked" % r.damage],
		["shield lost", "%.1f, now %.0f" % [r.loss, r.left]],
		["shieldstun", "%d frames" % r.stun],
		["hitlag", "%d frames" % r.hitlag],
		["advantage", _advantage()],
	]
	return [rows, "SHIELD BROKEN" if r.broke else "on shield", HOT if r.broke else DIM]


func _grab_lines(r: Dictionary) -> Array:
	var rows := [
		["percent", "%.1f%%" % r.percent],
		["hold left", "%d of %d frames" % [r.left, r.hold]],
		["mash inputs", str(r.mashes)],
		["pummels", str(r.pummels)],
	]
	if r.escaped:
		return [rows, "escaped", HOT]
	if r.combo:
		return [rows, "TRUE COMBO into the grab", GOOD]
	if r.chased:
		return [rows, "tech chase: %d frames later" % r.late, GOLD]
	return [rows, "not a combo: free for %d frames" % r.late if r.late < 120 else "held", DIM]


func _draw_percents() -> void:
	var all: Array = main.world.fighters
	for i in all.size():
		var x := size.x * 0.5 + (i - (all.size() - 1) * 0.5) * 170.0
		var p: float = all[i].percent
		var hot := clampf(p / 150.0, 0.0, 1.0)
		_on.draw_rect(Rect2(x - 75, size.y - 96, 150, 54), Color(0.04, 0.05, 0.09, 0.78))
		_text(Vector2(x - 64, size.y - 78), all[i].character.name, DIM, 13)
		_draw_needles(Vector2(x + 58, size.y - 61), all[i].special.needles)
		Style.gauge(_on, Vector2(x + 60, size.y - 66), Steam.share_wound(all[i]), main.world.frame)
		_text(Vector2(x - 64, size.y - 50), "%.1f%%" % p, Color(1.0, 1.0 - hot * 0.75, 1.0 - hot * 0.85), 26)
		# The shield, as a bar that runs down.
		var left: float = clampf(all[i].shield_hp / main.data.common.shield_max, 0.0, 1.0)
		var bar := Rect2(x - 64, size.y - 47, 128, 4)
		_on.draw_rect(bar, Color(0.16, 0.18, 0.25))
		_on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, bar.size.y)), FighterView.SHIELD_WORN.lerp(FighterView.SHIELD_FULL, left))


## Needles in hand or put away, a small spike for each.
func _draw_needles(right: Vector2, count: int) -> void:
	for i in count:
		var at := right - Vector2(i * 8.0, 0.0)
		_on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -10), at + Vector2(2.6, 3), at + Vector2(0, 7), at + Vector2(-2.6, 3)]), Color(0.86, 0.72, 1.0))
