extends Node2D
## Collision and hurtbox overlay, drawn from the exact numbers the simulation uses.

const HURT := Color(1.0, 0.95, 0.25, 0.42)
const HURT_SAFE := Color(0.35, 0.75, 1.0, 0.42)
const HURT_HARD := Color(0.35, 1.0, 0.45, 0.42)
const HIT := Color(1.0, 0.2, 0.2, 0.5)
const GRAB := Color(0.75, 0.35, 1.0, 0.45)
const SHIELD := Color(0.4, 0.75, 1.0, 0.25)

var main
## Not in matches.
var allowed := true


func _process(_delta: float) -> void:
	visible = main.show_boxes and allowed
	queue_redraw()


func _draw() -> void:
	for s in main.world.solids:
		_outline(s.left, s.right, s.bottom, s.top, Color(0.4, 1, 0.5, 0.9))
	for s in main.world.surfaces:
		if s.platform:
			draw_line(main.to_screen(s.left, s.y), main.to_screen(s.right, s.y), Color(0.4, 1, 0.5), 2.0)
	for l in main.world.ledges:
		var col := Color(1, 0.35, 0.3) if l.occupant >= 0 else Color(0.4, 1, 0.5)
		draw_circle(main.to_screen(l.x, l.y), 5.0, col)
	for f in main.world.fighters:
		_draw_fighter(f)
	for p in main.world.projectiles.list:
		_capsule(Vector2(p.px, p.py), Vector2(p.x, p.y), p.box.radius, HIT)


func _draw_fighter(f) -> void:
	var o: Vector2 = main.draw_position(f)
	# The shapes were placed for the simulated position. Shift them with smooth drawing.
	var shift := o - Vector2(f.x, f.y)
	for h in f.hurtboxes:
		var col: Color = {"normal": HURT, "intangible": HURT_SAFE, "invincible": HURT_HARD}[h.state]
		_capsule(h.from + shift, h.to + shift, h.radius, col)
	if f.info().get("shield", false):
		_capsule(f.shield_at() + shift, f.shield_at() + shift, f.shield_radius(), SHIELD)
	var r: Dictionary = f.move.get("reflect", {})
	if not r.is_empty() and f.state_frame >= r.from_frame and f.state_frame <= r.until_frame:
		_capsule(o + Vector2(0, r.height), o + Vector2(0, r.height), r.radius, SHIELD)
	for h in f.hitboxes:
		_capsule(h.from + shift, h.to + shift, h.box.radius, GRAB if main.world.is_harmless(h.box) else HIT)
		_label(h.to + shift, str(h.box.id))

	var h: float = f.a.ecb_height
	var w: float = f.a.ecb_half_width
	var ecb := PackedVector2Array()
	for p in [Vector2(0, 0), Vector2(w, h / 2), Vector2(0, h), Vector2(-w, h / 2), Vector2(0, 0)]:
		ecb.append(main.to_screen(o.x + p.x, o.y + p.y))
	draw_polyline(ecb, Color(1, 0.6, 0.15), 1.5)
	if (f.info().get("ledge_grab", false) or f.special.ledge_reach() != "") and f.ledge_cooldown == 0:
		var reach: float = f.a.ledge_grab_reach
		_outline(o.x - reach, o.x + reach, o.y + f.a.ledge_grab_low, o.y + f.a.ledge_grab_high, Color(0.9, 0.5, 1.0, 0.8))
	var feet: Vector2 = main.to_screen(o.x, o.y)
	draw_line(feet, main.to_screen(o.x + (f.vx + f.kx) * 5.0, o.y + (f.vy + f.ky) * 5.0), Color(1, 1, 1, 0.9), 2.0)
	draw_circle(feet, 3.0, Color.WHITE)


## A box in game units. Drawn point by point, because the camera has perspective.
func _outline(x0: float, x1: float, y0: float, y1: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([main.to_screen(x0, y0), main.to_screen(x1, y0), main.to_screen(x1, y1),
		main.to_screen(x0, y1), main.to_screen(x0, y0)]), col, 1.5)


func _label(at: Vector2, text: String) -> void:
	draw_string(ThemeDB.fallback_font, main.to_screen(at.x, at.y) + Vector2(-4, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


func _capsule(p: Vector2, q: Vector2, r: float, col: Color) -> void:
	# One closed outline, so overlapping ends do not show darker.
	var ang := (q - p).angle() if p.distance_to(q) > 0.01 else 0.0
	var pts := PackedVector2Array()
	for end in [[q, ang - PI / 2], [p, ang + PI / 2]]:
		for i in 13:
			var at: Vector2 = end[0] + Vector2.from_angle(end[1] + PI * i / 12.0) * r
			pts.append(main.to_screen(at.x, at.y))
	# A fan of triangles, since the shape never bulges inward.
	var fan := PackedInt32Array()
	for i in range(1, pts.size() - 1):
		fan.append_array([0, i, i + 1])
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(col)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), fan, pts, cols)
	pts.append(pts[0])
	draw_polyline(pts, Color(col, 0.95), 1.2)
