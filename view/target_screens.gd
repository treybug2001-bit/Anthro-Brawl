extends RefCounted
## The screens of Break the Targets: which course, with the times to beat, and what a try was worth. view/menus.gd opens
## them, hands on what is pressed, and draws the rows. What a try is made of is in sim/course.gd, and the best times are in
## view/solo.gd.

const Style := preload("res://view/style.gd")
const Course := preload("res://sim/course.gd")

const METAL := {"gold": Color(1.0, 0.80, 0.26), "silver": Color(0.80, 0.85, 0.92), "bronze": Color(0.86, 0.53, 0.28), "": Color(0.30, 0.32, 0.42)}
const RED := Color(0.90, 0.17, 0.17)
const CREAM := Color(1.0, 0.96, 0.88)
## After a try, in seconds: the medal comes, and then what to do next. Before that nothing is picked by mistake.
const MEDAL_AT := 0.45
const ROWS_AT := 0.9

var menus
var _rung := false


func _init(owner_) -> void:
	menus = owner_


func _solo():
	return menus.main.solo


# --- Going from one to the next ---

func rows(screen: String) -> Array:
	var solo = _solo()
	match screen:
		"pause":
			return [
				{"text": "RESUME", "go": menus.resume},
				{"text": "START OVER", "go": func():
					menus.resume()
					menus.main.retry(), "hint": "It also works at any time while you play, with one button"},
				{"text": "ANOTHER COURSE", "go": to_courses},
				{"text": "OPTIONS", "go": menus.go_to.bind("options")},
				{"text": "CONTROLS", "go": menus.go_to.bind("controls")},
				{"text": "MAIN MENU", "go": menus.main.to_title},
			]
		"cleared":
			var e: Dictionary = solo.ending
			var out := [{"text": "ONCE MORE", "go": _again.bind(e.course)}]
			var next: int = solo.courses().find(e.course) + 1
			if next < solo.courses().size():
				out.append({"text": "NEXT COURSE", "go": _again.bind(solo.courses()[next], false)})
			out.append({"text": "ANOTHER COURSE", "go": to_courses})
			out.append({"text": "ANOTHER FIGHTER", "go": menus.pick_fighters.bind("targets")})
			out.append({"text": "MAIN MENU", "go": menus.main.to_title})
			return out
	return []


## Which one? The fighter is chosen already.
func to_courses() -> void:
	_solo().leave()
	menus.main.paused = false
	menus._from.course = "select"
	menus.open("course")


## The same fighter, here or somewhere else.
func _again(course: String, quick := true) -> void:
	var e: Dictionary = _solo().ending
	_solo().begin_course(course, e.fighter, e.color, quick)
	_go()


func _go() -> void:
	menus.close()
	menus.main.begin_fight()


## The last one is broken.
func after_course() -> void:
	_solo().finish(menus.main.world.versus)
	menus.open("cleared")


func open(which: String) -> void:
	var main = menus.main
	menus._row[which] = 0
	_rung = false
	if which == "course":
		main.show_stage(_solo().course)
		main.portraits.rest(1)
		return
	var e: Dictionary = _solo().ending
	main.portraits.rest(1)
	main.portraits.live(0, e.fighter, e.color)
	if e.record:
		main.portraits.show_off(0, main.portraits.WON)
		main.sounds.voices.show_off(e.fighter, "win")


## What the lists do not understand. Returns true if that was all.
func act(what: String) -> bool:
	if menus.screen == "cleared":
		return what == "back" or what == "ok" and menus._screen_age < ROWS_AT
	var all: Array = _solo().courses()
	match what:
		"left", "right":
			_solo().course = all[posmod(all.find(_solo().course) + (1 if what == "right" else -1), all.size())]
			menus.main.show_stage(_solo().course)
			menus._sound("move")
		"ok":
			menus._sound("pick")
			_solo().begin_course(_solo().course, menus.picks[0].id, menus.worn()[0])
			_go()
		"back":
			menus._sound("back")
			menus.main.to_title()
			menus.pick_fighters("targets")
	return true


## A click on a card chooses it, and one on the chosen card begins.
func _click(course: String) -> void:
	if course == _solo().course:
		act("ok")
		return
	_solo().course = course
	menus.main.show_stage(course)
	menus._sound("move")


func age(seconds: float) -> void:
	if menus.screen == "cleared" and not _rung and seconds >= MEDAL_AT:
		_rung = true
		menus._sound("pick" if _solo().ending.medal != "" else "move")


func can_watch() -> bool:
	return menus.screen == "cleared" and menus.main.mode == "versus" and menus._can_watch()


# --- Drawing ---

func draw(screen: String, seconds: float) -> void:
	if screen == "course":
		_draw_courses()
	else:
		_draw_end(seconds)


## A target as an icon. left: how much of it is still there, 1 or 0.
static func bullseye(on: CanvasItem, at: Vector2, r: float, whole := true, alpha := 1.0) -> void:
	on.draw_circle(at, r * 1.16, Color(0.04, 0.03, 0.06, 0.85 * alpha), true, -1.0, true)
	if not whole:
		on.draw_circle(at, r * 0.92, Color(1, 1, 1, 0.20 * alpha), false, 2.0, true)
		return
	for n in 4:
		on.draw_circle(at, r * (1.0 - n * 0.25), Color(RED if n % 2 == 0 else CREAM, alpha), true, -1.0, true)


## A medal on its ribbon, r is half as wide as the medal itself.
static func medal(on: CanvasItem, at: Vector2, r: float, which: String) -> void:
	var metal: Color = METAL[which]
	if which != "":
		for side in [-1.0, 1.0]:
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(side * r * 0.10, -r * 0.5), at + Vector2(side * r * 0.62, -r * 2.0), at + Vector2(side * r * 1.16, -r * 1.86), at + Vector2(side * r * 0.72, -r * 0.3)]), RED if side < 0.0 else Color(0.20, 0.36, 0.80))
	on.draw_circle(at, r * 1.08, Color(0.04, 0.03, 0.06), true, -1.0, true)
	on.draw_circle(at, r, metal, true, -1.0, true)
	on.draw_circle(at, r * 0.78, metal.darkened(0.28), true, -1.0, true)
	on.draw_circle(at, r * 0.72, metal.lerp(Color.WHITE, 0.12 if which != "" else 0.0), true, -1.0, true)
	if which != "":
		var points := PackedVector2Array()
		for i in 10:
			points.append(at + Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * r * (0.56 if i % 2 == 0 else 0.24))
		on.draw_colored_polygon(points, metal.darkened(0.42))


## In the fighter select, on both sides of him.
func draw_choice() -> void:
	var size: Vector2 = menus.size
	var solo = _solo()
	var id: String = menus.picks[0].id
	Style.write(menus, Vector2(size.x * 0.5, 82), "Ten targets, one fighter, and the clock", 15, Style.DIM, 0.5, 0, Style.plain())
	var left := size.x * 0.5 - 588.0
	Style.write(menus, Vector2(left, 150), "HOW IT WORKS", 24, Style.DIM, 0.0, 5)
	var y := 184.0
	for text in ["Break all ten targets as fast as you can. The clock starts at GO.", "Any attack breaks a target, and so does whatever you throw.", "If you fall, you come back at the start, and the clock runs on.", "Everybody has his own times to beat, for gold, silver and bronze."]:
		menus.draw_circle(Vector2(left + 8, y - 6), 4.0, Style.GOLD)
		for line in menus._in_lines(text, 18, 290.0):
			Style.write(menus, Vector2(left + 24, y), line, 18, Color.WHITE, 0.0, 4, Style.plain())
			y += 24.0
		y += 10.0
	left = size.x * 0.5 + 290.0
	Style.write(menus, Vector2(left, 150), "BEST TIMES", 24, Style.DIM, 0.0, 5)
	for i in solo.courses().size():
		var course: String = solo.courses()[i]
		var best: int = solo.best_time(id, course)
		var top: float = 168.0 + i * 76.0
		Style.bar(menus, Rect2(left - 6, top, 300, 66), Color(0.10, 0.11, 0.19, 0.82))
		Style.write(menus, Vector2(left + 18, top + 26), menus._card_of(course).name.to_upper(), 20, Color.WHITE, 0.0, 4)
		Style.write(menus, Vector2(left + 18, top + 52), Course.time_text(best) if best > 0 else "No time yet", 22 if best > 0 else 17, Style.GOLD if best > 0 else Style.DIM, 0.0, 4, Style.heavy() if best > 0 else Style.plain())
		medal(menus, Vector2(left + 256, top + 39), 15.0, Course.medal_of(solo.targets, course, id, best) if best > 0 else "")


func _draw_courses() -> void:
	var size: Vector2 = menus.size
	var main = menus.main
	var solo = _solo()
	var fighter: String = menus.picks[0].id
	var dark := Color(0.02, 0.02, 0.06, 0.90)
	var none := Color(dark, 0.0)
	menus.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 130), Vector2(0, 130)]), PackedColorArray([dark, dark, none, none]))
	menus.draw_polygon(PackedVector2Array([Vector2(0, size.y - 350), Vector2(size.x, size.y - 350), size, Vector2(0, size.y)]), PackedColorArray([none, none, dark, dark]))
	Style.write(menus, Vector2(size.x * 0.5, 54), "CHOOSE THE COURSE", 38, Style.GOLD, 0.5, 6)
	Style.write(menus, Vector2(size.x * 0.5, 84), main.fighter_name(fighter).to_upper(), 20, menus.color_of(0), 0.5, 5)
	var all: Array = solo.courses()
	var chosen := menus._card_of(solo.course) as Dictionary
	Style.write(menus, Vector2(size.x * 0.5, size.y - 272), chosen.name.to_upper(), 50, Color.WHITE, 0.5, 9)
	Style.write(menus, Vector2(size.x * 0.5, size.y - 244), chosen.about, 17, Style.DIM.lightened(0.3), 0.5, 5, Style.plain())
	var card := Vector2(236.0, 236.0 * 9.0 / 16.0)
	for i in all.size():
		var on: bool = all[i] == solo.course
		var info: Dictionary = menus._card_of(all[i])
		var middle := Vector2(size.x * 0.5 + (i - (all.size() - 1) * 0.5) * 262.0, size.y - 147.0)
		var r := Rect2(middle - card * 0.5, card).grow(6.0 if on else 0.0)
		menus.draw_rect(r.grow(3.0), Color(0.05, 0.05, 0.10, 0.95))
		menus.draw_texture_rect(info.picture, r, false, Color.WHITE if on else Color(0.58, 0.58, 0.66))
		if on:
			menus.draw_rect(r.grow(3.0), Style.GOLD.lerp(Color.WHITE, 0.25 + 0.25 * sin(menus._age * 6.0)), false, 3.0)
		Style.write(menus, r.position + Vector2(10, 24), solo.targets.levels[all[i]].to_upper(), 18, [Style.GOOD, Style.GOLD, Style.HOT][mini(i, 2)], 0.0, 6)
		var best: int = solo.best_time(fighter, all[i])
		if best > 0:
			medal(menus, r.end - Vector2(28, 26), 14.0, Course.medal_of(solo.targets, all[i], fighter, best))
			Style.write(menus, Vector2(r.position.x + 10, r.end.y - 11), Course.time_text(best), 22, Color.WHITE, 0.0, 7)
		Style.write(menus, Vector2(middle.x, size.y - 51.0), info.name.to_upper(), 17, Style.GOLD if on else Style.DIM, 0.5, 5)
		menus.pointer.spot(r.grow_individual(4.0, 4.0, 4.0, 28.0), _click.bind(all[i]))

	# What there is to win here, on the right, and on the left what there is already.
	var box := Rect2(size.x - 232, size.y - 232, 206, 168)
	_plate(box, "TIMES TO BEAT")
	for n in 3:
		var which: String = ["gold", "silver", "bronze"][n]
		medal(menus, box.position + Vector2(36, 62 + n * 41), 11.0, which)
		Style.write(menus, box.position + Vector2(192, 69 + n * 41), Course.time_text(Course.time_for(solo.targets, solo.course, fighter, which)), 23, METAL[which].lightened(0.2), 1.0, 5)
	box.position.x = 26.0
	_plate(box, "YOUR BEST")
	var mine: int = solo.best_time(fighter, solo.course)
	Style.write(menus, box.position + Vector2(18, 70), Course.time_text(mine) if mine > 0 else "No time yet", 30 if mine > 0 else 21, Color.WHITE if mine > 0 else Style.DIM, 0.0, 5)
	var top: String = solo.fastest(solo.course)
	if top != "":
		Style.write(menus, box.position + Vector2(18, 102), "BEST OF ALL", 15, Style.DIM, 0.0, 4)
		menus.draw_texture_rect(main.portraits.still(top), Rect2(box.position + Vector2(10, 104), Vector2(54, 54)), false)
		Style.write(menus, box.position + Vector2(68, 139), Course.time_text(solo.best_time(top, solo.course)), 20, Style.GOLD, 0.0, 4)
	menus._foot("{turn}  Choose     {ok}  Start     {back}  Another fighter")


func _plate(r: Rect2, title: String) -> void:
	Style.bar(menus, r, Color(Style.DARK, 0.80), 10.0)
	Style.write(menus, r.position + Vector2(18, 28), title, 17, Style.DIM.lightened(0.2), 0.0, 4)


func _draw_end(seconds: float) -> void:
	var main = menus.main
	var solo = _solo()
	var e: Dictionary = solo.ending
	var left: float = menus.run_screens.draw_hero([{"id": e.fighter, "color": e.color}], Style.PLAYER[0], e.record)
	Style.write(menus, Vector2(left, 82), "BREAK THE TARGETS, %s" % main.fighter_name(e.fighter).to_upper(), 26, Style.DIM.lightened(0.2), 0.0, 5)
	Style.write(menus, Vector2(left, 136), menus._card_of(e.course).name.to_upper(), 54, Color.WHITE, 0.0, 10)
	Style.write(menus, Vector2(left + 2, 226), Course.time_text(e.frames), 84, Style.GOLD, 0.0, 12)
	if seconds >= MEDAL_AT:
		var t := minf((seconds - MEDAL_AT) / 0.22, 1.0)
		medal(menus, Vector2(left + 470, 196), 42.0 * (1.0 + 0.9 * pow(1.0 - t, 2.0)), e.medal)
		Style.write(menus, Vector2(left + 470, 272), e.medal.to_upper() if e.medal != "" else "NO MEDAL YET", 24 if e.medal != "" else 18, METAL[e.medal] if e.medal != "" else Style.DIM, 0.5, 6)
	if e.record:
		Style.write(menus, Vector2(left + 4, 272), "NEW BEST TIME" if e.before > 0 else "YOUR FIRST TIME HERE", 28, Style.GOOD.lerp(Color.WHITE, 0.5 + 0.5 * sin(menus._age * 6.0)), 0.0, 7)
	var lines := []
	if e.before > 0:
		lines.append(["Faster than before by" if e.record else "Your best", "%.2f seconds" % ((e.before - e.frames) / 60.0) if e.record else Course.time_text(e.before)])
	var better: int = Course.MEDALS.find(e.medal) + 1
	if better < Course.MEDALS.size():
		lines.append(["For %s" % Course.MEDALS[better], Course.time_text(Course.time_for(solo.targets, e.course, e.fighter, Course.MEDALS[better]))])
	else:
		lines.append(["Nothing is left to win here but", "your own time"])
	lines.append(["Falls", str(e.falls)])
	for n in lines.size():
		menus.run_screens.draw_line(left, 318.0 + n * 38.0, n, lines[n][0], "", "")
		Style.write(menus, Vector2(left + 576, 319.0 + n * 38.0), lines[n][1], 21, Color.WHITE, 1.0)
	if seconds >= ROWS_AT:
		menus._draw_rows(Vector2(left, 318.0 + lines.size() * 38.0), 420.0, 46.0, 23)
	var foot := "{choose}  Choose     {ok}  Pick"
	if can_watch():
		foot = "{more}  Watch the replay     " + foot
	main.prompts.write(menus, Vector2(menus.size.x - 40, menus.size.y - 13), foot, 15, Style.DIM, 1.0)


## The second page of the best scores.
func draw_times(left: float) -> void:
	var main = menus.main
	var solo = _solo()
	var roster: Array = main.data.settings.roster
	var all: Array = solo.courses()
	for k in all.size():
		Style.write(menus, Vector2(left + 430 + k * 240, 102), menus._card_of(all[k]).name.to_upper(), 22, Color.WHITE, 0.5, 5)
		Style.write(menus, Vector2(left + 430 + k * 240, 126), solo.targets.levels[all[k]].to_upper(), 18, Style.DIM.lightened(0.2), 0.5, 5)
	for i in roster.size():
		var y: float = 138.0 + i * 84.0
		menus.run_screens.draw_name(roster[i], i, left, y)
		for k in all.size():
			var best: int = solo.best_time(roster[i], all[k])
			var x: float = left + 430 + k * 240
			if best == 0:
				Style.write(menus, Vector2(x, y + 46), "-", 24, Color(Style.DIM, 0.5), 0.5)
				continue
			medal(menus, Vector2(x - 76, y + 46), 14.0, Course.medal_of(solo.targets, all[k], roster[i], best))
			Style.write(menus, Vector2(x + 14, y + 47), Course.time_text(best), 27, Style.GOLD if solo.fastest(all[k]) == roster[i] else Color.WHITE, 0.5, 5)
