extends RefCounted
## The screens of the solo modes: difficulty and best score in the fighter select, the map of the run between the fights,
## the points after one, the end of the run, and the table of best scores. view/menus.gd opens them, hands on what is
## pressed, and draws the rows. The run itself is in view/solo.gd. Those of Survival alone are in view/survival_screens.gd,
## and those of Break the Targets in view/target_screens.gd.

const Style := preload("res://view/style.gd")
const Colors := preload("res://view/colors.gd")
const Scenes := preload("res://view/scenes.gd")

## The points come up one line after the other: after so many seconds, and so many apart.
const FIRST_LINE := 0.55
const NEXT_LINE := 0.24
## How long a sum counts up.
const COUNTING := 0.7
## Where the fighters of one side stand on the map, by how many they are: [how far from the edge, how tall].
## A boss is this much taller in the picture than anybody else.
const BOSS_TALL := 1.16
const STANDS := {1: [[0.165, 1.0]], 2: [[0.21, 1.0], [0.085, 0.84]], 3: [[0.195, 1.0], [0.075, 0.86], [0.295, 0.80]]}

var menus
var scenes
var _from_kept := false
## Which page of the best scores: the Arcade and Survival, or the courses.
var _page := 0
## Lines on show, and whether he does not want to wait for the rest.
var _shown := 0
var _all_at_once := false


func _init(owner_) -> void:
	menus = owner_
	scenes = Scenes.new(owner_)


func _solo():
	return menus.main.solo


# --- Going from one to the next ---

func rows(screen: String) -> Array:
	var main = menus.main
	var solo = main.solo
	match screen:
		"pause" when solo.is_survival():
			return menus.survival_screens.rows(screen)
		"pause" when solo.is_targets():
			return menus.target_screens.rows(screen)
		"solo":
			var out := []
			if solo.has_kept():
				out.append({"text": "GO ON WITH THE ARCADE", "go": go_on, "hint": kept_text()})
			if solo.survival_kept:
				out.append({"text": "GO ON WITH SURVIVAL", "go": menus.survival_screens.go_on, "hint": menus.survival_screens.kept_text()})
			out.append({"text": "ARCADE", "go": menus.pick_fighters.bind("solo"), "hint": "%d fights in a row, each a little harder" % solo.how.fights.size() + (". The run you have left ends with it" if solo.has_kept() else "")})
			out.append({"text": "SURVIVAL", "go": menus.pick_fighters.bind("survival"), "hint": "One stock, and one opponent after the other. How many can you beat?" + (" The run you have left ends with it" if solo.survival_kept else "")})
			out.append({"text": "BREAK THE TARGETS", "go": menus.pick_fighters.bind("targets"), "hint": "Ten targets on an obstacle course, against the clock"})
			out.append({"text": "BEST SCORES", "go": menus.go_to.bind("scores"), "hint": "For every fighter, and the best times on every course"})
			out.append({"text": "BACK", "go": menus._back})
			return out
		"pause":
			var out := [{"text": "RESUME", "go": menus.resume}]
			if main.only_computers_left():
				out.append({"text": "END IT HERE", "go": func():
					menus.resume()
					main.world.versus.called = true, "hint": "You are out. Whoever is ahead wins"})
			out.append({"text": "OPTIONS", "go": menus.go_to.bind("options")})
			out.append({"text": "CONTROLS", "go": menus.go_to.bind("controls")})
			out.append({"text": "LEAVE THE RUN", "go": func():
				solo.walk_out()
				leave(), "hint": "This fight counts as lost. The run itself waits for you"})
			return out
		"run":
			if not solo.run.state.lost:
				return [{"text": "FIGHT", "go": _talk}]
			return [
				{"text": "CONTINUE", "go": func():
					solo.continue_()
					_fight(), "hint": "The same fight again. Your points go down from %s to %s" % [Style.thousands(solo.run.state.score), Style.thousands(solo.run.after_continue())] if solo.run.state.score > 0 else "The same fight again"},
				{"text": "END THE RUN", "go": _to_the_end, "hint": "Your points count for the best scores"},
			]
		"tally":
			return [{"text": "GO ON" if solo.run.is_done() else "NEXT FIGHT", "go": _to_the_end if solo.run.is_done() else to_map}]
		"finale":
			return [{"text": "ONCE MORE", "go": menus.pick_fighters.bind("solo")}, {"text": "MAIN MENU", "go": main.to_title}]
	return []


## Straight back into the run that waits.
func go_on() -> void:
	_solo().go_on()
	to_map()


func kept_text() -> String:
	var s: Dictionary = _solo().kept
	return "%s on %s, fight %d of %d, %s points" % [menus.main.fighter_name(s.fighter), _solo().difficulty_of(s.difficulty).name, s.fight + 1, _solo().how.fights.size(), Style.thousands(s.score)]


## The map, with the next stage behind it.
func to_map() -> void:
	menus.main.show_stage(_solo().run.fight().stage)
	menus.open("run")


## Some have a word to say first. Whoever tries again has heard it.
func _talk() -> void:
	var f: Dictionary = _solo().run.fight()
	var who: Array = _solo().picks()
	if scenes.has_talk(f.kind, who[0].id):
		scenes.talk(f.kind, who[0], who[1], _fight)
	else:
		_fight()


func _fight() -> void:
	menus.close()
	menus.main.begin_fight()


func _to_the_end() -> void:
	_solo().end()
	var e: Dictionary = _solo().ending
	if e.all:
		scenes.ending({"id": e.fighter, "color": e.color}, menus.open.bind("finale"))
	else:
		menus.open("finale")


## Back to the solo menu. The run waits there.
func leave() -> void:
	menus.main.to_title()
	menus._from.solo = "title"
	menus.open("solo")


func open(which: String) -> void:
	var main = menus.main
	menus._row[which] = 0
	_shown = 0
	_all_at_once = false
	var big: Array = []
	match which:
		"run":
			big = _solo().picks()
		"tally":
			big = _winners()
		"finale":
			big = [{"id": _solo().ending.fighter, "color": _solo().ending.color}]
	main.portraits.rest(big.size())
	for i in big.size():
		main.portraits.live(i, big[i].id, big[i].color)
		if which == "tally" or which == "finale" and _solo().ending.all:
			main.portraits.show_off(i, main.portraits.WON)
	if which == "finale" and _solo().ending.all and scenes.was_skipped:
		# Or else he has just said something.
		main.sounds.voices.show_off(big[0].id, "win")


## What the lists do not understand. Returns true if that was all.
func act(what: String) -> bool:
	if menus.screen == "scene":
		return scenes.act(what)
	if menus.screen in ["tally", "finale"] and what in ["ok", "back"] and _shown < _steps():
		# He knows how to count. The first press shows all of it, the next one goes on.
		_all_at_once = true
		age(menus._screen_age)
		return true
	if menus.screen == "scores":
		if what in ["left", "right"]:
			_page = 1 - _page
			menus._sound("move")
		elif what in ["ok", "back"]:
			menus._back()
		return true
	if menus.screen == "run" and what == "back":
		menus._sound("back")
		leave()
		return true
	return false


# --- The points ---

## Is there still something to come, which a press brings up at once?
func is_counting() -> bool:
	return _shown < _steps()


## How many things come up one by one.
func _steps() -> int:
	return _solo().outcome.lines.size() + 1 if menus.screen == "tally" else _end_lines().size() + 1


func age(seconds: float) -> void:
	var now := _steps() if _all_at_once else clampi(floori((seconds - FIRST_LINE) / NEXT_LINE) + 1, 0, _steps())
	if now > _shown:
		menus._sound("pick" if now == _steps() else "move")
		if _all_at_once:
			_sum_since = -99.0
		elif now == _steps():
			_sum_since = seconds
	_shown = now


## When the sum began to count, in seconds since the screen opened.
var _sum_since := 0.0


func _counted(to: int, seconds: float) -> int:
	var t := clampf((seconds - _sum_since) / COUNTING, 0.0, 1.0)
	return roundi(to * (1.0 - pow(1.0 - t, 3.0)))


## Those who won the last fight, himself first.
func _winners() -> Array:
	var main = menus.main
	return main.world.fighters.filter(func(f): return main.world.versus.has_won(f.index)).map(func(f): return {"id": f.character.id, "color": main.colors[f.index]})


# --- Drawing ---

func draw(screen: String, seconds: float) -> void:
	match screen:
		"run":
			_draw_map()
		"scene":
			scenes.draw()
		"tally":
			_draw_tally(seconds)
		"finale":
			_draw_finale(seconds)
		"scores":
			_draw_scores()


func picture(slot: int, who: Dictionary, middle: float, bottom: float, tall: float, way: float, won := false, tint := Color.WHITE) -> void:
	var wide := tall * 560.0 / 620.0
	menus.draw_texture_rect(menus.main.portraits.live(slot, who.id, who.color, won), Rect2(middle - wide * 0.5, bottom - tall, wide * -way, tall), false, tint)


## In the fighter select, on both sides of him.
func draw_choice() -> void:
	var size: Vector2 = menus.size
	var solo = _solo()
	var id: String = menus.picks[0].id
	Style.write(menus, Vector2(size.x * 0.5, 82), "%d fights, one after the other" % solo.how.fights.size(), 15, Style.DIM, 0.5, 0, Style.plain())
	var left := size.x * 0.5 - 588.0
	Style.write(menus, Vector2(left, 150), "DIFFICULTY", 24, Style.DIM, 0.0, 5)
	for i in solo.how.difficulties.size():
		var d: Dictionary = solo.how.difficulties[i]
		var on: bool = d.id == solo.difficulty
		var r := Rect2(left + (10.0 if on else 0.0), 168 + i * 52, 300, 44)
		menus.pointer.spot(r, func():
			if not menus.picks[0].ready:
				solo.difficulty = d.id
				menus._sound("move"))
		Style.bar(menus, r, Color(Style.GOLD, 0.95) if on else Color(0.10, 0.11, 0.19, 0.82))
		var ink := Color(0.07, 0.06, 0.10) if on else Color.WHITE
		Style.write(menus, r.position + Vector2(26, 31), d.name.to_upper(), 24, ink)
		Style.write(menus, Vector2(r.end.x - 14, r.position.y + 30), "Points x %s" % str(d.score).trim_suffix(".0"), 17, ink, 1.0)
	var chosen: Dictionary = solo.difficulty_of()
	var y := 400.0
	for line in menus._in_lines(chosen.about, 17, 320.0):
		Style.write(menus, Vector2(left + 4, y), line, 17, Color.WHITE, 0.0, 4, Style.plain())
		y += 24.0
	Style.write(menus, Vector2(left + 4, y + 6), "Stocks: you %d, they %d" % [chosen.stocks, chosen.their_stocks], 17, Style.DIM, 0.0, 4, Style.plain())
	left = size.x * 0.5 + 290.0
	Style.write(menus, Vector2(left, 150), "BEST SCORE", 24, Style.DIM, 0.0, 5)
	var b: Dictionary = solo.best_of(id, solo.difficulty)
	if b.is_empty():
		Style.write(menus, Vector2(left, 200), "None yet", 34, Color(Style.DIM, 0.7), 0.0, 6)
	else:
		Style.write(menus, Vector2(left, 208), Style.thousands(b.score), 48, Style.GOLD, 0.0, 8)
		Style.write(menus, Vector2(left + 2, 240), _how_far(b), 17, Color.WHITE, 0.0, 4, Style.plain())
	var rival: String = solo.how.rivals[id]
	Style.write(menus, Vector2(left, 330), "RIVAL", 24, Style.DIM, 0.0, 5)
	menus.draw_texture_rect(menus.main.portraits.heads[rival], Rect2(left - 6, 340, 96, 96), false)
	Style.write(menus, Vector2(left + 98, 400), menus.main.fighter_name(rival).to_upper(), 26, Color.WHITE, 0.0, 6)


## "All of it, 2 continues"
func _how_far(b: Dictionary) -> String:
	var out: String = "All the way through" if b.all else "%d of %d fights won" % [b.won, _solo().how.fights.size()]
	return out + (", no continues" if b.continues == 0 and b.all else "" if b.continues == 0 else ", %d continue%s" % [b.continues, "" if b.continues == 1 else "s"])


## The stage behind goes dark above, below, and behind the words in the middle.
func dim_edges(strength: float) -> void:
	var size: Vector2 = menus.size
	menus._shade(strength)
	var dark := Color(0.02, 0.02, 0.06, 0.90)
	var none := Color(dark, 0.0)
	menus.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 150), Vector2(0, 150)]), PackedColorArray([dark, dark, none, none]))
	menus.draw_polygon(PackedVector2Array([Vector2(0, size.y - 330), Vector2(size.x, size.y - 330), size, Vector2(0, size.y)]), PackedColorArray([none, none, dark, dark]))
	# Dark behind the words in the middle.
	var soft := Color(0.02, 0.02, 0.06, 0.62)
	var clear := Color(soft, 0.0)
	for side in [-1.0, 1.0]:
		var x := size.x * 0.5
		var out: float = x + side * 330.0
		for band in [[60.0, 150.0, clear, soft], [150.0, 440.0, soft, soft], [440.0, 540.0, soft, clear]]:
			menus.draw_polygon(PackedVector2Array([Vector2(x, band[0]), Vector2(out, band[0]), Vector2(out, band[1]), Vector2(x, band[1])]), PackedColorArray([band[2], clear, clear, band[3]]))


func _draw_map() -> void:
	var size: Vector2 = menus.size
	var main = menus.main
	var run = _solo().run
	var s: Dictionary = run.state
	var f: Dictionary = run.fight()
	var lost: bool = s.lost
	dim_edges(0.62 if lost else 0.34)
	var middle := size.x * 0.5
	Style.write(menus, Vector2(middle, 46), "ARCADE", 34, Style.GOLD, 0.5, 6)
	Style.write(menus, Vector2(middle, 72), "%s     %s points%s" % [run.difficulty().name, Style.thousands(s.score), "" if s.continues == 0 else "     %d continue%s" % [s.continues, "" if s.continues == 1 else "s"]], 16, Style.DIM.lightened(0.3), 0.5, 4, Style.plain())

	# Himself, and his partner, against them.
	var who: Array = _solo().picks()
	var bottom := size.y - 188.0
	var full := bottom - 96.0
	for team in 2:
		var side := range(who.size()).filter(func(i): return who[i].team == team)
		var names := side.map(func(i): return main.fighter_name(who[i].id).to_upper())
		var stands: Array = STANDS[side.size()]
		for n in range(side.size() - 1, -1, -1):
			var x: float = size.x * stands[n][0]
			var beaten := lost and team == 0
			var tall: float = full * stands[n][1] * (BOSS_TALL if team == 1 and f.kind == "boss" else 1.0)
			picture(side[n], who[side[n]], x if team == 0 else size.x - x, bottom, tall, -1.0 if team == 0 else 1.0, false, Color(0.45, 0.45, 0.55) if beaten else Color.WHITE if n == 0 else Color(0.80, 0.80, 0.86))
		var letters := 32 if side.size() == 1 else 25 if side.size() == 2 else 21
		Style.write(menus, Vector2(size.x * 0.165 if team == 0 else size.x * 0.835, bottom - 4), " & ".join(names), letters, Style.TEAM[team].lightened(0.25), 0.5, 8)

	Style.write(menus, Vector2(middle, 142), _solo().step_text().to_upper(), 24, Style.DIM.lightened(0.3), 0.5, 5)
	Style.write(menus, Vector2(middle, 200), "DEFEATED" if lost else f.title.to_upper(), 54, Style.HOT if lost else Color.WHITE, 0.5, 10)
	var y := 234.0
	if lost:
		menus._draw_rows(Vector2(middle - 190, 246), 380.0, 50.0, 25)
		var all := rows("run")
		y = 372.0
		for line in menus._in_lines(all[clampi(menus._row.get("run", 0), 0, 1)].get("hint", ""), 17, 400.0):
			Style.write(menus, Vector2(middle, y), line, 17, Color.WHITE, 0.5, 4, Style.plain())
			y += 24.0
	else:
		var foes: Array = f.foes.map(func(id): return main.fighter_name(id))
		var text: String = f.about.format({"foes": foes[0] if foes.size() == 1 else ", ".join(foes.slice(0, -1)) + " and " + foes[-1], "friend": main.fighter_name(f.friend) if f.friend != "" else ""})
		# Three of them need more room.
		for line in menus._in_lines(text, 18, 430.0 if foes.size() < 3 else 330.0):
			Style.write(menus, Vector2(middle, y), line, 18, Color.WHITE, 0.5, 5, Style.plain())
			y += 25.0
		Style.write(menus, Vector2(middle, 378), "VS", 76, Color(Style.GOLD, 0.95), 0.5, 12)
		Style.write(menus, Vector2(middle, 418), main.data.stage.name.to_upper(), 24, Color.WHITE, 0.5, 6)
		var stocks: String = "%d stocks each" % f.yours.stocks if f.yours.stocks == f.theirs.stocks else "Stocks: you %d, they %d" % [f.yours.stocks, f.theirs.stocks]
		if f.kind == "boss":
			stocks = "You have %d stock%s" % [f.yours.stocks, "" if f.yours.stocks == 1 else "s"]
			Style.write(menus, Vector2(middle, 487), "His health: %d" % f.theirs.health, 16, Style.HOT, 0.5, 4, Style.plain())
		Style.write(menus, Vector2(middle, 443), "%s, %d minutes" % [stocks, run.how.minutes], 16, Style.DIM.lightened(0.2), 0.5, 4, Style.plain())
		Style.write(menus, Vector2(middle, 465), "Computer level %d" % f.level, 16, Style.DIM.lightened(0.2), 0.5, 4, Style.plain())
		if f.theirs.percent > 0.0:
			Style.write(menus, Vector2(middle, 487), "They start every stock at %d%%" % int(f.theirs.percent), 16, Style.GOOD, 0.5, 4, Style.plain())
	_draw_way(run, size.y - 172.0)
	menus._foot("{choose}  Choose     {ok}  Pick     {back}  Leave. The run waits for you" if lost else "{ok}  Fight     {back}  Leave. The run waits for you")


## All fights of the run in a row: done, next, and what is only a shadow yet.
func _draw_way(run, top: float) -> void:
	var size: Vector2 = menus.size
	var many: int = run.many()
	var gap := 14.0
	var wide := minf(186.0, (size.x - 60.0) / many - gap)
	var high := wide * 9.0 / 16.0
	var left := (size.x - many * (wide + gap) + gap) * 0.5
	for n in many:
		var f: Dictionary = run.fight(n)
		var now: bool = n == run.state.fight
		var done: bool = n < run.state.fight
		var r := Rect2(left + n * (wide + gap), top, wide, high)
		menus.draw_rect(r.grow(3.0), Color(0.05, 0.05, 0.10, 0.95))
		menus.draw_texture_rect(menus._card_of(f.stage).picture, r, false, Color(0.92, 0.92, 0.96) if now else Color(0.40, 0.42, 0.52) if done else Color(0.40, 0.41, 0.54))
		var tall := high * (0.92 if f.foes.size() < 3 else 0.74)
		for k in f.foes.size():
			var x: float = r.get_center().x + (k - (f.foes.size() - 1) * 0.5) * tall * 0.66
			# He is not to know yet who comes. Only the shape can be seen.
			var tint := Color.WHITE if now else Color(0.55, 0.57, 0.66) if done else Color(0.02, 0.02, 0.05)
			# His reflection wears something else.
			var head: Texture2D = menus.main.portraits.head(1, f.foes[k], _solo().picks()[1].color) if now and f.kind == "mirror" else menus.main.portraits.still(f.foes[k])
			menus.draw_texture_rect(head, Rect2(x - tall * 0.5, r.end.y - tall, tall, tall), false, tint)
		if done:
			menus._draw_tick(r.get_center() + Vector2(0, 4), 22.0, Style.GOOD)
		if now:
			menus.draw_rect(r.grow(4.0), Style.GOLD.lerp(Color.WHITE, 0.25 + 0.25 * sin(menus._age * 6.0)), false, 4.0)
		Style.write(menus, Vector2(r.get_center().x, r.end.y + 21), f.title.to_upper() if now or done else "?", 16, Style.GOLD if now else Style.DIM, 0.5, 5)


## His picture on the left, as after any match. Returns where the words begin.
func draw_hero(all: Array, col: Color, won: bool) -> float:
	var size: Vector2 = menus.size
	menus._shade(0.86)
	menus.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.46, 0), Vector2(size.x * 0.34, size.y), Vector2(0, size.y)]), Color(col.darkened(0.62), 0.85))
	for n in range(all.size() - 1, -1, -1):
		var tall: float = size.y * (1.0 if n == 0 else 0.74)
		var middle: float = size.x * float(0.225 if all.size() == 1 else [0.205, 0.36][n])
		menus.draw_texture_rect(menus.main.portraits.live(n, all[n].id, all[n].color, won), Rect2(middle - tall * 0.45, (size.y - tall) * 0.42, tall * 0.9, tall), false, Color.WHITE if n == 0 else Color(0.78, 0.78, 0.84))
	return size.x * 0.47


func draw_line(left: float, y: float, n: int, what: String, how_much: String, points: String) -> void:
	menus.draw_rect(Rect2(left, y - 24, 590, 34), Color(0.10, 0.11, 0.19, 0.75 if n % 2 == 0 else 0.4))
	Style.write(menus, Vector2(left + 14, y), what, 19, Style.DIM.lightened(0.2), 0.0, 0, Style.plain())
	Style.write(menus, Vector2(left + 380, y + 1), how_much, 21, Color.WHITE, 1.0)
	Style.write(menus, Vector2(left + 576, y + 1), points, 23, Style.GOLD, 1.0)


func _draw_tally(seconds: float) -> void:
	var run = _solo().run
	var o: Dictionary = _solo().outcome
	var left := draw_hero(_winners(), menus.main.color_of(0), true)
	Style.write(menus, Vector2(left, 92), run.fight(run.state.fight - 1).title.to_upper(), 24, Style.DIM.lightened(0.2), 0.0, 5)
	Style.write(menus, Vector2(left, 146), "FIGHT WON", 58, Color.WHITE, 0.0, 10)
	var y := 206.0
	for n in mini(_shown, o.lines.size()):
		draw_line(left, y + n * 38.0, n, o.lines[n][0], o.lines[n][1], Style.thousands(o.lines[n][2]))
	y += o.lines.size() * 38.0 + 10.0
	if _shown >= _steps():
		var d: Dictionary = run.difficulty()
		menus.draw_rect(Rect2(left, y - 26, 590, 2), Color(Style.GOLD, 0.5))
		Style.write(menus, Vector2(left + 14, y + 6), "%s, points x %s" % [d.name, str(d.score).trim_suffix(".0")], 19, Style.DIM.lightened(0.2), 0.0, 0, Style.plain())
		Style.write(menus, Vector2(left + 576, y + 8), "+ " + Style.thousands(_counted(o.sum, seconds)), 30, Color.WHITE, 1.0, 5)
		Style.write(menus, Vector2(left + 14, y + 58), "YOUR POINTS", 26, Color.WHITE, 0.0, 5)
		Style.write(menus, Vector2(left + 576, y + 62), Style.thousands(run.state.score - o.sum + _counted(o.sum, seconds)), 46, Style.GOLD, 1.0, 8)
		menus._draw_rows(Vector2(left, minf(y + 92.0, menus.size.y - 100.0)), 420.0, 48.0, 24)
	_draw_help()


## What there is to say at the end of a run: [[what, how much, points]]
func _end_lines() -> Array:
	var e: Dictionary = _solo().ending
	var out := [["Fights won", "%d of %d" % [e.won, e.many], ""], ["Difficulty", _solo().difficulty_of(e.difficulty).name, ""], ["Continues", str(e.continues), ""], ["Time in the fights", "%d:%02d" % [e.frames / 3600, e.frames / 60 % 60], ""]]
	if e.all and e.bonus > 0:
		out.append(["Without a single continue", "", "+ " + Style.thousands(e.bonus)])
	return out


func _draw_finale(seconds: float) -> void:
	var e: Dictionary = _solo().ending
	var left := draw_hero([{"id": e.fighter, "color": e.color}], Style.GOLD if e.all else Style.PLAYER[0], e.all)
	Style.write(menus, Vector2(left, 92), menus.main.fighter_name(e.fighter).to_upper(), 26, Style.DIM.lightened(0.2), 0.0, 5)
	Style.write(menus, Vector2(left, 146), "ARCADE CLEARED" if e.all else "THE RUN IS OVER", 58, Style.GOLD if e.all else Color.WHITE, 0.0, 10)
	var lines := _end_lines()
	for n in mini(_shown, lines.size()):
		draw_line(left, 206.0 + n * 38.0, n, lines[n][0], lines[n][1], lines[n][2])
	var y := 206.0 + lines.size() * 38.0 + 34.0
	if _shown >= _steps():
		Style.write(menus, Vector2(left + 14, y + 10), "YOUR POINTS", 26, Color.WHITE, 0.0, 5)
		Style.write(menus, Vector2(left + 576, y + 16), Style.thousands(_counted(e.score, seconds)), 62, Style.GOLD, 1.0, 10)
		if e.record:
			Style.write(menus, Vector2(left + 14, y + 62), "NEW BEST SCORE" if e.before > 0 else "YOUR FIRST SCORE HERE", 32, Style.GOOD.lerp(Color.WHITE, 0.5 + 0.5 * sin(menus._age * 6.0)), 0.0, 7)
			if e.before > 0:
				Style.write(menus, Vector2(left + 576, y + 58), "Before: " + Style.thousands(e.before), 18, Style.DIM, 1.0, 0, Style.plain())
		else:
			Style.write(menus, Vector2(left + 14, y + 58), "Your best: " + Style.thousands(e.before) if e.before > 0 else "Win a fight for a place among the best scores", 18, Style.DIM.lightened(0.2), 0.0, 0, Style.plain())
		menus._draw_rows(Vector2(left, y + 96.0), 420.0, 48.0, 24)
	_draw_help()


func _draw_help() -> void:
	var foot := "{ok}  Go on" if _shown < _steps() or menus.screen == "tally" else "{choose}  Choose     {ok}  Pick"
	if menus.screen == "tally" and menus._can_watch():
		foot = "{more}  Watch the replay     " + foot
	menus.main.prompts.write(menus, Vector2(menus.size.x - 40, menus.size.y - 13), foot, 15, Style.DIM, 1.0)


func _draw_scores() -> void:
	var size: Vector2 = menus.size
	menus._shade(0.88)
	Style.write(menus, Vector2(size.x * 0.5, 62), "BEST TIMES" if _page == 1 else "BEST SCORES", 42, Style.GOLD, 0.5, 8)
	if _page == 1:
		menus.target_screens.draw_times(size.x * 0.5 - 540.0)
		menus._foot("{turn}  The Arcade and Survival          {back}  Back")
		return
	var roster: Array = menus.main.data.settings.roster
	var levels: Array = _solo().how.difficulties
	var left := size.x * 0.5 - 540.0
	var first := 342.0
	var wide := 158.0
	for k in levels.size():
		Style.write(menus, Vector2(left + first + k * wide, 126), levels[k].name.to_upper(), 20, Style.DIM.lightened(0.2), 0.5, 5)
	# Survival has a column of its own at the right end.
	var last := left + 990.0
	Style.write(menus, Vector2(left + first + (levels.size() - 1) * wide * 0.5, 102), "ARCADE", 22, Color.WHITE, 0.5, 5)
	Style.write(menus, Vector2(last, 102), "SURVIVAL", 22, Color.WHITE, 0.5, 5)
	Style.write(menus, Vector2(last, 126), "BEATEN", 20, Style.DIM.lightened(0.2), 0.5, 5)
	for i in roster.size():
		var y := 138.0 + i * 84.0
		draw_name(roster[i], i, left, y)
		for k in levels.size():
			var b: Dictionary = _solo().best_of(roster[i], levels[k].id)
			var x: float = left + first + k * wide
			if b.is_empty():
				Style.write(menus, Vector2(x, y + 46), "-", 24, Color(Style.DIM, 0.5), 0.5)
				continue
			Style.write(menus, Vector2(x, y + 41), Style.thousands(b.score), 26, Style.GOLD if b.all else Color.WHITE, 0.5, 5)
			if b.all:
				# One star for all of it, a second one without a single continue.
				for n in 2 if b.continues == 0 else 1:
					menus._draw_star(Vector2(x + (n * 22.0 - 11.0 if b.continues == 0 else 0.0), y + 59.0), 9.0, Style.GOLD)
			else:
				Style.write(menus, Vector2(x, y + 63), "%d of %d" % [b.won, _solo().how.fights.size()], 15, Style.DIM, 0.5, 0, Style.plain())
		menus.draw_rect(Rect2(left + 900, y + 10, 2, 56), Color(Style.DIM, 0.35))
		var held: Dictionary = _solo().survival_best.get(roster[i], {})
		if held.is_empty():
			Style.write(menus, Vector2(last, y + 46), "-", 24, Color(Style.DIM, 0.5), 0.5)
		else:
			Style.write(menus, Vector2(last, y + 41), str(held.beaten), 30, Style.GOLD if roster[i] == _solo().best_survivor() else Color.WHITE, 0.5, 5)
			Style.write(menus, Vector2(last, y + 63), "%d round%s" % [held.rounds, "" if held.rounds == 1 else "s"], 15, Style.DIM, 0.5, 0, Style.plain())
	menus._foot("One star: all the way through     Two stars: without a continue          {turn}  Break the Targets     {back}  Back")


## His row in the table.
func draw_name(id: String, i: int, left: float, y: float) -> void:
	Style.bar(menus, Rect2(left, y, 1070, 76), Color(0.10, 0.11, 0.19, 0.85 if i % 2 == 0 else 0.6))
	menus.draw_texture_rect(menus.main.portraits.still(id), Rect2(left + 14, y - 1, 78, 78), false)
	Style.write(menus, Vector2(left + 100, y + 47), menus.main.fighter_name(id).to_upper(), 23, Color.WHITE, 0.0, 5)
