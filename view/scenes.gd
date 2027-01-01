extends RefCounted
## The short scenes of the Arcade: what the two of them have to say to each other before the rival and before the boss, and
## how the run ends for each fighter. Who says what is in data/scenes.json, and the recordings are in voices/.
## view/run_screens.gd belongs to the same screen and hands on what is pressed.

const Style := preload("res://view/style.gd")
const GameData := preload("res://sim/game_data.gd")

## Seconds: before the first word, after each sentence, and for the picture to go dark or come up again.
const FIRST := 0.55
const AFTER := 0.45
const CURTAIN := 0.35
## What nobody says has to be read: so long for each letter, and this much more.
const READING := 0.045
const READING_MORE := 1.4
## Nobody has recorded this line. Then it stays for so long for each letter.
const SILENT := 0.06
## Whoever presses twice by accident should not miss a sentence.
const TOO_SOON := 0.2
## Faces with the mouth wide open. Nobody keeps one of these when he has finished.
const LOUD := ["strike", "roar"]
const LETTERS := 31
const WIDE := 1040.0

var menus
var how: Dictionary
## What is on: [{stage, clip, foe, foe_clip, hat, lines}], one picture after the other.
var shots: Array = []
## Those in the picture, from the left: [{id, color}]
var cast: Array = []
var shot := 0
## The sentence, or -1 before the first.
var line := -1
var was_skipped := false

var _hero := {}
var _scene := ""
var _then: Callable
## Seconds since this sentence began, or this picture, how long he speaks, and when the next one comes.
var _since := 0.0
var _spoken := 0.0
var _until := 0.0
var _here := 0.0
## 0 is open, 1 is dark.
var _dark := 0.0
var _closing := false
## How much each of them has the word, 0 to 1.
var _word: Array = [0.0, 0.0]


func _init(owner_) -> void:
	menus = owner_
	how = GameData.load_json("res://data/scenes.json")


# --- What there is ---

## Is there something to be said before this fight, by this fighter?
func has_talk(kind: String, fighter: String) -> bool:
	return how.has(kind) and how[kind].has(fighter)


## All sentences of a scene that are spoken, by the name of the recording: {name: line}. kind is rival, boss or ending.
func spoken(kind: String, fighter: String) -> Dictionary:
	var out := {}
	for s in _shots_of(kind, fighter):
		for l in s.lines:
			if l.has("say"):
				out["%s_scene_%s_%s_%d" % [l.who, fighter, kind, out.size() + 1]] = l
	return out


func _shots_of(kind: String, fighter: String) -> Array:
	return how.ending[fighter] if kind == "ending" else [{"lines": how[kind][fighter]}]


# --- Playing one ---

## Before a fight. hero and foe: {id, color}. What comes then is called when it is over.
func talk(kind: String, hero: Dictionary, foe: Dictionary, then: Callable) -> void:
	var all := _shots_of(kind, hero.id).duplicate(true)
	all[0].foe = foe.id
	all[0].color = foe.color
	_play(kind, hero, all, then)


## How it ends for him.
func ending(hero: Dictionary, then: Callable) -> void:
	# The fight is over, so nobody stands there ready to hit somebody.
	_play("ending", hero, _shots_of("ending", hero.id).map(func(s): return {"clip": menus.main.portraits.EASE}.merged(s)), then)


func _play(kind: String, hero: Dictionary, all: Array, then: Callable) -> void:
	_scene = kind
	_hero = hero
	shots = all
	_then = then
	was_skipped = false
	menus.open("scene")
	_show(0)


func _show(n: int) -> void:
	var main = menus.main
	var s: Dictionary = shots[n]
	shot = n
	line = -1
	_since = 0.0
	_here = 0.0
	_closing = false
	_word = [0.0, 0.0]
	if s.has("stage") and (main.mode != "title" or main.data.stage.id != s.stage):
		main.show_stage(s.stage)
		_dark = 1.0
	cast = [_hero]
	if s.has("foe"):
		cast.append({"id": s.foe, "color": s.get("color", 0)})
	main.portraits.rest(cast.size())
	for i in cast.size():
		main.portraits.close_up(i, cast[i].id, cast[i].color, s.get("foe_clip", "idle") if i == 1 else s.get("clip", "idle"), s.get("hat", "magnus"))


func lines() -> Array:
	return shots[shot].lines


func _say(n: int) -> void:
	var main = menus.main
	line = n
	_since = 0.0
	_spoken = 0.0
	main.sounds.voices.hush()
	if n > 0:
		_shut(n - 1)
	var l: Dictionary = lines()[n]
	if l.has("tell"):
		_until = l.tell.length() * READING + READING_MORE
		return
	var side := _side_of(l.who)
	_spoken = main.sounds.voices.recite(_name_of(n), side)
	if _spoken <= 0.0:
		_spoken = l.say.length() * SILENT
	_until = _spoken + AFTER
	main.portraits.act(side, l.get("clip", ""), l.get("face", "focus"))


## He has said it, and closes his mouth.
func _shut(n: int) -> void:
	if lines()[n].get("face", "") in LOUD:
		menus.main.portraits.act(_side_of(lines()[n].who), "", "focus")


func _side_of(who: String) -> int:
	return maxi(cast.find_custom(func(c): return c.id == who), 0)


## Counts what has been spoken before, also in the pictures before this one.
func _name_of(n: int) -> String:
	var before := 1
	for k in shot + 1:
		before += shots[k].lines.slice(0, n if k == shot else shots[k].lines.size()).filter(func(l): return l.has("say")).size()
	return "%s_scene_%s_%s_%d" % [lines()[n].who, _hero.id, _scene, before]


func age(delta: float) -> void:
	_dark = move_toward(_dark, 1.0 if _closing else 0.0, delta / CURTAIN)
	_here += delta
	if _closing:
		if _dark >= 1.0:
			if shot + 1 < shots.size() and not was_skipped:
				_show(shot + 1)
			else:
				_done()
		return
	_since += delta
	for i in 2:
		_word[i] = lerpf(_word[i], 1.0 if line >= 0 and lines()[line].has("say") and _side_of(lines()[line].who) == i else 0.0, 1.0 - exp(-9.0 * delta))
	if line >= 0 and _since >= _spoken:
		_shut(line)
	if line < 0 and _since >= FIRST:
		_say(0)
	elif line >= 0 and _since >= _until:
		_next()


func _next() -> void:
	if line + 1 < lines().size():
		_say(line + 1)
	else:
		_closing = true


func _done() -> void:
	menus.main.sounds.voices.hush()
	shots = []
	_then.call()


## Returns true, as nothing here is a list.
func act(what: String) -> bool:
	if shots.is_empty() or _closing:
		return true
	if what == "ok" and _since >= TOO_SOON:
		menus._sound("move")
		if line < 0:
			_say(0)
		else:
			_next()
	elif what == "back":
		menus._sound("back")
		was_skipped = true
		_closing = true
	return true


# --- Drawing ---

func draw() -> void:
	if shots.is_empty():
		menus.draw_rect(Rect2(Vector2.ZERO, menus.size), Color.BLACK)
		return
	var size: Vector2 = menus.size
	menus._shade(0.20)
	for i in range(cast.size() - 1, -1, -1):
		_draw_one(i)
	_draw_words()
	menus.draw_rect(Rect2(0, 0, size.x, 44), Color(0.02, 0.02, 0.05))
	menus._foot("{ok}  Go on     {back}  Skip")
	if _dark > 0.0:
		menus.draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.02, _dark))


## Whoever has the word stands in the light, and a little closer.
func _draw_one(i: int) -> void:
	var size: Vector2 = menus.size
	var alone := cast.size() == 1
	var left := i == 0
	var word: float = 1.0 if alone else _word[i]
	var come := 1.0 - pow(1.0 - clampf(_here / 0.5, 0.0, 1.0), 3.0)
	var tall := size.y * 0.90 * (1.0 + 0.035 * word)
	var wide: float = tall * menus.main.portraits.SCENE_SIZE.x / menus.main.portraits.SCENE_SIZE.y
	var middle := size.x * (0.5 if alone else 0.27 if left else 0.73) + (0.0 if alone else (-1.0 if left else 1.0) * (1.0 - come) * 420.0)
	var bottom := size.y - 30.0
	menus.draw_texture_rect(menus.main.portraits.close(i), Rect2(middle - wide * 0.5, bottom - tall, wide if left else -wide, tall), false, Color(0.46, 0.47, 0.60).lerp(Color.WHITE, word) * Color(1, 1, 1, come))


func _draw_words() -> void:
	var size: Vector2 = menus.size
	var none := Color(0.02, 0.02, 0.06, 0.0)
	var dark := Color(0.02, 0.02, 0.06, 0.88)
	for band in [[size.y - 290.0, size.y - 185.0, none, dark], [size.y - 185.0, size.y, dark, Color(dark, 0.97)]]:
		menus.draw_polygon(PackedVector2Array([Vector2(0, band[0]), Vector2(size.x, band[0]), Vector2(size.x, band[1]), Vector2(0, band[1])]), PackedColorArray([band[2], band[2], band[3], band[3]]))
	if line < 0:
		return
	var l: Dictionary = lines()[line]
	var middle := size.x * 0.5
	if l.has("tell"):
		var rows := in_lines(l.tell, LETTERS - 3)
		for n in rows.size():
			Style.write(menus, Vector2(middle, size.y - 118.0 + (n - (rows.size() - 1) * 0.5) * 40.0), rows[n], LETTERS - 3, Color(Style.GOLD.lightened(0.45), clampf(_since / 0.5, 0.0, 1.0)), 0.5, 6, Style.bold())
		return
	var side := _side_of(l.who)
	var name_: String = menus.main.fighter_name(l.who).to_upper()
	Style.write(menus, Vector2(middle + (-0.5 if side == 0 else 0.5) * WIDE, size.y - 168.0), name_, 34, Style.TEAM[side].lightened(0.25), float(side), 8)
	menus.draw_rect(Rect2(middle - WIDE * 0.5, size.y - 156.0, WIDE, 2), Color(Style.TEAM[side], 0.55))
	# The words come as he says them.
	var left := ceili(l.say.length() * clampf(_since / maxf(_spoken * 0.86, 0.1), 0.0, 1.0))
	var rows := in_lines(l.say, LETTERS)
	for n in rows.size():
		var text: String = rows[n]
		var at := Vector2(middle - Style.width(text, LETTERS, Style.bold()) * 0.5, size.y - 96.0 + (n - (rows.size() - 1) * 0.5) * 42.0)
		if left > 0:
			Style.write(menus, at, text.left(left), LETTERS, Color.WHITE, 0.0, 6, Style.bold())
		left -= text.length() + 1


## All of them about as long, so that no word is left alone on the last one.
static func in_lines(text: String, letters: int) -> Array:
	var out := _broken(text, letters, WIDE)
	var wide := WIDE
	while out.size() > 1 and wide > 200.0:
		wide -= 20.0
		var next := _broken(text, letters, wide)
		if next.size() > out.size():
			break
		out = next
	return out


static func _broken(text: String, letters: int, wide: float) -> Array:
	var out := []
	for word in text.split(" ", false):
		if out.is_empty() or Style.width(out[-1] + " " + word, letters, Style.bold()) > wide:
			out.append(word)
		else:
			out[-1] += " " + word
	return out
