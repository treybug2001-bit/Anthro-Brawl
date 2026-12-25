extends Control
## What a lesson puts on top of the picture: what to do, how far you are, how it went, the light to go to, and,
## while a step is shown, what is being pressed.

const Style := preload("res://view/style.gd")
const Icons := preload("res://view/icons.gd")
const LIGHT := Color(0.45, 1.0, 0.85)
## So many presses stay in the picture while a step is shown, each for so many frames.
const MOST_PRESSES := 5
const PRESS_STAYS := 75
const NOTE_STAYS := 170

var main
var _age := 0.0
## {words, age}, oldest first.
var _presses: Array = []
var _was_held: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func clear() -> void:
	_presses.clear()
	_was_held.clear()


## One simulation frame has passed.
func tick() -> void:
	if main.lesson == null:
		return
	for p in _presses:
		p.age += 1
	_presses = _presses.filter(func(p): return p.age < PRESS_STAYS)
	var held: Array = main.lesson.held()
	if main.lesson.phase != "show":
		clear()
	elif held != _was_held:
		_was_held = held
		if not held.is_empty():
			_presses.append({"words": held, "age": 0})
			if _presses.size() > MOST_PRESSES:
				_presses.pop_front()


func _process(delta: float) -> void:
	_age += delta
	visible = main.lesson != null and main.mode == "lesson" and not main.menus.is_open()
	if visible:
		queue_redraw()


func _draw() -> void:
	var l = main.lesson
	if l == null:
		return
	if l.step().goal.has("spots") and l.count < l.times():
		_draw_light(l.step().goal.spots[l.count])
	if main.world.versus == null:
		_draw_tags()
	_draw_task(l)
	_draw_note(l)
	if l.phase == "show":
		_draw_presses()
	elif l.phase == "ready":
		Style.write(self, Vector2(size.x * 0.5, 246), "READY?", 84, Style.GOLD, 0.5, 14)
		Style.write(self, Vector2(size.x * 0.5, 280), "Time stands still until you move", 20, Color.WHITE, 0.5, 5, Style.plain())
	if main.world.versus == null:
		# In a real match the cards of the two are there.
		_draw_foot(l)


## The words for the keyboard, if they are not the same.
func words(l, key: String) -> String:
	var s: Dictionary = l.step()
	return s.get(key + "_keys", s.get(key, "")) if main.prompts.source() == main.prompts.KEYS else s.get(key, "")


func _draw_task(l) -> void:
	var middle := size.x * 0.5
	var say := words(l, "say")
	var why := words(l, "why")
	var letters := 25
	while letters > 17 and main.prompts.width(say, letters) > size.x - 140.0:
		letters -= 1
	var wide := maxf(maxf(main.prompts.width(say, letters), main.prompts.width(why, 17)) + 84.0, 520.0)
	var r := Rect2(middle - wide * 0.5, 12, wide, 112)
	Style.bar(self, r, Color(Style.DARK, 0.86))
	Style.bar(self, Rect2(r.position.x - 4, r.position.y, 7, r.size.y), Style.GOLD)
	Style.write(self, Vector2(r.position.x + 36, 38), main.menus.lesson_name(l.id).to_upper(), 18, Style.GOLD)
	Style.write(self, Vector2(r.end.x - 26, 38), "WATCH" if l.phase == "show" else "Step %d of %d" % [l.at + 1, l.steps().size()], 18, Style.GOLD if l.phase == "show" else Style.DIM, 1.0)
	main.prompts.write(self, Vector2(middle, 74), say, letters, Color.WHITE, 0.5)
	main.prompts.write(self, Vector2(middle, 107), why, 17, Style.DIM, 0.5)
	if l.times() > 1 and l.phase != "show":
		# One lamp for each time it has to be done.
		for i in l.times():
			var at := Vector2(middle + (i - (l.times() - 1) * 0.5) * 24.0, r.end.y + 2.0)
			draw_circle(at, 9.0, Style.DARK)
			draw_circle(at, 6.5, Style.GOOD if i < l.count else Color(0.28, 0.31, 0.42))


## How it went, below the task.
func _draw_note(l) -> void:
	var done: bool = l.phase == "well"
	if l.note_age >= NOTE_STAYS and not done:
		return
	var fade := clampf((NOTE_STAYS - l.note_age) / 20.0, 0.0, 1.0) if not done else 1.0
	var pop := 1.0 + 0.5 * maxf(1.0 - l.note_age / 8.0, 0.0)
	var col := Style.GOOD if l.note_is_good else Style.HOT.lightened(0.3)
	if l.note_is_good:
		Style.write(self, Vector2(size.x * 0.5, 188), l.note.to_upper() + ("!" if done else ""), int((46 if done else 32) * pop), Color(col, fade), 0.5, 8)
		return
	var wide: float = main.prompts.width(l.note, 21) + 56.0
	Style.bar(self, Rect2(size.x * 0.5 - wide * 0.5, 148, wide, 42), Color(Style.DARK, 0.86 * fade), 10.0)
	main.prompts.write(self, Vector2(size.x * 0.5, 176), l.note, 21, Color(col, fade), 0.5)


## Where to go: a ring on the floor with light rising out of it, and an arrow above.
func _draw_light(spot: Array) -> void:
	var at: Vector2 = main.to_screen(spot[0], spot[1])
	var unit: float = main.to_screen(spot[0] + 1.0, spot[1]).x - at.x
	var wide := 8.0 * unit
	var beat := 0.5 + 0.5 * sin(_age * 5.0)
	var high := 24.0 * unit
	var low := Color(LIGHT, 0.42 + 0.16 * beat)
	var none := Color(LIGHT, 0.0)
	draw_polygon(PackedVector2Array([at + Vector2(-wide, 0), at + Vector2(wide, 0), at + Vector2(wide, -high), at + Vector2(-wide, -high)]), PackedColorArray([low, low, none, none]))
	var ring := PackedVector2Array()
	for i in 33:
		ring.append(at + Vector2(cos(TAU * i / 32.0) * wide * (1.0 + 0.08 * beat), sin(TAU * i / 32.0) * wide * 0.24))
	draw_polyline(ring, LIGHT, 3.0, true)
	var tip := at + Vector2(0, -high - 6.0 + 7.0 * beat)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-15, -22), tip + Vector2(15, -22)]), LIGHT)


## Who is who, with the damage, as that is what most of this is about.
func _draw_tags() -> void:
	var spots: Array = main.world.fighters.map(func(f):
		var p: Vector2 = main.draw_position(f)
		return main.to_screen(p.x, p.y + f.a.ecb_height + 6.5))
	for i in spots.size():
		var f = main.world.fighters[i]
		var at: Vector2 = spots[i]
		# Under the task it could not be read.
		if not main.fighter_views[i].is_shown() or at.y < 140.0:
			continue
		var col: Color = Style.PLAYER[i]
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -9), at + Vector2(7, -9), at]), col)
		var text := "YOU" if i == 0 else "DUMMY"
		if main.lesson.has_partner():
			text += "  %d%%" % int(f.percent)
		var align := 0.5
		if spots.size() > 1 and absf(spots[0].x - spots[1].x) < 130.0 and absf(spots[0].y - spots[1].y) < 26.0:
			# Side by side they lean away from each other.
			align = 0.9 if at.x < spots[1 - i].x or at.x == spots[1 - i].x and i == 0 else 0.1
		Style.write(self, at + Vector2(0, -13), text, 19, col, align, 5)


## What is pressed right now while a step is shown, and before that, from left to right.
func _draw_presses() -> void:
	var y := size.y - 96.0
	var parts := _presses.map(func(p): return _as_text(p.words))
	var letters := 30
	var gap := 44.0
	var wide := gap * maxi(parts.size() - 1, 0)
	for t in parts:
		wide += main.prompts.width(t, letters)
	Style.bar(self, Rect2(size.x * 0.5 - maxf(wide, 200.0) * 0.5 - 40, y - 44, maxf(wide, 200.0) + 80, 72), Color(Style.DARK, 0.80))
	var x := size.x * 0.5 - wide * 0.5
	for i in parts.size():
		var fresh: bool = i == parts.size() - 1 and main.lesson.held() == _presses[i].words
		var fade := 1.0 if fresh else clampf((PRESS_STAYS - _presses[i].age) / 30.0, 0.0, 0.62)
		main.prompts.write(self, Vector2(x, y + 4), parts[i], letters, Color(Style.GOLD if fresh else Color.WHITE, fade))
		x += main.prompts.width(parts[i], letters) + gap
		if i < parts.size() - 1:
			Style.write(self, Vector2(x - gap * 0.5 - 2, y + 4), "›", letters, Color(Style.DIM, 0.7), 0.5, 0, Style.plain())


func _as_text(held: Array) -> String:
	var keys: bool = main.prompts.source() == main.prompts.KEYS
	var out := []
	if "gently" in held and keys:
		out.append("{half}")
	for name in ["left", "right", "up", "down", "jump", "shield", "grab", "special", "attack"]:
		if name in held:
			out.append(("{%s}" if keys or not name in ["left", "right"] else "{=ls_%s}") % name)
	return " + ".join(out) + (" gently" if "gently" in held and not keys else "")


func _draw_foot(l) -> void:
	draw_rect(Rect2(0, size.y - 34, size.x, 34), Color(0.02, 0.02, 0.05, 0.62))
	var text := "{pause}  Menu"
	if l.phase == "show":
		text = "Any button  Try it yourself"
	elif l.can_show():
		text = "%s  Show me     " % ("{help}" if main.prompts.source() == main.prompts.KEYS else "{menu}") + text
	main.prompts.write(self, Vector2(size.x * 0.5, size.y - 11), text, 16, Color.WHITE, 0.5)
