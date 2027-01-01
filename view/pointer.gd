extends RefCounted
## The mouse in the menus. Whoever draws something that can be clicked says so while drawing it, in every picture anew. So
## a menu and its clicks can never disagree. Moving the mouse chooses, the left button picks, the right one goes back, and
## the wheel goes through lists and pages.

const Style := preload("res://view/style.gd")

## What a label with this icon in front means when it is clicked, as for menus.act().
const WORDS := {"ok": "ok", "back": "back", "more": "more", "color": "color", "team": "team", "extra": "add", "fewer": "remove", "delete": "delete", "choose": "down", "turn": "right", "steer": "right"}
## In these the wheel turns pages, or goes from one card to the next.
const SIDEWAYS := ["stage", "course", "controls", "scores", "watch"]
## A click right after a menu has opened was meant for the one before.
const TOO_SOON := 0.12

var menus
## Where the mouse is, and whether it was the last thing that was used.
var at := Vector2(-1.0, -1.0)
var is_used := false
## [{rect, click, over, is_label}], the last one on top.
var spots: Array = []


func _init(owner_) -> void:
	menus = owner_


## Somebody begins to draw a menu.
func begin() -> void:
	spots.clear()


## This can be clicked. over is called while the mouse moves on it.
func spot(rect: Rect2, click: Callable, over := Callable(), is_label := false) -> void:
	spots.append({"rect": rect, "click": click, "over": over, "is_label": is_label})


## A label like "[Enter] Pick" has been written here.
func label(rect: Rect2, word: String) -> void:
	if WORDS.has(word):
		var what: String = "folder" if word == "extra" and menus.screen == "replays" else "up" if word == "choose" and menus.screen == "select" and menus.picking_for == "versus" else WORDS[word]
		spot(rect.grow_individual(7.0, 5.0, 7.0, 5.0), func(): menus.act(menus.mouse_source(), what), Callable(), true)


func under() -> Dictionary:
	var n := spots.rfind_custom(func(s): return s.rect.has_point(at))
	return spots[n] if n >= 0 else {}


## Somebody has taken a keyboard or a controller instead.
func put_away() -> void:
	is_used = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func wake() -> void:
	is_used = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func take(event: InputEventMouse) -> void:
	if event is InputEventMouseMotion:
		if event.position == at:
			return
		at = event.position
		wake()
		if menus.screen == "watch":
			menus.main.playback.stir()
		var it := under()
		if it and it.over.is_valid():
			it.over.call()
	elif event is InputEventMouseButton and event.pressed:
		at = event.position
		wake()
		_press(event.button_index)


func _press(button: int) -> void:
	if menus.screen == "opening":
		if button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			menus.title_screen.press(menus.KEYS)
		return
	var who: int = menus.mouse_source()
	match button:
		MOUSE_BUTTON_WHEEL_UP:
			menus.act(who, "left" if menus.screen in SIDEWAYS else "up")
		MOUSE_BUTTON_WHEEL_DOWN:
			menus.act(who, "right" if menus.screen in SIDEWAYS else "down")
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_XBUTTON1:
			if not menus.stop_listening():
				menus.act(who, "back")
		MOUSE_BUTTON_LEFT:
			if menus._screen_age < TOO_SOON or menus.is_listening():
				return
			var it := under()
			if it:
				menus.main.devices.last_source = menus.KEYS
				it.click.call()
			elif menus.goes_on_anywhere():
				menus.act(who, "ok")


## What lies under the mouse is lit, if it does not show that by itself.
func draw() -> void:
	if not is_used:
		return
	var it := under()
	if it and it.is_label:
		Style.bar(menus, it.rect, Color(1.0, 1.0, 1.0, 0.13), 5.0)
		menus.draw_rect(Rect2(it.rect.position.x + 6.0, it.rect.end.y - 3.0, it.rect.size.x - 10.0, 2.0), Color(Style.GOLD, 0.9))
