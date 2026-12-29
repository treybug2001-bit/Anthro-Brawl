extends Control
## What a match shows on top of the picture: clock, percents, stocks, who is who, and the big words.

const Style := preload("res://view/style.gd")
const FighterView := preload("res://view/fighter_view.gd")
const Steam := preload("res://view/steam.gd")
const CARD := Vector2(262, 84)
## More stocks than this are written as a number.
const MOST_ICONS := 5

var main
## The big word in the middle: {text, age, life, color, size}
var _word := {}
## Frames since each player's percent last went up, for the shake.
var _hurt := []
var _was := []
var _cards: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in Style.PLAYER.size():
		var node := Control.new()
		node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		node.mouse_filter = MOUSE_FILTER_IGNORE
		node.draw.connect(_draw_card.bind(node, i))
		add_child(node)
		_cards.append(node)
	clear()


func clear() -> void:
	_word = {}
	_hurt = _cards.map(func(_n): return 99)
	_was = range(_cards.size()).map(func(i): return main.world.fighters[i].percent if i < main.world.fighters.size() else 0.0)


## How many cards there are to show.
func _count() -> int:
	return mini(main.world.fighters.size(), _cards.size())


## One simulation frame has passed.
func tick() -> void:
	if not _word.is_empty():
		_word.age += 1
		if _word.age > _word.life:
			_word = {}
	for i in _count():
		var p: float = main.world.fighters[i].percent
		_hurt[i] = 0 if p > _was[i] else _hurt[i] + 1
		_was[i] = p
	for e in main.world.events:
		match e.type:
			"count":
				_say(str(e.number), 40, Color.WHITE, 170)
			"go":
				_say("SUDDEN DEATH" if e.sudden else "FIGHT!", 46, Style.HOT if e.sudden else Style.GOLD, 150)
			"game":
				_say("GAME!", 999, Style.GOLD, 190)
			"sudden":
				_say("TIE", 40, Style.HOT, 150)


func _say(text: String, life: int, color: Color, letters: int) -> void:
	_word = {"text": text, "age": 0, "life": life, "color": color, "size": letters}


func _process(delta: float) -> void:
	visible = main.mode != "title" and main.world.versus != null and not main.menus.screen in ["results", "learned"]
	if not visible:
		return
	queue_redraw()
	for i in _cards.size():
		_cards[i].visible = i < _count()
		if _cards[i].visible:
			_cards[i].modulate.a = main.see_through(_cards[i].modulate.a, _card_area(i), delta)
			_cards[i].queue_redraw()


func _card_area(i: int) -> Rect2:
	# Closer together the more there are, and teammates side by side.
	var step: float = [350.0, 350.0, 350.0, 330.0, 300.0][_count()]
	var apart := 0.0
	if main.in_teams() and _count() > 2:
		step = 282.0
		apart = 27.0 * (1 if main.world.versus.team[i] > 0 else -1)
	return Rect2(Vector2(size.x * 0.5 + (main.in_order().find(i) - (_count() - 1) * 0.5) * step + apart - CARD.x * 0.5, size.y - CARD.y - 10.0), CARD)


func _draw() -> void:
	if main.world.versus == null:
		return
	_draw_clock()
	_draw_tags()
	_draw_line_state()
	if main.only_computers_left() and not main.menus.is_open():
		var text := "{pause}  Skip the rest"
		var wide: float = main.prompts.width(text, 16)
		Style.bar(self, Rect2(size.x * 0.5 - wide * 0.5 - 22, 62, wide + 30, 30), Color(Style.DARK, 0.72), 9.0)
		main.prompts.write(self, Vector2(size.x * 0.5, 83), text, 16, Color.WHITE, 0.5)
	if not _word.is_empty():
		_draw_word()


func _draw_clock() -> void:
	var v = main.world.versus
	if v.clock < 0:
		return
	var last: bool = v.clock <= 10 * 60 and v.phase == "play"
	var beat: float = 1.0 - fmod(v.clock / 60.0, 1.0) if last else 1.0
	var col: Color = Style.HOT.lerp(Color.WHITE, 0.5 * (1.0 - beat)) if last else Color.WHITE
	Style.bar(self, Rect2(size.x * 0.5 - 70, 10, 126, 46), Color(Style.DARK, 0.72))
	Style.write(self, Vector2(size.x * 0.5, 47), v.time_text(), 38, col, 0.5, 4)


## Online: how long news take to the other side and back, and a word when none come.
func _draw_line_state() -> void:
	if not main.online.is_together() or main.online.link == null:
		return
	var ms: int = main.online.ping_ms()
	Style.write(self, Vector2(size.x - 14, 26), "%d ms" % ms, 15, Style.GOOD if ms < 90 else Style.GOLD if ms < 170 else Style.HOT, 1.0, 4, Style.plain())
	var late: String = main.online.waits_for()
	if late != "":
		var text := "Waiting for " + late
		var wide := Style.width(text, 24) + 60.0
		Style.bar(self, Rect2(size.x * 0.5 - wide * 0.5 - 7, 74, wide, 44), Color(Style.DARK, 0.86))
		Style.write(self, Vector2(size.x * 0.5, 104), text, 24, Style.GOLD, 0.5, 4)


## A small mark over each head, so nobody loses himself. Those of people lie on top of those of computers.
func _draw_tags() -> void:
	var computers := range(_count()).filter(func(i): return main.cpus[i] != null)
	for i in computers + range(_count()).filter(func(k): return not k in computers):
		var f = main.world.fighters[i]
		if f.state == "gone" or not main.fighter_views[i].is_shown():
			continue
		var p: Vector2 = main.draw_position(f)
		var at: Vector2 = main.to_screen(p.x, p.y + f.a.ecb_height + 6.5)
		var col: Color = main.color_of(i)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -9), at + Vector2(7, -9), at]), col)
		Style.write(self, at + Vector2(0, -13), main.player_names[i], 17, col, 0.5, 5)


func _draw_word() -> void:
	var t: float = _word.age / 9.0
	# Slams in from big, then stays.
	var letters := int(_word.size * lerpf(1.7, 1.0, 1.0 - pow(1.0 - minf(t, 1.0), 3.0)))
	var fade: float = minf(1.0, t * 1.6) * clampf((_word.life - _word.age) / 8.0, 0.0, 1.0)
	Style.write(self, Vector2(size.x * 0.5, size.y * 0.42 + letters * 0.36), _word.text, letters, Color(_word.color, fade), 0.5, 18)


func _draw_card(on: Control, i: int) -> void:
	var v = main.world.versus
	if v == null or i >= main.world.fighters.size():
		return
	var f = main.world.fighters[i]
	var r := _card_area(i)
	var col: Color = main.color_of(i)
	Style.bar(on, r, Color(Style.DARK, 0.80))
	Style.bar(on, Rect2(r.position.x - 4, r.position.y, 7, r.size.y), col)
	var head: Texture2D = main.portraits.card(i, f.character.id, main.fighter_views[i].face, main.colors[i])
	on.draw_texture_rect(head, Rect2(r.position + Vector2(12, 1), Vector2(82, 82)), false, Color(1, 1, 1, 0.35 if f.state == "gone" else 1.0))
	var left := r.position.x + 100.0
	Style.write(on, Vector2(left, r.position.y + 17), main.player_names[i], 14, col)
	Style.write(on, Vector2(left + Style.width(main.player_names[i], 14) + 7, r.position.y + 17), f.character.name, 14, Style.DIM)

	if v.is_beaten(i) and (v.places[i] > 1 or v.in_teams()):
		var word := "LEFT" if v.quit[i] else "OUT"
		Style.write(on, Vector2(left, r.position.y + 57), word, 36, Style.DIM, 0.0, 6)
		if not v.in_teams():
			Style.write(on, Vector2(left + Style.width(word, 36) + 12, r.position.y + 57), Style.place(v.places[i]), 24, col, 0.0, 5)
	elif f.state != "gone":
		var p: float = f.percent
		var hot := clampf(p / 150.0, 0.0, 1.0)
		var shake := Vector2.ZERO
		if _hurt[i] < 9:
			shake = Vector2(sin(_hurt[i] * 2.4), cos(_hurt[i] * 3.1)) * (9 - _hurt[i]) * 0.7
		var whole := "%d" % int(p)
		var at := Vector2(left, r.position.y + 57) + shake
		var tint := Color(1.0, 1.0 - hot * 0.78, 1.0 - hot * 0.88)
		Style.write(on, at, whole, 42, tint, 0.0, 6)
		Style.write(on, at + Vector2(Style.width(whole, 42) + 3, 0), ".%d%%" % (int(p * 10.0) % 10), 20, tint, 0.0, 5)
	_draw_stocks(on, Vector2(left, r.position.y + 62), i, f.character.id)
	_draw_wins(on, r, i, col)
	for n in f.special.needles:
		var at := Vector2(r.end.x - 12.0 - n * 8.0, r.position.y + 14.0)
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -9), at + Vector2(2.6, 2), at + Vector2(0, 6), at + Vector2(-2.6, 2)]), Color(0.86, 0.72, 1.0))
	Style.gauge(on, Vector2(r.end.x - 14.0, r.position.y + 15.0), Steam.share_wound(f), main.world.frame)
	var shield: float = clampf(f.shield_hp / main.data.common.shield_max, 0.0, 1.0)
	if shield < 1.0:
		on.draw_rect(Rect2(left, r.end.y - 3, 140 * shield, 3), FighterView.SHIELD_WORN.lerp(FighterView.SHIELD_FULL, shield))


func _draw_stocks(on: Control, at: Vector2, i: int, id: String) -> void:
	var v = main.world.versus
	if v.endless():
		Style.write(on, at + Vector2(0, 15), "%+d" % v.points(i), 17, Style.GOLD)
		return
	var count: int = v.stocks[i]
	var head: Texture2D = main.portraits.head(i, id, main.colors[i])
	if count > MOST_ICONS:
		on.draw_texture_rect(head, Rect2(at, Vector2(19, 19)), false)
		Style.write(on, at + Vector2(23, 15), "x %d" % count, 16)
		return
	for n in count:
		var spot := Rect2(at + Vector2(n * 23.0, 0), Vector2(19, 19))
		on.draw_circle(spot.get_center(), 10.5, Color(main.color_of(i), 0.85))
		on.draw_texture_rect(head, spot, false)


## Matches won in this set, as small lights.
func _draw_wins(on: Control, r: Rect2, i: int, col: Color) -> void:
	for n in main.wins_needed() if main.wins_needed() > 1 and main.mode == "versus" else 0:
		var at := Vector2(r.end.x - 8.0 - n * 15.0, r.end.y - 12.0)
		on.draw_circle(at, 5.5, Color(0.16, 0.18, 0.25))
		if n < main.wins[i]:
			on.draw_circle(at, 4.5, col.lightened(0.25))
