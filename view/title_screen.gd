extends RefCounted
## The main menu, and how the game opens: the logo lands on the screen, piece by piece, and waits for any button. The rows
## are few and large, and the picture on the right goes with the chosen one, see view/title_scene.gd. The lists one step
## further in, for the solo modes, online play and training, stand in front of the same picture.
## view/menus.gd opens it and hands on what is pressed.

const Style := preload("res://view/style.gd")
const TitleScene := preload("res://view/title_scene.gd")
const LOGO := preload("res://view/logo/logo.png")
const ANTHRO := preload("res://view/logo/anthro.png")
const BRAWL := preload("res://view/logo/brawl.png")
const CLAWS := preload("res://view/logo/claws.png")

## The colour behind the fighters of each picture.
const TINTS := {"versus": Color(0.72, 0.16, 0.12), "solo": Color(0.40, 0.16, 0.56), "online": Color(0.10, 0.30, 0.62), "training": Color(0.08, 0.42, 0.34), "arcade": Color(0.66, 0.40, 0.06), "survival": Color(0.66, 0.40, 0.06)}
const INK := Color(0.07, 0.06, 0.10)
const PLATE := Color(0.10, 0.11, 0.19)

## Where everything is.
const LEFT := 64.0
const LOGO_AT := Rect2(42.0, 6.0, 352.0, 198.0)
const ROWS_AT := 212.0
## A big row, and the same one when it is chosen.
const BIG := Vector2(400.0, 66.0)
const CHOSEN := Vector2(470.0, 96.0)
const GAP := 10.0
const KEPT := Vector2(440.0, 46.0)
const KEPT_CHOSEN := 74.0
const SMALL := Vector2(126.0, 38.0)
## A row grows this fast.
const GROWS := 15.0

# The opening, in seconds from the start: when each word lands, when the claws go through, and when it asks for a button.
const FIRST_WORD := 0.55
const SECOND_WORD := 1.00
const TEARS := 1.62
const ASKS := 2.35
## A word falls for this long.
const FALLS := 0.14
## From the middle to its place in the menu.
const MOVES := 0.34
## Where the logo lands.
const OPEN_WIDE := 860.0

var menus
var scene
## The text of the row that was chosen last, as there is not always the same number of them.
var _stood_on := "VERSUS"
## The picture the small rows leave as it is.
var _last_scene := "versus"
var _grow := {}
var _tint: Color = TINTS.versus
## 1 as the picture changes, and then quickly back to 0.
var _pulse := 0.0
## How far the picture has come in, 0 to 1.
var _in := 0.0
## Seconds since the opening began and since somebody pressed something, and how many of its sounds have been heard.
var _open_age := 0.0
var _since_press := 9.0
var _heard := 0


func _init(owner_) -> void:
	menus = owner_


func ready() -> void:
	scene = TitleScene.new()
	scene.main = menus.main
	menus.add_child(scene)


# --- The rows ---

## line: "kept" for runs that wait, "big" or "small". Those of a kind stand side by side, but for the big ones.
func rows() -> Array:
	var main = menus.main
	var out := []
	if main.solo.has_kept():
		out.append({"text": "GO ON WITH THE ARCADE", "go": menus.run_screens.go_on, "hint": menus.run_screens.kept_text(), "line": "kept", "scene": "arcade"})
	if main.solo.survival_kept:
		out.append({"text": "GO ON WITH SURVIVAL", "go": menus.survival_screens.go_on, "hint": menus.survival_screens.kept_text(), "line": "kept", "scene": "survival"})
	return out + [
		{"text": "VERSUS", "go": menus.pick_fighters.bind("versus"), "hint": "Two to four fighters, friends or the computer", "line": "big", "scene": "versus"},
		{"text": "SOLO", "go": menus.go_to.bind("solo"), "hint": "Arcade, Survival and Break the Targets", "line": "big", "scene": "solo"},
		{"text": "ONLINE", "go": func():
			main.online.note = ""
			menus.go_to("online"), "hint": "Up to three friends far away, with a code", "line": "big", "scene": "online"},
		{"text": "TRAINING", "go": menus.go_to.bind("training"), "hint": "%s lessons, or a dummy and every number" % _in_words(main.book.order.size()), "line": "big", "scene": "training"},
		{"text": "REPLAYS", "go": menus.go_to.bind("replays"), "hint": "Your last matches, also those online", "line": "small"},
		{"text": "OPTIONS", "go": menus.go_to.bind("options"), "hint": "Controls, sound, picture and rumble", "line": "small"},
		{"text": "QUIT", "go": func(): main.get_tree().quit(), "hint": "Back to the desktop", "line": "small"},
	]


static func _in_words(n: int) -> String:
	return ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten"][n] if n <= 10 else str(n)


## The rows by where they stand: [[0], [1], [2], [3], [4, 5, 6]]
func _lines(all: Array) -> Array:
	var out := []
	for i in all.size():
		if i > 0 and all[i].line != "big" and all[i].line == all[i - 1].line:
			out[-1].append(i)
		else:
			out.append([i])
	return out


func chosen() -> int:
	return clampi(menus._row.get("title", 0), 0, rows().size() - 1)


## Back where he was, by name.
func open() -> void:
	var at: int = rows().find_custom(func(r): return r.text == _stood_on)
	menus._row.title = at if at >= 0 else rows().find_custom(func(r): return r.text == "VERSUS")


func leave() -> void:
	_stood_on = rows()[chosen()].text


## Returns true if that was all. The rest is as in every list.
func act(what: String) -> bool:
	if not what in ["up", "down", "left", "right"]:
		return false
	var lines := _lines(rows())
	var at := chosen()
	var line := lines.find_custom(func(l): return at in l)
	if what in ["up", "down"]:
		menus._row.title = lines[posmod(line + (1 if what == "down" else -1), lines.size())][0]
	elif lines[line].size() > 1:
		menus._row.title = lines[line][posmod(lines[line].find(at) + (1 if what == "right" else -1), lines[line].size())]
	else:
		return true
	menus._sound("move")
	return true


# --- The opening ---

## Anything at all has been pressed. From now on the icons are those of what he holds.
func press(who: int) -> void:
	menus.main.devices.last_source = who
	_since_press = 0.0
	menus._sound("pick")
	menus.main.sounds.play("hit_medium", -5.0)
	menus.open("title")


func begin_opening() -> void:
	_open_age = 0.0
	_heard = 0


## The sound of each blow, as it lands.
func _hear() -> void:
	var main = menus.main
	var blows := [[FIRST_WORD, "hit_heavy", 0.0], [SECOND_WORD, "hit_launch", 0.0], [TEARS, "hit_slash", 1.0], [TEARS + 0.03, "hit_final", -2.0]]
	while _heard < blows.size() and _open_age >= blows[_heard][0]:
		main.sounds.play(blows[_heard][1], blows[_heard][2])
		_heard += 1


# --- Every picture ---

## Which fighters go with this menu.
func scene_for(screen: String) -> String:
	match screen:
		"title":
			var row: Dictionary = rows()[chosen()]
			_last_scene = row.get("scene", _last_scene)
			# The run may have ended since.
			return _last_scene if scene.cast_of(_last_scene) else "versus"
		"solo":
			var at: int = menus._row.get("solo", 0)
			var text: String = menus.rows()[clampi(at, 0, menus.rows().size() - 1)].text
			return {"GO ON WITH THE ARCADE": "arcade", "GO ON WITH SURVIVAL": "survival"}.get(text, "solo")
		"online":
			return "online"
		"training", "lessons":
			return "training"
	return ""


func age(delta: float) -> void:
	_since_press += delta
	if menus.screen == "opening":
		# The first pictures of the game may take a while.
		_open_age += minf(delta, 0.05)
		_hear()
		scene.show("")
		return
	var wanted := scene_for(menus.screen)
	if wanted != scene.wanted:
		_pulse = 1.0
		scene.show(wanted)
	if wanted == "":
		_in = 0.0
		return
	_in = move_toward(_in, 1.0, delta / 0.22)
	_pulse = move_toward(_pulse, 0.0, delta / 0.30)
	_tint = _tint.lerp(TINTS[wanted], 1.0 - exp(-11.0 * delta))
	var pixels: float = menus.get_viewport().get_final_transform().get_scale().y
	scene.age(delta, menus.size.x, menus.size.y, pixels)
	if menus.screen == "title":
		var all := rows()
		for i in all.size():
			var goal := 1.0 if i == chosen() else 0.0
			_grow[all[i].text] = goal if _since_press < delta else move_toward(lerpf(_grow.get(all[i].text, 0.0), goal, 1.0 - exp(-GROWS * delta)), goal, delta)


# --- Drawing ---

## The leaning field on the right with the fighters of this menu, and the dark side for the words.
func draw_back() -> void:
	var size: Vector2 = menus.size
	var come := 1.0 - pow(1.0 - _in, 3.0)
	var shift := (1.0 - come) * size.x * 0.6 - _pulse * _pulse * 34.0
	var a := Vector2(size.x * 0.60 + shift, 0.0)
	var b := Vector2(size.x * 0.47 + shift, size.y)
	var right := maxf(size.x, a.x + 1.0)
	menus.draw_polygon(PackedVector2Array([a, Vector2(right, 0), Vector2(right, size.y), b]),
		PackedColorArray([Color(_tint.lightened(_pulse * 0.25), 0.62), Color(_tint.darkened(0.25), 0.50), Color(_tint.darkened(0.55), 0.92), Color(_tint.darkened(0.45), 0.92)]))
	for n in 3:
		var off := Vector2(20.0 + n * 16.0 + _pulse * (30.0 + n * 26.0), 0.0)
		menus.draw_line(a + off, b + off, Color(1, 1, 1, 0.16 - n * 0.045 + _pulse * 0.20), 5.0 - n, true)
	menus.draw_line(a, b, Style.GOLD.lerp(Color.WHITE, _pulse), 5.0 + 5.0 * _pulse, true)
	var dark := Color(0.03, 0.03, 0.08, 0.84)
	menus.draw_polygon(PackedVector2Array([Vector2.ZERO, a, b, Vector2(0, size.y)]), PackedColorArray([dark, Color(dark, 0.12), Color(dark, 0.12), dark]))
	if not scene.is_on():
		return
	var left: float = size.x * scene.LEFT
	var box := Rect2(left, 0.0, size.x - left, size.y)
	for foot in scene.feet():
		menus.draw_set_transform(box.position + foot[0] * box.size, 0.0, Vector2(1.0, 0.13))
		menus.draw_circle(Vector2.ZERO, foot[1] * box.size.x, Color(0, 0, 0, 0.45), true, -1.0, true)
	menus.draw_set_transform(Vector2.ZERO)
	menus.draw_texture_rect(scene.picture(), box, false)
	if scene.wanted == "training":
		_draw_blow(box)
	elif scene.wanted == "online":
		var t: float = scene.shown("online")
		if t > 0.0:
			Style.write(menus, Vector2(size.x * 0.775, size.y * 0.22), "VS", int(92.0 * (1.0 + 0.8 * pow(1.0 - t, 2.0))), Color(Style.GOLD, t), 0.5, 14)


## The numbers of what Halvard shows, as it lands.
func _draw_blow(box: Rect2) -> void:
	var t: float = scene.since_blow
	if t < 0.0 or scene.shown("training") < 0.6:
		return
	var b: Dictionary = scene.blow
	var out := clampf((1.95 - t) * 5.0, 0.0, 1.0)
	var pop := 1.0 + 0.7 * pow(clampf(1.0 - t / 0.16, 0.0, 1.0), 2.0)
	var at := Vector2(menus.size.x * 0.74, 128.0)
	Style.write(menus, at + Vector2(0, 10.0 * (pop - 1.0)), "%d%%" % b.damage, int(78.0 * pop), Color(Color.WHITE.lerp(Style.HOT, clampf(1.0 - t / 0.3, 0.0, 1.0)), out), 0.5, 12)
	Style.write(menus, at + Vector2(0, 32), "%s     Launch %d" % [b.name, b.launch], 18, Color(Style.GOLD, out * clampf(t / 0.12, 0.0, 1.0)), 0.5, 5, Style.bold())
	spark(box.position + scene.contact() * box.size, t, b.hold, 62.0, Color(0.52, 0.16, 1.0), 0.0)


## The star of a blow that lands: it stands for as long as the blow holds, and then flies apart.
func spark(at: Vector2, t: float, hold: float, big: float, tint: Color, way: float) -> void:
	var gone := clampf((t - hold) / 0.14, 0.0, 1.0)
	if gone >= 1.0 or t < 0.0:
		return
	var grown := 0.72 + 0.28 * clampf(t / 0.05, 0.0, 1.0)
	for layer in 3:
		var col: Color = [Style.DARK, tint, Color(1.0, 0.97, 0.86)][layer]
		for n in 11:
			var turn := way + TAU * n / 11.0 + sin(n * 12.9) * 0.16
			var out := Vector2.from_angle(turn)
			var far: float = big * grown * (1.0 + 0.55 * absf(sin(n * 7.3))) * [1.10, 1.0, 0.62][layer]
			var near := big * (0.10 + gone * 1.25)
			far += gone * big * 1.1
			if far <= near:
				continue
			var thick: float = big * [0.19, 0.13, 0.065][layer] * (1.0 - gone)
			var side := out.orthogonal() * thick
			menus.draw_colored_polygon(PackedVector2Array([at + out * near - side * 0.5, at + out * lerpf(near, far, 0.35) - side, at + out * far, at + out * lerpf(near, far, 0.35) + side, at + out * near + side * 0.5]), col)


func draw() -> void:
	draw_back()
	var size: Vector2 = menus.size
	var moved := 1.0 - pow(1.0 - clampf(_since_press / MOVES, 0.0, 1.0), 3.0)
	_draw_rows()
	var opened := _open_rect()
	_draw_logo(LOGO, Rect2(opened.position.lerp(LOGO_AT.position, moved), opened.size.lerp(LOGO_AT.size, moved)))
	if _since_press < 0.25:
		menus.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.55 * pow(1.0 - _since_press / 0.25, 2.0)))
	menus._foot("")
	var row: Dictionary = rows()[chosen()]
	var foot := "{choose}  Choose     {ok}  Pick"
	menus.main.prompts.write(menus, Vector2(LEFT, size.y - 13), foot, 15, Style.DIM)
	if row.line == "small":
		Style.write(menus, Vector2(LEFT + menus.main.prompts.width(foot, 15) + 30.0, size.y - 13), row.hint, 15, Color.WHITE, 0.0, 0, Style.plain())
	# To play online, both need the same one.
	Style.write(menus, Vector2(size.x - 30, size.y - 13), "Version " + menus.main.online.game_version(), 14, Style.DIM, 1.0, 0, Style.plain())


func _draw_logo(what: Texture2D, r: Rect2, col := Color.WHITE) -> void:
	menus.draw_texture_rect(what, r, false, col)


func _draw_rows() -> void:
	var all := rows()
	var lines := _lines(all)
	var y := ROWS_AT
	for n in lines.size():
		var out := clampf(menus._screen_age * 7.0 - n * 0.35, 0.0, 1.0)
		out = 1.0 - pow(1.0 - out, 2.0)
		var x := LEFT - (1.0 - out) * 90.0
		var first: Dictionary = all[lines[n][0]]
		var high := 0.0
		if first.line == "small":
			y += 6.0
		for i in lines[n]:
			var g: float = _grow.get(all[i].text, 1.0 if i == chosen() else 0.0)
			var r := Rect2(x, y, 0, 0)
			match first.line:
				"kept":
					r.size = Vector2(KEPT.x if lines[n].size() == 1 else (KEPT.x - 24.0) * 0.5, lerpf(KEPT.y, KEPT_CHOSEN, g))
					_draw_kept(r, all[i], g, out, lines[n].size() == 1)
				"big":
					r = Rect2(Vector2(x + 12.0 * g, y), BIG.lerp(CHOSEN, g))
					_draw_big(r, all[i], g, out)
				"small":
					r.size = SMALL
					_draw_small(r.grow(3.0 * g), all[i], g, out)
			menus.note_row(i, r)
			high = maxf(high, r.size.y)
			x += r.size.x + (24.0 if first.line == "kept" else 11.0)
		y += high + (12.0 if first.line == "kept" else GAP)


func _draw_big(r: Rect2, row: Dictionary, g: float, out: float) -> void:
	if g > 0.02:
		Style.bar(menus, Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.45 * g * out), 20.0)
	Style.bar(menus, r, Color(PLATE.lerp(Style.GOLD, g), lerpf(0.88, 0.98, g) * out), lerpf(14.0, 20.0, g))
	Style.write(menus, r.position + Vector2(30, lerpf(45.0, 55.0, g)), row.text, roundi(lerpf(34.0, 44.0, g)), Color(Color.WHITE.lerp(INK, g), out))
	if g > 0.5:
		Style.write(menus, r.position + Vector2(26, 81), row.hint, 17, Color(0.16, 0.13, 0.12, (g - 0.5) * 2.0 * out), 0.0, 0, Style.bold())


func _draw_small(r: Rect2, row: Dictionary, g: float, out: float) -> void:
	Style.bar(menus, r, Color(PLATE.lerp(Style.GOLD, g), lerpf(0.88, 0.98, g) * out), 9.0)
	Style.write(menus, Vector2(r.get_center().x + 4, r.get_center().y + 8), row.text, 22 if g > 0.5 else 21, Color(Color(0.86, 0.88, 0.94).lerp(INK, g), out), 0.5)


## A run that waits: who it is, and how far he has come.
func _draw_kept(r: Rect2, row: Dictionary, g: float, out: float, alone: bool) -> void:
	var main = menus.main
	var arcade: bool = row.scene == "arcade"
	var s: Dictionary = main.solo.kept if arcade else main.solo.survival_kept
	if g > 0.02:
		Style.bar(menus, Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.45 * g * out))
	Style.bar(menus, r, Color(PLATE.lerp(Style.GOLD, g), lerpf(0.92, 0.98, g) * out))
	Style.frame(menus, r, Color(Style.GOLD.lerp(Color.WHITE, g * (0.5 + 0.5 * sin(menus._age * 5.0))), out), 2.0)
	var ink := Color(Color.WHITE.lerp(INK, g), out)
	var accent := Color(Style.GOLD.lerp(INK, g), out)
	var face := 52.0 if alone else 46.0
	menus.draw_texture_rect(main.portraits.head(0 if arcade else 1, s.fighter, s.color), Rect2(r.position + Vector2(12, 40.0 - face), Vector2(face, face)), false, Color(1, 1, 1, out))
	var x := r.position.x + (70.0 if alone else 64.0)
	var y := r.position.y + 31.0
	if alone:
		Style.write(menus, Vector2(x, y), "GO ON", 22, accent)
		x += Style.width("GO ON", 22) + 14.0
	Style.write(menus, Vector2(x, y), "ARCADE" if arcade else "SURVIVAL", 22 if alone else 18, ink)
	if not alone:
		Style.write(menus, Vector2(r.end.x - 8, y), "%d / %d" % [s.fight + 1, main.solo.how.fights.size()] if arcade else str(s.round + 1), 19, accent, 1.0)
	elif arcade:
		var many: int = main.solo.how.fights.size()
		for n in many:
			var at := Vector2(r.end.x - 20.0 - (many - 1 - n) * 24.0, r.position.y + 23.0)
			menus.draw_circle(at, 7.5, Color(Style.GOLD.lerp(INK, g) if n < s.fight else Color(0.25, 0.27, 0.38).lerp(Color(0.80, 0.62, 0.22), g), out), true, -1.0, true)
			if n == s.fight:
				menus.draw_arc(at, 9.5, 0, TAU, 24, Color(Color.WHITE.lerp(INK, g), out), 2.5, true)
	else:
		Style.write(menus, Vector2(r.end.x - 14, y), "ROUND %d" % (s.round + 1), 22, accent, 1.0)
	if g > 0.5:
		var text: String = row.hint if alone else main.fighter_name(s.fighter)
		Style.write(menus, Vector2(r.position.x + (22 if alone else 18), r.position.y + 63), text, 16, Color(0.16, 0.13, 0.12, (g - 0.5) * 2.0 * out), 0.0, 0, Style.bold())


# --- The lists one step further in ---

## The logo stays, and the rows stand below it. Without much room, it gives way.
func draw_list(title: String, step := 47.0) -> void:
	draw_back()
	var all: Array = menus.rows()
	var with_logo := all.size() <= 7
	var top := 276.0 if with_logo else 108.0
	if with_logo:
		_draw_logo(LOGO, LOGO_AT)
	Style.write(menus, Vector2(LEFT, top - 20), title, 46 if with_logo else 52, Style.GOLD, 0.0, 8)
	menus._draw_rows(Vector2(LEFT, top), 500.0, step, 23)
	var hint: String = all[clampi(menus._row.get(menus.screen, 0), 0, all.size() - 1)].get("hint", "")
	var y := top + all.size() * step + 18.0
	for line in menus._in_lines(hint, 16, 510.0):
		Style.write(menus, Vector2(LEFT + 4, y), line, 16, Color.WHITE, 0.0, 4, Style.plain())
		y += 21.0


# --- Drawing the opening ---

func _open_rect() -> Rect2:
	var wide := minf(OPEN_WIDE, menus.size.x * 0.72)
	var high := wide * LOGO.get_height() / LOGO.get_width()
	return Rect2((menus.size.x - wide) * 0.5, menus.size.y * 0.44 - high * 0.5, wide, high)


func draw_opening() -> void:
	var size: Vector2 = menus.size
	var t := _open_age
	menus._shade(1.0 if t < 0.08 else lerpf(0.94, 0.58, clampf((t - FIRST_WORD) / 1.2, 0.0, 1.0)))
	# Every blow shakes the picture.
	var shake := Vector2.ZERO
	for blow in [[FIRST_WORD, 9.0], [SECOND_WORD, 14.0], [TEARS, 20.0]]:
		var since: float = t - blow[0]
		if since >= 0.0 and since < 0.35:
			shake += Vector2(sin(since * 97.0), cos(since * 83.0)) * blow[1] * pow(1.0 - since / 0.35, 2.0)
	var r := _open_rect()
	r.position += shake
	if t < TEARS + 0.05:
		_drop(ANTHRO, r, t - FIRST_WORD, Vector2(0.5, 0.28))
		_drop(BRAWL, r, t - SECOND_WORD, Vector2(0.5, 0.68))
	else:
		_draw_logo(LOGO, r.grow(10.0 * pow(clampf(1.0 - (t - TEARS) / 0.25, 0.0, 1.0), 2.0)))
	if t >= TEARS:
		_draw_logo(CLAWS, r, Color(1.0, 1.0, 0.92, clampf(1.0 - (t - TEARS) / 0.26, 0.0, 1.0)))
	_fly(r, t - FIRST_WORD, Vector2(0.5, 0.44), 24, 1)
	_fly(r, t - SECOND_WORD, Vector2(0.5, 0.86), 34, 2)
	_fly(r, t - TEARS, Vector2(0.53, 0.50), 60, 3)
	for blow in [[FIRST_WORD, 0.20], [SECOND_WORD, 0.34], [TEARS, 0.62]]:
		var since: float = t - blow[0]
		if since >= 0.0 and since < 0.20:
			menus.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.88, blow[1] * pow(1.0 - since / 0.20, 2.0)))
	if t >= ASKS:
		var beat := 0.62 + 0.38 * cos((t - ASKS) * 4.6)
		Style.write(menus, Vector2(size.x * 0.5, size.y * 0.90), "PRESS ANY BUTTON", 34, Color(Color.WHITE, beat), 0.5, 7)


## A word falls onto the screen from above it, and lands at zero seconds.
func _drop(what: Texture2D, r: Rect2, since: float, middle: Vector2) -> void:
	if since < -FALLS:
		return
	var t := clampf(1.0 + since / FALLS, 0.0, 1.0)
	var big := lerpf(3.4, 1.0, t * t)
	if since > 0.0:
		# It gives a little as it lands.
		big = 1.0 - 0.055 * sin(minf(since / 0.16, 1.0) * PI)
	var at := r.position + r.size * middle
	_draw_logo(what, Rect2(at + (r.position - at) * big, r.size * big), Color(1, 1, 1, t))


## Sparks from where it landed.
func _fly(r: Rect2, since: float, from: Vector2, many: int, number: int) -> void:
	if since < 0.0 or since > 0.9:
		return
	for n in many:
		var luck := func(k: float) -> float: return fposmod(sin(n * 127.1 + number * 311.7 + k * 74.7) * 43758.5453, 1.0)
		var turn: float = luck.call(1.0) * TAU
		var fast: float = lerpf(300.0, 1250.0, luck.call(2.0))
		var lasts: float = lerpf(0.30, 0.85, luck.call(3.0))
		if since > lasts:
			continue
		var way := Vector2(cos(turn), sin(turn) * 0.62)
		var slow := (1.0 - exp(-4.2 * since)) / 4.2
		var at: Vector2 = r.position + r.size * (from + Vector2((luck.call(4.0) - 0.5) * 0.85, (luck.call(5.0) - 0.5) * 0.22)) + way * fast * slow + Vector2(0, 620.0 * since * since)
		var tail := way * (26.0 + fast * 0.05) * exp(-4.2 * since) + Vector2(0, 40.0 * since)
		var left := 1.0 - since / lasts
		menus.draw_line(at - tail, at, Color(Style.GOLD.lerp(Style.HOT, 1.0 - left), left), 2.0 + 3.5 * left, true)
		menus.draw_circle(at, 1.5 + 2.5 * left, Color(1.0, 0.97, 0.85, left), true, -1.0, true)
