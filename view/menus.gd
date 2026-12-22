extends Control
## Every menu: title, fighter select, rules, options, pause and results. Works with the keyboard and with any
## gamepad. Each press reaches act() as who pressed (KEYS or a gamepad's number) and what they meant.

const Style := preload("res://view/style.gd")
const KEYS := -1
const MOST_LEVEL := 9

const KEY_ACTIONS := {KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_SPACE: "ok", KEY_U: "ok", KEY_ESCAPE: "back", KEY_BACKSPACE: "back", KEY_I: "back", KEY_TAB: "more", KEY_R: "more"}
const PAD_ACTIONS := {JOY_BUTTON_A: "ok", JOY_BUTTON_START: "ok", JOY_BUTTON_B: "back", JOY_BUTTON_Y: "more", JOY_BUTTON_X: "more"}
const KEY_WAYS := {"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S]}
const PAD_WAYS := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN}
const REPEAT_FIRST := 0.36
const REPEAT := 0.09
const STICK := 0.6

var main
## Which menu is open, or "" while playing.
var screen := ""
## Where "back" goes from rules, options and controls.
var _from := "title"
## The chosen row of each list, kept while the game runs.
var _row := {}
## Directions held, for repeating: {source: [way, seconds left]}
var _held := {}
var _age := 0.0
var _screen_age := 0.0

## Fighter select. For each side: {id, ready, source, level}. source is KEYS, a gamepad's number, or CPU.
const CPU := -2
var picks: Array = [{"id": "flak", "ready": false, "source": KEYS, "level": 5}, {"id": "halvard", "ready": false, "source": CPU, "level": 5}]
## "versus" or "training".
var picking_for := "versus"
var _result := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _exit_tree() -> void:
	Style.forget()


func is_open() -> bool:
	return screen != ""


func open(which: String) -> void:
	if which in ["rules", "options", "controls"]:
		_from = screen
	screen = which
	_screen_age = 0.0
	visible = true
	if which == "results":
		_result = _read_result()
		if _result.winner >= 0:
			main.portraits.live(0, main.world.fighters[_result.winner].character.id)
			main.portraits.show_off(0)
	main.help.visible = which == "controls"
	if which == "select":
		for p in picks:
			p.ready = false
	if not which in ["select", "results", "rules"]:
		main.portraits.rest()


func close() -> void:
	screen = ""
	visible = false
	main.help.visible = false
	main.portraits.rest()
	main.devices.hold_off()


# --- Input ---

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventKey:
		if event.pressed and not event.echo and KEY_ACTIONS.has(event.physical_keycode):
			act(KEYS, KEY_ACTIONS[event.physical_keycode])
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		if event.pressed and PAD_ACTIONS.has(event.button_index):
			act(event.device, PAD_ACTIONS[event.button_index])
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_age += delta
	_screen_age += delta
	if not is_open():
		return
	for source in Input.get_connected_joypads() + [KEYS]:
		_repeat(source, _way_held(source), delta)
	queue_redraw()


func _way_held(source: int) -> String:
	if source == KEYS:
		for way in KEY_WAYS:
			if KEY_WAYS[way].any(func(k): return Input.is_physical_key_pressed(k)):
				return way
		return ""
	for way in PAD_WAYS:
		if Input.is_joy_button_pressed(source, PAD_WAYS[way]):
			return way
	var stick := Vector2(Input.get_joy_axis(source, JOY_AXIS_LEFT_X), Input.get_joy_axis(source, JOY_AXIS_LEFT_Y))
	if absf(stick.x) >= STICK and absf(stick.x) > absf(stick.y):
		return "right" if stick.x > 0.0 else "left"
	if absf(stick.y) >= STICK:
		return "down" if stick.y > 0.0 else "up"
	return ""


## Once at the push, then again and again while it is held.
func _repeat(source: int, way: String, delta: float) -> void:
	var was: Array = _held.get(source, ["", 0.0])
	if way != was[0]:
		_held[source] = [way, REPEAT_FIRST]
		if way != "":
			act(source, way)
	elif way != "":
		was[1] -= delta
		if was[1] <= 0.0:
			was[1] = REPEAT
			act(source, way)


## Somebody pressed something.
func act(who: int, what: String) -> void:
	match screen:
		"title", "pause", "rules", "options", "results":
			_act_in_list(who, what)
		"select":
			_act_in_select(who, what)
		"controls":
			if what in ["ok", "back"]:
				_sound("back")
				open(_from)


func _sound(kind: String) -> void:
	main.sounds.play("menu_" + kind)


# --- Lists ---

## The rows of the open list: {text, value, go, turn, hint}. "go" runs on ok, "turn" on left and right.
func rows() -> Array:
	match screen:
		"title":
			return [
				{"text": "VERSUS", "go": pick_fighters.bind("versus"), "hint": "A real match, against a friend or the computer"},
				{"text": "TRAINING", "go": pick_fighters.bind("training"), "hint": "A dummy that does what you tell it, and every number on screen"},
				{"text": "RULES", "go": open.bind("rules"), "hint": rules_text()},
				{"text": "OPTIONS", "go": open.bind("options"), "hint": "Sound, input and picture"},
				{"text": "CONTROLS", "go": open.bind("controls"), "hint": "Every button and move"},
				{"text": "QUIT", "go": func(): main.get_tree().quit(), "hint": "Back to the desktop"},
			]
		"pause":
			var out := [{"text": "RESUME", "go": resume}]
			if main.mode == "versus":
				out.append({"text": "START OVER", "go": func():
					close()
					main.rematch()})
			out.append({"text": "CHANGE FIGHTERS", "go": pick_fighters.bind(main.mode)})
			out.append({"text": "OPTIONS", "go": open.bind("options")})
			out.append({"text": "CONTROLS", "go": open.bind("controls")})
			out.append({"text": "MAIN MENU", "go": main.to_title})
			return out
		"results":
			return [{"text": "NEXT MATCH" if _set_goes_on() else "REMATCH", "go": func():
					close()
					main.rematch()},
				{"text": "CHANGE FIGHTERS", "go": pick_fighters.bind("versus")},
				{"text": "MAIN MENU", "go": main.to_title}]
		"rules":
			var r: Dictionary = main.rules
			return [
				{"text": "STOCKS", "value": "Endless" if r.stocks == 0 else str(int(r.stocks)), "turn": _turn_stocks, "hint": "Endless: knockouts are counted until time runs out" if r.stocks == 0 else "Lives each"},
				{"text": "TIMER", "value": "Off" if r.minutes == 0 else "%d:00" % int(r.minutes), "turn": _turn_minutes, "hint": "Minutes on the clock"},
				{"text": "WHEN TIME RUNS OUT", "value": "Less damage wins" if r.tie == "percent" else "Sudden death", "turn": func(_by): r.tie = "sudden death" if r.tie == "percent" else "percent",
					"hint": "On equal stocks. Dead level always means sudden death: one stock each, at 300%"},
				{"text": "SET", "value": {1: "Single match", 2: "Best of 3", 3: "Best of 5"}[_needed()], "turn": func(by): r.set_length = [1, 3, 5][posmod(_needed() - 1 + by, 3)], "hint": "How many matches decide it"},
				{"text": "STARTING DAMAGE", "value": "%d%%" % int(r.start_percent), "turn": func(by): r.start_percent = clampi(int(r.start_percent) + by * 10, 0, 150), "hint": "Percent at the start of every stock"},
				{"text": "LAUNCH POWER", "value": "x %.1f" % r.launch_rate, "turn": func(by): r.launch_rate = clampf(snappedf(r.launch_rate + by * 0.1, 0.1), 0.5, 2.0), "hint": "How far every hit sends"},
				{"text": "BACK TO THE USUAL RULES", "go": func():
					main.rules = main.data.rules.duplicate()
					_sound("ok"), "hint": "Three stocks, eight minutes"},
				{"text": "DONE", "go": _back},
			]
		"options":
			var s: Dictionary = main.data.settings
			return [
				{"text": "SOUND", "value": "Off" if s.volume == 0 else str(int(s.volume)), "turn": func(by):
					s.volume = clampi(int(s.volume) + by, 0, 10)
					main.sounds.set_volume(s.volume), "hint": "0 to 10"},
				{"text": "INPUT BUFFER", "value": "Off" if s.input_buffer_frames == 0 else "%d frames" % int(s.input_buffer_frames), "turn": func(by): s.input_buffer_frames = clampi(int(s.input_buffer_frames) + by, 0, 9),
					"hint": "A press this much too early still counts"},
				{"text": "TAP JUMP", "value": "On" if s.tap_jump else "Off", "turn": func(_by): s.tap_jump = not s.tap_jump, "hint": "Flick the stick up to jump"},
				{"text": "SLOW MOTION", "value": "On" if s.ko_slow_motion else "Off", "turn": func(_by): s.ko_slow_motion = not s.ko_slow_motion, "hint": "On the hit that wins the match, and on every KO hit in training"},
				{"text": "SMOOTH DRAWING", "value": "On" if s.interpolate_rendering else "Off", "turn": func(_by): s.interpolate_rendering = not s.interpolate_rendering, "hint": "For screens faster than 60 Hz. Adds up to one frame of delay"},
				{"text": "FULL SCREEN", "value": "On" if main.is_full_screen() else "Off", "turn": func(_by): main.set_full_screen(not main.is_full_screen())},
				{"text": "DONE", "go": _back},
			]
	return []


func _act_in_list(_who: int, what: String) -> void:
	# Whoever mashed through the end of a match should still see the results.
	if screen == "results" and _screen_age < 0.7:
		return
	var all := rows()
	var at: int = clampi(_row.get(screen, 0), 0, all.size() - 1)
	match what:
		"up", "down":
			_row[screen] = posmod(at + (1 if what == "down" else -1), all.size())
			_sound("move")
		"left", "right":
			if all[at].has("turn"):
				all[at].turn.call(1 if what == "right" else -1)
				main.keep_choices()
				_sound("move")
		"ok":
			if all[at].has("go"):
				_sound("ok")
				all[at].go.call()
				main.keep_choices()
			elif all[at].has("turn"):
				all[at].turn.call(1)
				main.keep_choices()
				_sound("move")
		"back":
			match screen:
				"rules", "options":
					_back()
				"pause":
					resume()


func _back() -> void:
	_sound("back")
	open(_from)


func resume() -> void:
	close()
	main.paused = false


func _turn_stocks(by: int) -> void:
	var r: Dictionary = main.rules
	r.stocks = posmod(int(r.stocks) + by, 11)
	if r.stocks == 0 and r.minutes == 0:
		# Something has to end it.
		r.minutes = 8


func _turn_minutes(by: int) -> void:
	var r: Dictionary = main.rules
	r.minutes = posmod(int(r.minutes) + by, 21)
	if r.stocks == 0 and r.minutes == 0:
		r.stocks = 3


func _needed() -> int:
	return main.wins_needed()


func rules_text() -> String:
	var r: Dictionary = main.rules
	var out: String = "Endless" if r.stocks == 0 else "%d stock%s" % [int(r.stocks), "" if r.stocks == 1 else "s"]
	out += ", no timer" if r.minutes == 0 else ", %d minute%s" % [int(r.minutes), "" if r.minutes == 1 else "s"]
	if _needed() > 1:
		out += ", best of %d" % int(r.set_length)
	if r.start_percent > 0:
		out += ", from %d%%" % int(r.start_percent)
	if not is_equal_approx(r.launch_rate, 1.0):
		out += ", launch x %.1f" % r.launch_rate
	return out


# --- Fighter select ---

func pick_fighters(kind: String) -> void:
	picking_for = kind
	if main.mode != "title":
		main.to_title()
	open("select")


## Whoever opens the select first plays on the left. A second controller that presses ok takes the right side.
func _act_in_select(who: int, what: String) -> void:
	var side := _side_of(who)
	if side < 0:
		if what == "ok":
			if picks[1].source == CPU and picks[0].source != who and _is_there(picks[0].source) and _touched:
				picks[1].source = who
				picks[1].ready = false
				_sound("ok")
			else:
				picks[0].source = who
				_touched = true
				_act_in_select(who, what)
		elif picks[0].source != who and not _touched:
			picks[0].source = who
			_touched = true
			_act_in_select(who, what)
		return
	_touched = true
	var p: Dictionary = picks[side]
	var roster: Array = main.data.settings.roster
	match what:
		"left", "right":
			if not p.ready:
				p.id = roster[posmod(roster.find(p.id) + (1 if what == "right" else -1), roster.size())]
				_sound("move")
		"up", "down":
			if not p.ready and p.source == CPU and picking_for == "versus":
				p.level = clampi(p.level + (1 if what == "up" else -1), 1, MOST_LEVEL)
				_sound("move")
		"ok":
			if picks[0].ready and picks[1].ready:
				_sound("ok")
				_begin()
			elif not p.ready:
				p.ready = true
				_sound("pick")
				main.portraits.live(side, p.id)
				main.portraits.show_off(side)
		"back":
			_sound("back")
			_step_back(who, side)
		"more":
			if picking_for == "versus":
				_sound("ok")
				open("rules")


## Has anybody used the select since the game started? Until then the left side is up for grabs.
var _touched := false


## The side this controller moves now. Alone, player one also picks for the computer, once his own is fixed.
func _side_of(who: int) -> int:
	if picks[1].source == who and picks[0].source != who:
		return 1
	if picks[0].source != who:
		return -1
	return 1 if picks[0].ready and picks[1].source == CPU else 0


func _step_back(who: int, side: int) -> void:
	if side == 1 and picks[1].source == CPU:
		if picks[1].ready:
			picks[1].ready = false
		else:
			picks[0].ready = false
	elif picks[side].ready:
		picks[side].ready = false
	elif side == 1:
		# Leaves, and the computer takes over again.
		picks[1].source = CPU
	else:
		main.to_title()


## A keyboard always is. A gamepad only while it is plugged in.
func _is_there(source: int) -> bool:
	return source == KEYS or source in Input.get_connected_joypads()


func _begin() -> void:
	main.keep_choices()
	close()
	if picking_for == "training":
		main.begin_training(picks[0].id, picks[1].id)
	else:
		main.begin_versus(picks)


# --- Results ---

func _set_goes_on() -> bool:
	return _needed() > 1 and main.wins.max() < _needed()


func _read_result() -> Dictionary:
	var v = main.world.versus
	var out := {"winner": v.winner, "sides": [], "played": v.played, "by": v.ended_by}
	for i in 2:
		var f = main.world.fighters[i]
		out.sides.append({"name": f.character.name, "id": f.character.id, "stocks": v.stocks[i], "points": v.points(i), "endless": v.endless(), "percent": f.percent, "tally": v.tally[i], "wins": main.wins[i]})
	return out


# --- Drawing ---

func _draw() -> void:
	match screen:
		"title":
			_draw_title()
		"pause":
			_shade(0.62)
			_draw_list("PAUSED", Vector2(size.x * 0.5 - 210, 190), 420.0)
		"rules", "options":
			_shade(0.80)
			_draw_list(screen.to_upper(), Vector2(size.x * 0.5 - 330, 130), 660.0)
			_foot("Left and right change it     Esc or B  back")
		"controls":
			_shade(0.80)
			_foot("Esc or B  back")
		"select":
			_draw_select()
		"results":
			_draw_results()


func _shade(strength: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.08, strength))


func _foot(text: String) -> void:
	draw_rect(Rect2(0, size.y - 38, size.x, 38), Color(0.02, 0.02, 0.05, 0.75))
	Style.write(self, Vector2(size.x * 0.5, size.y - 13), text, 15, Style.DIM, 0.5, 0, Style.plain())


func _draw_title() -> void:
	# Dark on the left, where the words are. The fight behind goes on.
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.66, 0), Vector2(size.x * 0.46, size.y), Vector2(0, size.y)]),
		PackedColorArray([Color(0.03, 0.03, 0.08, 0.96), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.03, 0.08, 0.96)]))
	Style.write(self, Vector2(64, 118), "PLATFORM", 74, Color.WHITE, 0.0, 10)
	Style.write(self, Vector2(64, 192), "FIGHTER", 74, Style.GOLD, 0.0, 10)
	_draw_rows(Vector2(64, 236), 400.0, 50.0, 27)
	var all := rows()
	_foot(all[clampi(_row.get(screen, 0), 0, all.size() - 1)].get("hint", ""))


func _draw_list(title: String, at: Vector2, wide: float) -> void:
	Style.write(self, at + Vector2(0, -22), title, 52, Style.GOLD, 0.0, 8)
	var all := rows()
	_draw_rows(at, wide, 47.0, 23)
	var hint: String = all[clampi(_row.get(screen, 0), 0, all.size() - 1)].get("hint", "")
	Style.write(self, at + Vector2(6, all.size() * 47.0 + 26), hint, 16, Style.DIM, 0.0, 0, Style.plain())


func _draw_rows(at: Vector2, wide: float, step: float, letters: int) -> void:
	var all := rows()
	var chosen: int = clampi(_row.get(screen, 0), 0, all.size() - 1)
	for i in all.size():
		var on: bool = i == chosen
		var out := minf(_screen_age * 7.0 - i * 0.35, 1.0)
		if out <= 0.0:
			continue
		var r := Rect2(at + Vector2((1.0 - out) * -60.0 + (12.0 if on else 0.0), i * step), Vector2(wide, step - 8.0))
		Style.bar(self, r, Color(Style.GOLD, 0.95 * out) if on else Color(0.10, 0.11, 0.19, 0.82 * out))
		var ink := Color(0.07, 0.06, 0.10, out) if on else Color(1, 1, 1, out)
		var base := r.position.y + r.size.y * 0.5 + letters * 0.36
		Style.write(self, Vector2(r.position.x + 26, base), all[i].text, letters, ink)
		if all[i].has("value"):
			var value: String = all[i].value
			if on:
				value = "<  %s  >" % value
			Style.write(self, Vector2(r.end.x - 14, base), value, letters, ink, 1.0)


func _draw_select() -> void:
	_shade(0.86)
	var training := picking_for == "training"
	Style.write(self, Vector2(size.x * 0.5, 54), "TRAINING" if training else "CHOOSE YOUR FIGHTER", 38, Style.GOLD, 0.5, 6)
	if not training:
		Style.write(self, Vector2(size.x * 0.5, 80), rules_text() + "     (Tab or Y changes the rules)", 15, Style.DIM, 0.5, 0, Style.plain())
	var turn := _turn()
	for i in 2:
		_draw_side(i, turn == i)
	_draw_roster()
	var ready: bool = picks[0].ready and picks[1].ready
	if ready:
		var beat := 0.5 + 0.5 * sin(_age * 6.0)
		Style.bar(self, Rect2(size.x * 0.5 - 250, size.y * 0.5 - 62, 500, 84), Color(Style.DARK, 0.92))
		Style.frame(self, Rect2(size.x * 0.5 - 250, size.y * 0.5 - 62, 500, 84), Style.GOLD, 3.0)
		Style.write(self, Vector2(size.x * 0.5, size.y * 0.5), "READY TO FIGHT", 50, Style.GOLD.lerp(Color.WHITE, beat), 0.5, 6)
	var second := "A second controller joins with A     " if picks[1].source == CPU and not training else ""
	_foot(("Enter or A  start     " if ready else "Left and right  choose     Enter or A  pick     ") + "Esc or B  back     " + second)


## Whose choice is open, for the marker. Two people choose at once.
func _turn() -> int:
	if picks[1].source != CPU:
		return -1
	return 1 if picks[0].ready else 0


func who_is(i: int) -> String:
	var p: Dictionary = picks[i]
	if picking_for == "training" and i == 1:
		return "DUMMY"
	return "CPU %d" % p.level if p.source == CPU else "P%d" % (i + 1)


func _draw_side(i: int, turn: bool) -> void:
	var p: Dictionary = picks[i]
	var col: Color = Style.PLAYER[i]
	var way := -1.0 if i == 0 else 1.0
	var middle := size.x * 0.5 + way * size.x * 0.27
	var top := 96.0
	var high := size.y - top - 190.0
	var panel := Rect2(middle - 215, top, 430, high)
	Style.bar(self, panel, Color(col.darkened(0.72), 0.75), 26.0)
	var waiting: bool = i == 1 and p.source == CPU and not picks[0].ready
	var picture: Texture2D = main.portraits.live(i, p.id)
	var tall := high + 26.0
	var wide := tall * 560.0 / 620.0
	# The one on the right looks to the left: his picture is flipped.
	draw_texture_rect(picture, Rect2(middle - wide * 0.5, top - 14.0, wide * -way, tall), false, Color(1, 1, 1, 0.45 if waiting else 1.0))
	if p.ready or turn:
		Style.frame(self, panel, col if p.ready else Color(col, 0.45 + 0.35 * sin(_age * 7.0)), 3.0, 26.0)
	Style.write(self, Vector2(panel.position.x + 38, top + 38), who_is(i), 30, col, 0.0, 6)
	Style.write(self, Vector2(middle, top + high - 12), main.fighter_name(p.id).to_upper(), 36, Color.WHITE, 0.5, 8)
	if p.ready:
		Style.write(self, Vector2(panel.end.x - 4, top + 38), "READY", 26, Style.GOOD, 1.0, 6)
	elif i == 1 and p.source == CPU and picking_for == "versus" and turn:
		Style.write(self, Vector2(panel.end.x - 4, top + 32), "Up and down: level", 14, Style.DIM, 1.0, 4, Style.plain())


func _draw_roster() -> void:
	var roster: Array = main.data.settings.roster
	var step := 132.0
	var left := size.x * 0.5 - (roster.size() - 1) * step * 0.5
	for n in roster.size():
		var id: String = roster[n]
		var middle := Vector2(left + n * step, size.y - 104.0)
		var card := Rect2(middle - Vector2(58, 52), Vector2(112, 104))
		var on := [picks[0].id == id, picks[1].id == id and (picks[0].ready or picks[1].source != CPU)]
		Style.bar(self, card, Color(0.13, 0.14, 0.23, 0.95) if not on[0] and not on[1] else Color(0.24, 0.24, 0.36, 0.98), 10.0)
		draw_texture_rect(main.portraits.heads[id], Rect2(middle - Vector2(47, 51), Vector2(100, 100)), false)
		for i in 2:
			if on[i]:
				Style.frame(self, card.grow(3.0 + 4.0 * i), Style.PLAYER[i], 3.0, 10.0)
				Style.write(self, Vector2(card.position.x + (16 if i == 0 else 108), card.position.y - 10), who_is(i), 16, Style.PLAYER[i], 0.0 if i == 0 else 1.0, 5)


func _draw_results() -> void:
	_shade(0.84)
	var r := _result
	var side: Dictionary = r.sides[r.winner]
	var col: Color = Style.PLAYER[r.winner]
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.46, 0), Vector2(size.x * 0.34, size.y), Vector2(0, size.y)]), Color(col.darkened(0.62), 0.85))
	var tall := size.y * 0.98
	draw_texture_rect(main.portraits.live(0, side.id), Rect2(size.x * 0.20 - tall * 0.45, size.y * 0.05, tall * 0.9, tall), false)
	var left := size.x * 0.44
	var set_over: bool = _needed() > 1 and main.wins.max() >= _needed()
	Style.write(self, Vector2(left, 96), side.name.to_upper(), 56, Color.WHITE, 0.0, 10)
	Style.write(self, Vector2(left, 148), "WINS THE SET" if set_over else "WINS", 46, col, 0.0, 10)
	var how: String = {"stocks": "By knockout", "time": "Time ran out", "sudden death": "In sudden death"}.get(r.by, "")
	Style.write(self, Vector2(left + 4, 176), "%s, after %d:%02d" % [how, r.played / 3600, r.played / 60 % 60], 17, Style.DIM, 0.0, 0, Style.plain())
	var columns := [left + 320.0, left + 480.0]
	for i in 2:
		Style.write(self, Vector2(columns[i], 224), main.player_names[i], 26, Style.PLAYER[i], 0.5, 5)
	var lines := [["Matches won", "wins"]] if _needed() > 1 else []
	lines += [["Points", "points"] if side.endless else ["Stocks left", "stocks"], ["Knockouts", "kos"], ["Fell by himself", "selfs"], ["Damage dealt", "dealt"], ["Longest combo", "best_combo"]]
	for n in lines.size():
		var y := 262.0 + n * 34.0
		draw_rect(Rect2(left, y - 22, 560, 30), Color(0.10, 0.11, 0.19, 0.75 if n % 2 == 0 else 0.4))
		Style.write(self, Vector2(left + 14, y), lines[n][0], 18, Style.DIM, 0.0, 0, Style.plain())
		for i in 2:
			var from: Dictionary = r.sides[i]
			var v: float = from[lines[n][1]] if from.has(lines[n][1]) else from.tally[lines[n][1]]
			Style.write(self, Vector2(columns[i], y + 2), "%d%%" % roundi(v) if lines[n][1] == "dealt" else ("%+d" % int(v) if lines[n][1] == "points" else str(int(v))), 23, Color.WHITE, 0.5)
	_draw_rows(Vector2(left, 262.0 + lines.size() * 34.0 + 14.0), 420.0, 48.0, 24)
