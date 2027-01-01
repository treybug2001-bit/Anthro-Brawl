extends Control
## What a match shows on top of the picture: clock, percents, stocks, who is who, and the big words.

const Style := preload("res://view/style.gd")
const FighterView := preload("res://view/fighter_view.gd")
const Steam := preload("res://view/steam.gd")
const Knockout := preload("res://view/knockout.gd")
const Course := preload("res://sim/course.gd")
const TargetScreens := preload("res://view/target_screens.gd")
const CARD := Vector2(262, 84)
## More stocks than this are written as a number.
const MOST_ICONS := 5
## When somebody is knocked out his card is struck: for how many frames, and how far it jumps, by size (see knockout.gd).
const STRUCK_FRAMES := 24.0
const STRUCK := [7.0, 10.0, 14.0]
## The stock he lost swells up, cracks, and falls apart. In frames: until it cracks, until it bursts, until all is gone.
const CRACK := 5
const BURST := 11
const SHARDS_GONE := 52
## How large it swells, as a share of its usual size.
const SWOLLEN := 2.3
## Its pieces along a jagged crack from top to bottom, and how far each flies: the corners inside the coin, which is 1 wide,
## then the two angles between which its rim belongs to the piece.
const PIECES := [
	[[Vector2(0.06, -0.20), Vector2(-0.08, 0.02), Vector2(-0.28, 0.0)], 166.0, 259.0, 1.0],
	[[Vector2(-0.28, 0.0), Vector2(-0.08, 0.02), Vector2(0.10, 0.22)], 92.0, 166.0, 0.62],
	[[Vector2(0.28, -0.24), Vector2(0.06, -0.20)], -101.0, -12.0, 1.25],
	[[Vector2(0.28, 0.16), Vector2(0.10, 0.22), Vector2(-0.08, 0.02), Vector2(0.06, -0.20), Vector2(0.28, -0.24)], -12.0, 26.0, 0.80],
	[[Vector2(0.10, 0.22), Vector2(0.28, 0.16)], 26.0, 92.0, 1.10],
]
const CUT_EDGE := Color(0.10, 0.05, 0.09)
## On a course an arrow points at every target outside the picture. It stays so far from the left, the top, the right and the bottom.
const ARROWS := [44.0, 128.0, 44.0, 76.0]
## For how many frames a stock may be gone before its knockout is certain.
const MOST_WAIT := 30

var main
## The big word in the middle: {text, age, life, color, size}
var _word := {}
## Frames since each player's percent last went up, for the shake.
var _hurt := []
var _was := []
## Who has just been knocked out: {age, size}, one for each player, or {}.
var _lost := []
## How many stocks each card shows. Online one is lost a moment before it is certain, and it must not go without a sound.
var _held := []
var _missing := []
var _cards: Array = []
## What a boss has left, across the top: [whose, the share that is drawn, the share that was just lost behind it, frames since a blow].
var _boss := [-1, 1.0, 1.0, 99]
var _bar := Control.new()
## In Survival the number of the beaten on show, and the frame on which it last went up.
var _beaten := [0, -99]
## The frame each target of a course was broken on, for a flash: {target: frame}
var _struck := {}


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
	_bar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_boss)
	add_child(_bar)
	clear()


func clear() -> void:
	_word = {}
	_hurt = _cards.map(func(_n): return 99)
	_was = range(_cards.size()).map(func(i): return main.world.fighters[i].percent if i < main.world.fighters.size() else 0.0)
	_lost = _cards.map(func(_n): return {})
	_held = range(_cards.size()).map(_stocks_of)
	_missing = _cards.map(func(_n): return 0)
	_boss = [-1, 1.0, 1.0, 99]
	_struck.clear()
	_beaten = [main.solo.run.state.beaten if main.solo and main.solo.is_survival() else 0, -99]


## Somebody with health has no card. He has a bar.
func _is_boss(i: int) -> bool:
	return main.world.fighters[i].health > 0.0


func _stocks_of(i: int) -> int:
	var v = main.world.versus
	return v.stocks[i] if v != null and i < v.stocks.size() else 0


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
		if not _lost[i].is_empty():
			_lost[i].age += 1
			if _lost[i].age > SHARDS_GONE:
				_lost[i] = {}
		if _is_boss(i):
			# Once he is out, his damage is forgotten, but nothing is left of him.
			var left: float = 0.0 if main.world.versus.is_beaten(i) else clampf(1.0 - p / main.world.fighters[i].health, 0.0, 1.0)
			_boss = [i, move_toward(_boss[1], left, 0.03), _boss[2], _hurt[i]]
			if _hurt[i] > 30:
				_boss[2] = move_toward(_boss[2], _boss[1], 0.008)
	for e in main.world.events:
		match e.type:
			"ko":
				if e.victim < _count():
					_lost[e.victim] = {"age": 0, "size": Knockout.size_of(e, main.world.blast)}
					_held[e.victim] = _stocks_of(e.victim)
			"count":
				_say("READY" if main.world.targets and int(main.world.versus.rules.get("count", 3)) == 1 else str(e.number), 40, Color.WHITE, 170)
			"go":
				_say("SUDDEN DEATH" if e.sudden else "GO!" if main.world.targets else "FIGHT!", 46, Style.HOT if e.sudden else Style.GOLD, 150)
			"target":
				_struck[e.target] = main.world.frame
			"game":
				var held: bool = main.solo.is_survival() and main.world.versus.has_won(0)
				_say("SURVIVED!" if held else "COMPLETE!" if main.world.targets else "GAME!", 999, Style.GOLD, 150 if held or main.world.targets else 190)
			"sudden":
				_say("TIE", 40, Style.HOT, 150)
				_held = range(_cards.size()).map(_stocks_of)
	for i in _count():
		# Stocks also go without a knockout, when somebody leaves.
		_missing[i] = _missing[i] + 1 if _stocks_of(i) < _held[i] else 0
		if _missing[i] > MOST_WAIT or _stocks_of(i) > _held[i]:
			_held[i] = _stocks_of(i)
			_missing[i] = 0


func _say(text: String, life: int, color: Color, letters: int) -> void:
	_word = {"text": text, "age": 0, "life": life, "color": color, "size": letters}


func _process(delta: float) -> void:
	visible = main.mode != "title" and main.world.versus != null and not main.menus.screen in ["results", "learned", "run", "scene", "tally", "finale", "round", "held", "course", "cleared"]
	if not visible:
		return
	queue_redraw()
	for i in _cards.size():
		# On a course nobody deals damage.
		_cards[i].visible = i < _count() and not _is_boss(i) and main.world.targets == null
		if _cards[i].visible:
			_cards[i].modulate.a = main.see_through(_cards[i].modulate.a, _card_area(i), delta)
			if not _lost[i].is_empty() and _lost[i].age < BURST + 16:
				# This is the moment to look at it, whatever burns behind it.
				_cards[i].modulate.a = maxf(_cards[i].modulate.a, 0.8)
			_cards[i].queue_redraw()
	_bar.visible = _boss[0] >= 0 and _boss[0] < _count() and _is_boss(_boss[0]) and main.world.versus.phase != "count"
	if _bar.visible:
		_bar.modulate.a = maxf(main.see_through(_bar.modulate.a, _boss_area(), delta), 0.5)
		_bar.queue_redraw()


func _boss_area() -> Rect2:
	return Rect2(size.x * 0.5 - 300.0, 66.0, 600.0, 46.0)


## His name, what he has left, how close he is to losing his balance, and a mark where he will lose his temper.
func _draw_boss() -> void:
	if _boss[0] < 0 or _boss[0] >= _count() or not _is_boss(_boss[0]):
		return
	var f = main.world.fighters[_boss[0]]
	var how: Dictionary = f.character.boss
	var r := _boss_area()
	var hit: float = maxf(1.0 - _boss[3] / 9.0, 0.0)
	r.position.x += sin(_boss[3] * 2.4) * 5.0 * hit
	Style.write(_bar, r.position + Vector2(8, 16), f.character.name.to_upper(), 20, Style.HOT if f.enraged else Color.WHITE, 0.0, 5)
	var bar := Rect2(r.position + Vector2(0, 21), Vector2(r.size.x, 15))
	Style.bar(_bar, bar.grow(3.0), Color(Style.DARK, 0.85), 8.0)
	var was := bar
	was.size.x *= _boss[2]
	Style.bar(_bar, was, Color(1.0, 0.93, 0.72), 7.0)
	var now := bar
	now.size.x *= _boss[1]
	if now.size.x > 1.0:
		var red := Color(0.93, 0.16, 0.10) if not f.enraged else Color(1.0, 0.40, 0.06).lerp(Color(0.95, 0.14, 0.05), 0.5 + 0.5 * sin(main.world.frame * 0.17))
		Style.bar(_bar, now, red.lerp(Color.WHITE, hit * 0.7), 7.0)
	if not f.enraged:
		var mark: float = bar.position.x + bar.size.x * (1.0 - how.rage_at)
		_bar.draw_line(Vector2(mark + 2, bar.position.y), Vector2(mark - 2, bar.end.y), Color(Style.DARK, 0.8), 2.0)
	# Gold fills up with the blows he takes. Full, he reels, and it runs out while everybody may do with him what they like.
	var open: bool = f.open_left > 0
	var share: float = float(f.open_left) / how.open_frames if open else f.stagger / how.stagger
	var thin := Rect2(r.position + Vector2(0, 41), Vector2(r.size.x * 0.5, 5))
	Style.bar(_bar, thin.grow(1.5), Color(Style.DARK, 0.75), 3.0)
	thin.size.x *= clampf(share, 0.0, 1.0)
	if thin.size.x > 1.0:
		Style.bar(_bar, thin, Style.GOLD if not open else Style.GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(main.world.frame * 0.5)), 2.5)
	if open:
		Style.write(_bar, Vector2(r.position.x + r.size.x * 0.5 + 12, r.position.y + 49), "STAGGERED", 18, Style.GOLD, 0.0, 5)


func _card_area(i: int) -> Rect2:
	# Closer together the more there are, and teammates side by side.
	var shown: Array = main.in_order().filter(func(k): return k < _count() and not _is_boss(k))
	var step: float = [350.0, 350.0, 350.0, 330.0, 300.0][shown.size()]
	var apart := 0.0
	if main.in_teams() and _count() > 2:
		step = 282.0
		apart = 27.0 * (1 if main.world.versus.team[i] > 0 else -1)
	return Rect2(Vector2(size.x * 0.5 + (shown.find(i) - (shown.size() - 1) * 0.5) * step + apart - CARD.x * 0.5, size.y - CARD.y - 10.0), CARD)


func _draw() -> void:
	if main.world.versus == null:
		return
	_draw_clock()
	if main.world.targets:
		_draw_course()
		if not _word.is_empty():
			_draw_word()
		return
	if main.solo.is_survival() and main.mode == "versus":
		_draw_survival()
	elif main.solo.is_on() and main.mode == "versus" and not main.solo.run.is_done():
		_draw_run()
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


## In the Arcade: how far he is, and before a fight what it is about.
func _draw_run() -> void:
	var v = main.world.versus
	var run = main.solo.run
	Style.write(self, Vector2(24, 34), main.solo.step_text().to_upper(), 22, Color.WHITE, 0.0, 5)
	Style.write(self, Vector2(24, 58), Style.thousands(run.state.score) + " points", 16, Style.GOLD, 0.0, 4, Style.plain())
	_draw_title(run.fight().title)


## What the fight is about, while it counts down.
func _draw_title(title: String) -> void:
	var v = main.world.versus
	if v.phase == "count" and not v.sudden:
		var out := minf(v.age / 10.0, 1.0)
		Style.bar(self, Rect2(size.x * 0.5 - 320.0 * out, 74, 640.0 * out, 62), Color(Style.DARK, 0.8 * out), 20.0)
		Style.write(self, Vector2(size.x * 0.5, 119), title.to_upper(), 40, Color(Style.GOLD, out), 0.5, 6)


## In Survival: how many he has beaten in the whole run, in place of the clock, and how many are still to come in this round.
func _draw_survival() -> void:
	var v = main.world.versus
	var run = main.solo.run
	var out: int = v.outlasted(0)
	var beaten: int = run.state.beaten + out
	if beaten > _beaten[0]:
		_beaten = [beaten, main.world.frame]
	var fresh: float = clampf(1.0 - (main.world.frame - _beaten[1]) / 24.0, 0.0, 1.0)
	var middle := size.x * 0.5
	Style.bar(self, Rect2(middle - 86, 10, 158, 50), Color(Style.DARK, 0.72).lerp(Color(Style.GOLD, 0.9), fresh))
	var number := str(beaten)
	var letters := 38 + int(12.0 * fresh)
	var wide := Style.width(number, 38) + 8.0 + Style.width("BEATEN", 18)
	Style.write(self, Vector2(middle - wide * 0.5 + Style.width(number, 38) * 0.5 - 7, 48 + 4.0 * fresh), number, letters, Color.WHITE, 0.5, 4)
	Style.write(self, Vector2(middle + wide * 0.5 - 7, 46), "BEATEN", 18, Style.GOLD.lerp(Color.WHITE, fresh), 1.0, 4)
	Style.write(self, Vector2(24, 34), main.solo.step_text().to_upper(), 22, Color.WHITE, 0.0, 5)
	var left: int = run.fight().many - out
	Style.write(self, Vector2(24, 58), "The last one" if left == 1 else "%d to go" % left if left > 0 else "Round survived", 16, Style.GOLD, 0.0, 4, Style.plain())
	_draw_title(run.fight().title)


## On a course: the time so far, what is left to break, and which way it is to those out of sight.
func _draw_course() -> void:
	var v = main.world.versus
	var all: Array = main.world.targets.broken
	var middle := size.x * 0.5
	var done: bool = v.phase == "over"
	Style.bar(self, Rect2(middle - 112, 10, 210, 50), Color(Style.DARK, 0.76))
	# The digits stand still, so that the eye can read them.
	var x := middle - 92.0
	for letter in Course.time_text(v.played):
		var wide := 12.0 if letter in ":." else 25.0
		Style.write(self, Vector2(x + wide * 0.5, 49), letter, 38, Style.GOLD if done else Color.WHITE, 0.5, 4)
		x += wide
	Style.bar(self, Rect2(middle - 154, 65, 294, 31), Color(Style.DARK, 0.76), 8.0)
	for i in all.size():
		var at := Vector2(middle - 7.0 + (i - (all.size() - 1) * 0.5) * 27.0, 80)
		var fresh: float = clampf(1.0 - (main.world.frame - _struck.get(i, -99)) / 20.0, 0.0, 1.0)
		TargetScreens.bullseye(self, at, 10.5, all[i] < 0)
		if fresh > 0.0 and all[i] >= 0:
			draw_circle(at, 12.0 + 16.0 * (1.0 - fresh), Color(Style.GOLD, fresh), false, 3.0, true)
	Style.write(self, Vector2(24, 34), main.data.stage.name.to_upper(), 22, Color.WHITE, 0.0, 5)
	if main.mode == "versus":
		var id: String = main.world.fighters[0].character.id
		var best: int = main.solo.best_time(id, main.data.stage.id)
		Style.write(self, Vector2(24, 58), "Your best  " + Course.time_text(best) if best > 0 else "No time yet", 16, Style.GOLD, 0.0, 4, Style.plain())
		var next: int = Course.MEDALS.find(Course.medal_of(main.solo.targets, main.data.stage.id, id, best) if best > 0 else "") + 1
		if next < Course.MEDALS.size():
			TargetScreens.medal(self, Vector2(33, 78), 6.5, Course.MEDALS[next])
			Style.write(self, Vector2(48, 82), Course.time_text(Course.time_for(main.solo.targets, main.data.stage.id, id, Course.MEDALS[next])), 16, Color.WHITE, 0.0, 4, Style.plain())
		if not done and not main.menus.is_open():
			var text := "{reset}  Start over" if main.prompts.source() == main.prompts.KEYS else "{step}  Start over"
			main.prompts.write(self, Vector2(size.x - 20, size.y - 16), text, 15, Color(Color.WHITE, 0.75), 1.0)
	if v.phase == "count" and int(v.rules.get("count", 3)) > 1:
		draw_set_transform(Vector2(0, 26))
		_draw_title(main.data.stage.name)
		draw_set_transform(Vector2.ZERO)
	if not done:
		_draw_arrows()


func _draw_arrows() -> void:
	var t = main.world.targets
	var inside := Rect2(ARROWS[0], ARROWS[1], size.x - ARROWS[0] - ARROWS[2], size.y - ARROWS[1] - ARROWS[3])
	for i in t.broken.size():
		var at: Vector2 = t.at(i, main.world.frame)
		var spot: Vector2 = main.to_screen(at.x, at.y)
		if t.broken[i] >= 0 or Rect2(Vector2.ZERO, size).grow(-6.0).has_point(spot):
			continue
		var edge := spot.clamp(inside.position, inside.end)
		var way := (spot - edge).normalized()
		TargetScreens.bullseye(self, edge, 9.0, true, 0.92)
		var tip := edge + way * 31.0
		var side := way.orthogonal() * 12.0
		draw_colored_polygon(PackedVector2Array([edge + way * 34.0, edge + way * 13.0 + side * 1.35, edge + way * 13.0 - side * 1.35]), Color(Style.DARK, 0.85))
		draw_colored_polygon(PackedVector2Array([tip, edge + way * 15.0 + side, edge + way * 15.0 - side]), Style.GOLD)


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
		if f.state == "gone" or not main.fighter_views[i].is_shown() or _is_boss(i):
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


## The more damage, the redder.
static func heat(percent: float) -> Color:
	var hot := clampf(percent / 150.0, 0.0, 1.0)
	return Color(1.0, 1.0 - hot * 0.78, 1.0 - hot * 0.88)


func _draw_card(on: Control, i: int) -> void:
	var v = main.world.versus
	if v == null or i >= main.world.fighters.size():
		return
	var f = main.world.fighters[i]
	var r := _card_area(i)
	var col: Color = main.color_of(i)
	var struck: float = maxf(1.0 - _lost[i].age / STRUCK_FRAMES, 0.0) if not _lost[i].is_empty() else 0.0
	if struck > 0.0:
		on.draw_set_transform(Vector2(cos(_lost[i].age * 2.3), sin(_lost[i].age * 1.7 + 1.2)) * STRUCK[_lost[i].size] * struck * struck)
	Style.bar(on, r, Color(Style.DARK, 0.80).lerp(Color(col.lerp(Color.WHITE, 0.4), 0.95), pow(struck, 3.0)))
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
		var shake := Vector2.ZERO
		if _hurt[i] < 9:
			shake = Vector2(sin(_hurt[i] * 2.4), cos(_hurt[i] * 3.1)) * (9 - _hurt[i]) * 0.7
		var whole := "%d" % int(p)
		var at := Vector2(left, r.position.y + 57) + shake
		var tint := heat(p)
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
	var count: int = maxi(v.stocks[i], _held[i])
	var head: Texture2D = main.portraits.head(i, id, main.colors[i])
	var line: Array = v.line_of(i)
	if count > MOST_ICONS and not line:
		on.draw_texture_rect(head, Rect2(at, Vector2(19, 19)), false)
		Style.write(on, at + Vector2(23, 15), "x %d" % count, 16)
	else:
		if count > MOST_ICONS:
			Style.write(on, at + Vector2(MOST_ICONS * 23.0 + 2, 15), "+%d" % (count - MOST_ICONS), 16)
		for n in mini(count, MOST_ICONS):
			var spot := Rect2(at + Vector2(n * 23.0, 0), Vector2(19, 19))
			on.draw_circle(spot.get_center(), 10.5, Color(main.color_of(i), 0.85))
			# Behind him in the line are the faces of those who come next.
			var at_line: int = line.size() - count + n
			on.draw_texture_rect(main.portraits.still(line[at_line].id) if line and at_line != v.turn[i] else head, spot, false)
	if not _lost[i].is_empty():
		_draw_broken(on, at + Vector2((count if count <= MOST_ICONS else 0) * 23.0 + 9.5, 9.5), head, main.color_of(i), _lost[i].age)


## The stock that was just lost: it swells up white, cracks, and its pieces fly off and fall.
func _draw_broken(on: Control, at: Vector2, head: Texture2D, col: Color, age: int) -> void:
	var big: float = 19.0 * lerpf(1.0, SWOLLEN, 1.0 - pow(1.0 - minf(age / 3.0, 1.0), 2.0))
	var flown: float = maxf(age - BURST, 0.0)
	var fade: float = clampf((SHARDS_GONE - age) / 14.0, 0.0, 1.0)
	var white: float = clampf(1.0 - (age - 2.0) / CRACK, 0.0, 1.0)
	for k in PIECES.size():
		var shape := PackedVector2Array(PIECES[k][0])
		for n in 6:
			shape.append(Vector2.from_angle(deg_to_rad(lerpf(PIECES[k][1], PIECES[k][2], n / 5.0))) * 0.5)
		var middle := Vector2.ZERO
		for p in shape:
			middle += p / shape.size()
		var way := middle.normalized()
		# Apart by a hair while it cracks, then off in all directions, and down.
		var gap: float = clampf((age - CRACK + 1.0) / (BURST - CRACK), 0.0, 1.0) * 2.0
		var spot: Vector2 = at + way * (gap + 80.0 * PIECES[k][3] * (1.0 - exp(-flown * 0.045))) + Vector2(0.0, 0.085 * flown * flown - 1.7 * PIECES[k][3] * flown)
		var turn: float = flown * PIECES[k][3] * (0.17 if k % 2 else -0.14)
		var points := PackedVector2Array()
		var spots := PackedVector2Array()
		for p in shape:
			points.append(spot + ((p - middle).rotated(turn) + middle) * big)
			spots.append(p + Vector2(0.5, 0.5))
		on.draw_colored_polygon(points, Color(col, fade))
		on.draw_colored_polygon(points, Color(1.0, 1.0, 1.0, fade), spots, head)
		if white > 0.0:
			on.draw_colored_polygon(points, Color(1.0, 1.0, 1.0, white))
		if age >= CRACK:
			points.append(points[0])
			on.draw_polyline(points, Color(CUT_EDGE, fade), 1.6, true)


## Matches won in this set, as small lights.
func _draw_wins(on: Control, r: Rect2, i: int, col: Color) -> void:
	for n in main.wins_needed() if main.wins_needed() > 1 and main.mode == "versus" else 0:
		var at := Vector2(r.end.x - 8.0 - n * 15.0, r.end.y - 12.0)
		on.draw_circle(at, 5.5, Color(0.16, 0.18, 0.25))
		if n < main.wins[i]:
			on.draw_circle(at, 4.5, col.lightened(0.25))
