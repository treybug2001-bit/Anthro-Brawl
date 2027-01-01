extends Control
## Every menu: title, fighter select, stage select, rules, options, controls, replays, pause and results. Works with the
## keyboard and with any gamepad. Each press reaches act() as who pressed (KEYS or a gamepad's number) and what they meant.

const Style := preload("res://view/style.gd")
const Icons := preload("res://view/icons.gd")
const Controls := preload("res://view/controls.gd")
const Help := preload("res://view/help.gd")
const Code := preload("res://net/code.gd")
const Colors := preload("res://view/colors.gd")
const Replays := preload("res://view/replays.gd")
const RunScreens := preload("res://view/run_screens.gd")
const SurvivalScreens := preload("res://view/survival_screens.gd")
const TargetScreens := preload("res://view/target_screens.gd")
const TitleScreen := preload("res://view/title_screen.gd")
const Pointer := preload("res://view/pointer.gd")
const Behind := preload("res://view/behind.gdshader")
const KEYS := -1
const MOST_LEVEL := 9

## These work in every menu, whatever the controls are, so nobody can lock himself out.
const FIXED_KEYS := {"Enter": "ok", "Kp Enter": "ok", "Escape": "back", "Backspace": "back", "Tab": "more", "Left": "", "Right": "", "Up": "", "Down": ""}
## These do too, unless they are part of the controls. Attack also says yes, and special goes back.
const SPARE_KEYS := {"Space": "ok", "R": "more"}
## These choose the colours in the fighter select, whatever else they do. Capital letters are keys, small ones buttons.
const COLOR_BUTTONS := {"C": "color", "x": "color", "rb": "color", "lb": "color_back"}
## And these the side in a team battle.
const TEAM_BUTTONS := {"T": "team", "lb": "team"}
## And these how many fight.
const COUNT_BUTTONS := {"E": "add", "Q": "remove", "rt": "add", "lt": "remove"}
## And these work in the list of replays.
const TAPE_BUTTONS := {"Delete": "delete", "x": "delete", "E": "folder", "rt": "folder"}
const WAYS := ["left", "right", "up", "down"]
const REPEAT_FIRST := 0.36
const REPEAT := 0.09
const STICK := 0.6
## The fight behind these menus is out of focus.
const QUIET := ["opening", "title", "solo", "online", "lobby", "join", "training", "lessons", "options", "rules", "replays", "controls", "bind", "scores", "select"]
## These come up over the game or begin by themselves, so nothing is swept aside for them, and nothing when they close.
const SUDDEN := ["", "opening", "scene", "watch"]
## Rows that lead back.
const BACKS := ["BACK", "DONE", "RESUME", "MAIN MENU"]

var main
## Which menu is open, or "" while playing.
var screen := ""
## Where "back" goes, for each menu that was opened from another one. "" is back to the game.
var _from := {}
## The chosen row of each list, kept while the game runs.
var _row := {}
## Directions held, for repeating: {source: [way, seconds left]}
var _held := {}
var _age := 0.0
var _screen_age := 0.0

## Fighter select. For each of the two to four who play: {id, color, ready, source, level, team}. source is KEYS, a
## gamepad's number, or CPU. color is the set he wants to wear, see view/colors.gd. What he gets is in worn(). team is 0
## for red and 1 for blue, and only counts if the rules say so.
const MOST := 4
const CPU := -2
## Somebody at another computer.
const AWAY := -3
const LEVEL_NAMES := {"low": "Low", "medium": "Medium", "high": "High", "own": "Your own"}
var picks: Array = [{"id": "flak", "color": 0, "ready": false, "source": KEYS, "level": 5, "team": 0}, {"id": "halvard", "color": 0, "ready": false, "source": CPU, "level": 5, "team": 1}]
## Those who sit this one out. They come back the way they left.
var _spare: Array = [{"id": "talon", "color": 0, "ready": false, "source": CPU, "level": 5, "team": 0}, {"id": "yuzu", "color": 0, "ready": false, "source": CPU, "level": 5, "team": 1}]
## How many fight in a match here. Training is always for two.
var many := 2
## There were only two before teams were chosen in the rules.
var _were_two := false
## What each one last wore as somebody else: [{fighter id: color}, ...]
var _wore := [{}, {}, {}, {}]
## "versus", "training", "online", "solo", which is the Arcade, "survival" or "targets".
var picking_for := "versus"
## Who the lessons are played with, and which are done: their ids, with the fighter behind it if his is a different one.
var lesson_fighter := "flak"
var learned: Array = []
var _result := {}
## The screens of the solo modes.
var run_screens = RunScreens.new(self)
var survival_screens = SurvivalScreens.new(self)
var target_screens = TargetScreens.new(self)
var title_screen = TitleScreen.new(self)
var pointer = Pointer.new(self)
## Puts what is behind a menu out of focus.
var _behind := ColorRect.new()
## Each row of the open list: how far it has grown, 0 to 1, and where it is.
var _swell := {}
var _row_rects := {}
## The row that was just pressed, for as long as this picture lasts, and when.
var _pressed := Rect2()
var _pressed_at := -9.0
var _leads_back := false
var _delta := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_behind.material = ShaderMaterial.new()
	_behind.material.shader = Behind
	_behind.show_behind_parent = true
	_behind.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_behind)
	_behind.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	title_screen.ready()


func _exit_tree() -> void:
	Style.forget()
	Icons.forget()


func is_open() -> bool:
	return screen != ""


## Opens a menu that leads back to this one.
func go_to(which: String) -> void:
	_from[which] = screen
	open(which)


func open(which: String) -> void:
	_sweep(which)
	if screen == "title" and which != "title":
		title_screen.leave()
	screen = which
	_screen_age = 0.0
	_swell.clear()
	_row_rects.clear()
	pointer.begin()
	visible = true
	if which == "results":
		_result = _read_result()
		if _result.winner >= 0:
			var heroes := _heroes()
			for n in heroes.size():
				main.portraits.live(n, main.world.fighters[heroes[n]].character.id, main.colors[heroes[n]])
				main.portraits.show_off(n, main.portraits.WON)
	main.help.visible = which == "controls"
	if which == "select":
		_same_set = false
		for i in picks.size():
			# Online the others say for themselves whether they are ready.
			if picking_for != "online" or i == main.online.me:
				picks[i].ready = false
		if picking_for == "online":
			main.online.tell_pick()
	if which == "join":
		main.online._say("")
		_entry = {"letters": [], "at": 0}
		_entry.letters.resize(Code.LENGTH)
		_entry.letters.fill("")
	if which == "stage":
		_stage_at = _stages().find(main.stage_choice)
		_look_at_stage()
	if which == "bind":
		_bind.merge({"row": 0, "slot": 0, "listen": 0.0, "note": ""}, true)
	if which == "lessons":
		# On the next one to do. The first row is the fighter.
		_row.lessons = 1 + maxi(main.book.order.find(_next_lesson()), 0)
	if which == "learned":
		_row.learned = 0
	if which == "replays":
		_tapes = main.replays.all()
		_doomed = ""
		_tape_note = ""
	if which in ["run", "tally", "finale"]:
		run_screens.open(which)
	if which in ["round", "held"]:
		survival_screens.open(which)
	if which in ["course", "cleared"]:
		target_screens.open(which)
	if which == "opening":
		title_screen.begin_opening()
	if which == "title":
		title_screen.open()
		if main.is_first_time:
			# The lessons are in there, at the top.
			main.is_first_time = false
			stand_on("TRAINING")
	if which == "training":
		_row.training = _row.get("training", 0) if _from_training else 0
		_from_training = false
	if not which in ["select", "results", "rules", "run", "scene", "tally", "finale", "round", "held", "course", "cleared"]:
		main.portraits.rest()


## Moves to this row of the open list.
func stand_on(text: String) -> void:
	_row[screen] = maxi(rows().find_custom(func(r): return r.text == text), 0)


func close() -> void:
	if screen != "pause":
		_sweep("")
	screen = ""
	visible = false
	main.help.visible = false
	main.portraits.rest()
	main.devices.hold_off()


## The old menu is swept off the screen, and the next one is under it.
func _sweep(next: String) -> void:
	if next != screen and not screen in SUDDEN and (next == "" or not next in SUDDEN):
		main.wipe.begin(_pressed, _leads_back)


## The training menu is opened again by somebody who comes from one of its rows.
var _from_training := false


# --- Input ---

func _input(event: InputEvent) -> void:
	if is_open() and event is InputEventMouse:
		get_viewport().set_input_as_handled()
		pointer.take(event)
		return
	if not is_open() or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	main.devices.take(event, main.data.settings.trigger_press)
	if screen == "join" and event is InputEventKey and _type(event):
		return
	var name: String = main.devices.fresh
	if name == "":
		return
	pointer.put_away()
	var who: int = main.devices.last_source
	if screen == "opening":
		title_screen.press(who)
		return
	if screen == "bind" and _bind.listen > 0.0:
		_hear(who, name)
		return
	var what := _meaning(who, name)
	var way := _way_of(who, name)
	if what != "":
		act(who, what)
	elif way != "":
		# At once, as it may be let go again before the next picture. From here on _repeat() takes over.
		act(who, way)
		var now := _way_held(who)
		_held[who] = [now if now != "" else way, REPEAT_FIRST]


## What a press means in a menu: "ok", "back", "more", in the fighter select "color", "color_back", "team", "add" and
## "remove", or nothing.
func _meaning(who: int, name: String) -> String:
	if screen == "select" and _in_teams() and TEAM_BUTTONS.has(name):
		return TEAM_BUTTONS[name]
	if screen == "select" and COLOR_BUTTONS.has(name):
		return COLOR_BUTTONS[name]
	if screen == "select" and COUNT_BUTTONS.has(name) and picking_for in ["versus", "online"]:
		return COUNT_BUTTONS[name]
	if screen == "replays" and TAPE_BUTTONS.has(name):
		return TAPE_BUTTONS[name]
	if who != KEYS:
		return {main.prompts.ok_button(who): "ok", "start": "ok", main.prompts.back_button(who): "back", "x": "more", "y": "more"}.get(name, "")
	if FIXED_KEYS.has(name):
		return FIXED_KEYS[name]
	var action: String = main.controls.action("keyboard", name)
	if action in WAYS:
		return ""
	if action == "pause" and screen == "watch":
		return "ok"
	return {"attack": "ok", "special": "back"}.get(action, SPARE_KEYS.get(name, ""))


func _process(delta: float) -> void:
	_age += delta
	_screen_age += delta
	_delta = delta
	_pressed = Rect2()
	_leads_back = false
	title_screen.age(delta)
	_behind.visible = screen in QUIET and main.mode == "title" and not main.sightseeing and main.picture.now().light != "off"
	if not is_open():
		return
	if screen == "select":
		_prepare_colors()
	if screen == "watch":
		main.playback.age(delta)
	if screen in ["tally", "finale"]:
		run_screens.age(_screen_age)
	if screen in ["round", "held"]:
		survival_screens.age(_screen_age)
	if screen == "cleared":
		target_screens.age(_screen_age)
	if screen == "scene":
		run_screens.scenes.age(delta)
	if screen == "stage" and _stages()[_stage_at] == "":
		# It could be any of them.
		_glance -= delta
		if _glance <= 0.0:
			_look_at_stage()
	if screen == "bind" and _bind.listen > 0.0:
		_bind.listen -= delta
	else:
		for source in Input.get_connected_joypads() + [KEYS]:
			_repeat(source, _way_held(source), delta)
	queue_redraw()


## The keys that lead this way in a menu.
func _way_keys(way: String) -> Array:
	# While a code is typed in, letters are letters.
	var keys: Array = [] if screen == "join" else main.controls.names("keyboard", way).filter(func(n): return not FIXED_KEYS.has(n))
	return keys + [way.capitalize()]


## Which way a key or button leads, or "".
func _way_of(source: int, name: String) -> String:
	for way in WAYS:
		if name in _way_keys(way) if source == KEYS else name == way:
			return way
	return ""


func _way_held(source: int) -> String:
	if source == KEYS:
		for way in WAYS:
			if _way_keys(way).any(func(n): return main.devices.is_down(KEYS, n)):
				return way
		return ""
	for way in WAYS:
		if main.devices.is_down(source, way):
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
		# One slow picture is no reason to go on.
		was[1] -= minf(delta, REPEAT)
		if was[1] <= 0.0:
			was[1] = REPEAT
			act(source, way)


## Somebody pressed something.
func act(who: int, what: String) -> void:
	_leads_back = what == "back"
	match screen:
		"opening":
			title_screen.press(who)
		"title":
			if not title_screen.act(what):
				_act_in_list(who, what)
		"training", "pause", "rules", "options", "picture", "results", "online", "lobby", "lessons", "learned", "solo":
			_act_in_list(who, what)
		"run", "scene", "tally", "finale":
			if not run_screens.act(what):
				_act_in_list(who, what)
		"round", "held":
			if not survival_screens.act(what):
				_act_in_list(who, what)
		"course", "cleared":
			if not target_screens.act(what):
				_act_in_list(who, what)
		"scores":
			run_screens.act(what)
		"join":
			_act_in_entry(what)
		"select":
			_act_in_select(who, what)
		"stage":
			_act_in_stage(who, what)
		"bind":
			_act_in_bind(who, what)
		"replays":
			_act_in_replays(what)
		"watch":
			main.playback.act(what)
		"controls":
			match what:
				"left", "right":
					main.help.turn(1 if what == "right" else -1)
					_sound("move")
				"ok", "more":
					_sound("ok")
					change_controls(who)
				"back":
					_back()


func _sound(kind: String) -> void:
	main.sounds.play("menu_" + kind)


# --- The mouse ---

## Whose presses the clicks are. In the fighter select the mouse belongs to whoever has the keyboard. If nobody has it, to
## the first player, or his own mouse would make him a second one.
func mouse_source() -> int:
	if screen != "select" or not _touched or picking_for == "online" or _is_alone() or picks.any(func(p): return p.source == KEYS):
		return KEYS
	return picks[0].source


## A row of the open list has been drawn here.
func note_row(i: int, r: Rect2) -> void:
	_row_rects[i] = r
	pointer.spot(r, _click_row.bind(i, "ok"), _stand_at.bind(i))


func _stand_at(i: int) -> void:
	if _row.get(screen, 0) != i:
		_row[screen] = i
		_sound("move")


func _click_row(i: int, what: String) -> void:
	_row[screen] = i
	act(KEYS, what)


func is_listening() -> bool:
	return screen == "bind" and _bind.listen > 0.0


## Leaves a key as it was. False if none is being asked for.
func stop_listening() -> bool:
	if not is_listening():
		return false
	_bind.listen = 0.0
	_sound("back")
	return true


## Where there is nothing to choose, a click anywhere goes on.
func goes_on_anywhere() -> bool:
	return screen in ["scene", "tally"] or screen == "finale" and run_screens.is_counting() or screen == "held" and survival_screens.is_counting()


# --- Lists ---

## The rows of the open list: {text, value, go, turn, hint}. "go" runs on ok, "turn" on left and right.
func rows() -> Array:
	match screen:
		"title":
			return title_screen.rows()
		"training":
			var left: int = main.book.order.filter(func(id): return not is_learned(id)).size()
			return [
				{"text": "LESSONS", "go": go_to.bind("lessons"), "hint": "New here? Learn it step by step, and see how each thing is done. " + ("You have done them all" if left == 0 else "%d of %d to go" % [left, main.book.order.size()]), "done": left == 0},
				{"text": "FREE TRAINING", "go": pick_fighters.bind("training"), "hint": "A dummy that does what you tell it, and every number on screen"},
				{"text": "BACK", "go": _back},
			]
		"solo", "run", "tally", "finale":
			return run_screens.rows(screen)
		"round", "held":
			return survival_screens.rows(screen)
		"cleared":
			return target_screens.rows(screen)
		"online":
			var d: int = int(main.data.settings.online_delay_frames)
			return [
				{"text": "MAKE A LOBBY", "go": func():
					main.online.host()
					if main.online.is_on():
						go_to("lobby"), "hint": "You get a code of five letters to give to up to three friends"},
				{"text": "JOIN WITH A CODE", "go": go_to.bind("join"), "hint": "Type in the five letters your friend has given you"},
				{"text": "INPUT DELAY", "value": "Automatic" if d < 0 else "%d frame%s" % [d, "" if d == 1 else "s"], "turn": func(by): main.data.settings.online_delay_frames = clampi(d + by, -1, int(main.online.how.most_delay_frames)),
					"hint": "Fewer frames answer faster, more frames look smoother on a slow connection. Automatic goes by the ping"},
				{"text": "BACK", "go": _back},
			]
		"lobby":
			return [
				{"text": "COPY THE CODE", "go": _copy.bind(main.online.code), "hint": "Then paste it into a message to your friends"},
				{"text": "CLOSE THE LOBBY", "go": _close_lobby},
			]
		"pause" when main.online.is_on():
			return [
				{"text": "GO ON", "go": resume},
				{"text": "OPTIONS", "go": go_to.bind("options")},
				{"text": "CONTROLS", "go": go_to.bind("controls")},
				{"text": "LEAVE THE MATCH", "go": main.to_title, "hint": "Closes your lobby, and ends it for everybody" if main.online.is_host() else "The others play on without you" if main.world.fighters.size() > 2 else "Ends the match"},
			]
		"pause" when main.solo.is_on():
			return run_screens.rows("pause")
		"lessons":
			var roster: Array = main.data.settings.roster
			var out := [{"text": "LEARN WITH", "value": main.fighter_name(lesson_fighter), "turn": func(by): lesson_fighter = roster[posmod(roster.find(lesson_fighter) + by, roster.size())],
				"hint": "Every lesson works with every fighter. The combo is a different one for each"}]
			for i in main.book.order.size():
				var id: String = main.book.order[i]
				out.append({"text": "%d   %s" % [i + 1, lesson_name(id).to_upper()], "go": _teach.bind(id), "hint": main.book.lessons[id].about, "done": is_learned(id)})
			out.append({"text": "BACK", "go": _back})
			return out
		"learned":
			var id := _next_lesson()
			var out := []
			if id != "":
				out.append({"text": "NEXT LESSON", "go": _teach.bind(id), "hint": "%s. %s" % [lesson_name(id), main.book.lessons[id].about]})
			else:
				out.append({"text": "A REAL MATCH", "go": pick_fighters.bind("versus"), "hint": "You have done them all. Level 1 or 2 is a good start"})
			out.append({"text": "ONCE MORE", "go": _teach.bind(main.lesson.id) if main.lesson else open.bind("lessons")})
			out.append({"text": "ALL LESSONS", "go": _to_lessons})
			out.append({"text": "MAIN MENU", "go": main.to_title})
			return out
		"pause" when main.mode == "lesson":
			var out := [{"text": "RESUME", "go": resume}]
			if main.lesson.can_show():
				out.append({"text": "SHOW ME HOW", "go": func():
					resume()
					main.show_step(), "hint": "The computer does this step once"})
			out.append({"text": "SKIP THIS STEP", "go": func():
				resume()
				main.lesson.skip(), "hint": "On to the next one. The lesson then does not count as done"})
			out.append({"text": "BACK TO THE START", "go": _teach.bind(main.lesson.id), "hint": "Begins this lesson again"})
			out.append({"text": "ALL LESSONS", "go": _to_lessons})
			out.append({"text": "OPTIONS", "go": go_to.bind("options")})
			out.append({"text": "CONTROLS", "go": go_to.bind("controls")})
			out.append({"text": "MAIN MENU", "go": main.to_title})
			return out
		"pause":
			var out := [{"text": "RESUME", "go": resume}]
			if main.mode == "versus":
				out.append({"text": "START OVER", "go": func():
					close()
					main.rematch()})
			if main.mode == "versus" and main.only_computers_left():
				out.append({"text": "END IT HERE", "go": func():
					resume()
					main.world.versus.called = true, "hint": "Only computers are left. Whoever is ahead wins"})
			var ends := "Ends this match" if main.mode == "versus" else ""
			out.append({"text": "CHANGE FIGHTERS", "go": pick_fighters.bind(main.mode), "hint": ends})
			out.append({"text": "CHANGE STAGE", "go": change_stage, "hint": ends})
			out.append({"text": "OPTIONS", "go": go_to.bind("options")})
			out.append({"text": "CONTROLS", "go": go_to.bind("controls")})
			out.append({"text": "MAIN MENU", "go": main.to_title})
			return out
		"results" when main.online.is_on():
			return [
				{"text": "NEXT MATCH" if _set_goes_on() else "REMATCH", "go": func(): main.online.want("rematch")},
				{"text": "CHANGE FIGHTERS", "go": func(): main.online.want("fighters")},
				{"text": "LEAVE", "go": main.to_title, "hint": "Closes your lobby" if main.online.is_host() else ""},
			]
		"results":
			return [{"text": "NEXT MATCH" if _set_goes_on() else "REMATCH", "go": func():
					close()
					main.rematch()},
				{"text": "CHANGE FIGHTERS", "go": pick_fighters.bind("versus")},
				{"text": "CHANGE STAGE", "go": change_stage},
				{"text": "MAIN MENU", "go": main.to_title}]
		"rules":
			var r: Dictionary = main.rules
			return [
				{"text": "TEAMS", "value": "Red against blue" if r.teams else "Off", "turn": _turn_teams, "hint": "Everybody picks a side in the fighter select. A team is out with its last fighter" if r.teams else "Everyone for himself"},
				{"text": "TEAM DAMAGE", "value": "On" if r.team_damage else "Off", "turn": func(_by): r.team_damage = not r.team_damage,
					"hint": ("Your attacks hit your own teammates too" if r.team_damage else "Your attacks go right through your teammates") + ("" if r.teams else ". Only counts in team battles")},
				{"text": "STOCKS", "value": "Endless" if r.stocks == 0 else str(int(r.stocks)), "turn": _turn_stocks, "hint": "Endless: knockouts are counted until time runs out" if r.stocks == 0 else "Lives each"},
				{"text": "TIMER", "value": "Off" if r.minutes == 0 else "%d:00" % int(r.minutes), "turn": _turn_minutes, "hint": "Minutes on the clock"},
				{"text": "WHEN TIME RUNS OUT", "value": "Less damage wins" if r.tie == "percent" else "Sudden death", "turn": func(_by): r.tie = "sudden death" if r.tie == "percent" else "percent",
					"hint": "On equal stocks. Dead level always means sudden death: one stock each, at 300%"},
				{"text": "SET", "value": {1: "Single match", 2: "Best of 3", 3: "Best of 5"}[_needed()], "turn": func(by): r.set_length = [1, 3, 5][posmod(_needed() - 1 + by, 3)], "hint": "How many matches decide it"},
				{"text": "STARTING DAMAGE", "value": "%d%%" % int(r.start_percent), "turn": func(by): r.start_percent = clampi(int(r.start_percent) + by * 10, 0, 150), "hint": "Percent at the start of every stock"},
				{"text": "LAUNCH POWER", "value": "x %.1f" % r.launch_rate, "turn": func(by): r.launch_rate = clampf(snappedf(r.launch_rate + by * 0.1, 0.1), 0.5, 2.0), "hint": "How far every hit sends"},
				{"text": "BACK TO THE USUAL RULES", "go": func():
					if r.teams:
						_turn_teams(1)
					main.rules = main.data.rules.duplicate()
					_sound("ok"), "hint": "Three stocks, eight minutes, no teams"},
				{"text": "DONE", "go": _back},
			]
		"options":
			var s: Dictionary = main.data.settings
			return [
				{"text": "CONTROLS", "go": go_to.bind("controls"), "hint": "Every button and move, page by page"},
				{"text": "CHANGE CONTROLS", "go": func(): change_controls(main.devices.last_source), "hint": "Pick your own keys and buttons"},
				{"text": "CONTROLLER ICONS", "value": {"auto": "Automatic", "xbox": "Xbox", "playstation": "PlayStation", "nintendo": "Nintendo", "gamecube": "GameCube"}.get(s.icons, "Automatic"), "turn": func(by):
					var kinds := ["auto"] + Icons.STYLES
					s.icons = kinds[posmod(kinds.find(s.icons) + by, kinds.size())], "hint": "What the buttons look like: {=a} {=b} {=x} {=y}. Automatic goes by the name of the controller"},
				{"text": "RUMBLE", "value": "Off" if s.rumble == 0 else str(int(s.rumble)), "turn": func(by):
					s.rumble = clampi(int(s.rumble) + by, 0, 10)
					main.rumble.sample(main.devices.last_source), "hint": _rumble_hint()},
				{"text": "SOUND", "value": "Off" if s.volume == 0 else str(int(s.volume)), "turn": func(by):
					s.volume = clampi(int(s.volume) + by, 0, 10)
					main.sounds.set_volume(s.volume), "hint": "Hits, steps and menus, 0 to 10"},
				{"text": "VOICES", "value": "Off" if s.voice_volume == 0 else str(int(s.voice_volume)), "turn": func(by):
					s.voice_volume = clampi(int(s.voice_volume) + by, 0, 10)
					main.sounds.voices.set_volume(s.voice_volume)
					main.sounds.voices.show_off(picks[0].id, "heavy"), "hint": "What the fighters say and shout, 0 to 10"},
				{"text": "MUSIC", "value": "Off" if s.music_volume == 0 else str(int(s.music_volume)), "turn": func(by):
					s.music_volume = clampi(int(s.music_volume) + by, 0, 10)
					main.music.set_volume(s.music_volume), "hint": "0 to 10"},
				{"text": "INPUT BUFFER", "value": "Off" if s.input_buffer_frames == 0 else "%d frames" % int(s.input_buffer_frames), "turn": func(by): s.input_buffer_frames = clampi(int(s.input_buffer_frames) + by, 0, 9),
					"hint": "A press this much too early still counts"},
				{"text": "TAP JUMP", "value": "On" if s.tap_jump else "Off", "turn": func(_by): s.tap_jump = not s.tap_jump, "hint": "Flick the stick up to jump"},
				{"text": "SLOW MOTION", "value": "On" if s.ko_slow_motion else "Off", "turn": func(_by): s.ko_slow_motion = not s.ko_slow_motion, "hint": "On the hit that wins the match, and on every KO hit in training"},
				{"text": "PICTURE", "go": go_to.bind("picture"), "hint": "Full screen, and how much work the picture is for this computer"},
				{"text": "DONE", "go": _back},
			]
		"picture":
			var s: Dictionary = main.data.settings
			var p: Dictionary = main.picture.now()
			var how: Dictionary = main.picture.how
			return [
				{"text": "FULL SCREEN", "value": "On" if main.is_full_screen() else "Off", "turn": func(_by): main.set_full_screen(not main.is_full_screen())},
				{"text": "QUALITY", "value": "Automatic, %s" % LEVEL_NAMES[s.picture_found].to_lower() if s.picture == "auto" else LEVEL_NAMES[s.picture], "turn": func(by):
					main.picture.choose(_after(main.picture.CHOICES, s.picture, by)), "hint": {"auto": "Goes down by itself if this computer cannot keep up", "own": "The four below, the way you had them"}.get(s.picture, "Sets the four below")},
				{"text": "SHARPNESS", "value": "%d%%" % int(p.sharpness), "turn": func(by): main.picture.change("sharpness", clampi(int(p.sharpness) + by * 10, int(how.least_sharpness), 100)),
					"hint": "Less is softer. Nothing makes the game faster on a weak computer"},
				{"text": "EDGES", "value": {"off": "Rough", "quick": "Quick", "2x": "Smooth", "4x": "Very smooth"}[p.edges], "turn": func(by): main.picture.change("edges", _after(how.edges.keys(), p.edges, by)), "hint": "How clean the outlines are"},
				{"text": "SHADOWS", "value": {"off": "Off", "plain": "Plain", "fine": "Fine"}[p.shadows], "turn": func(by): main.picture.change("shadows", _after(how.shadows.keys(), p.shadows, by)), "hint": "The shadows of fighters and stages"},
				{"text": "LIGHT", "value": {"off": "Plain", "glow": "With glow", "full": "With glow and depth"}[p.light], "turn": func(by): main.picture.change("light", _after(how.light.keys(), p.light, by)), "hint": "Glow around bright things, and darker corners"},
				{"text": "FRAME LIMIT", "value": "None" if s.frame_limit == 0 else "%d a second" % int(s.frame_limit), "turn": func(by):
					s.frame_limit = _after(how.frame_limits, float(s.frame_limit), by)
					main.picture.apply(), "hint": "Keeps a laptop cool and quiet. The game itself always runs at 60"},
				{"text": "WAIT FOR THE SCREEN", "value": "On" if s.vsync else "Off", "turn": func(_by):
					s.vsync = not s.vsync
					main.picture.apply(), "hint": "Off answers a little sooner, but the picture can tear"},
				{"text": "SMOOTH DRAWING", "value": "On" if s.interpolate_rendering else "Off", "turn": func(_by): s.interpolate_rendering = not s.interpolate_rendering, "hint": "For screens faster than 60 Hz. Adds up to one frame of delay"},
				{"text": "SHOW THE FRAME RATE", "value": "On" if s.show_frame_rate else "Off", "turn": func(_by): s.show_frame_rate = not s.show_frame_rate, "hint": "At the top right, also while playing. Under 60 the game may stutter"},
				{"text": "DONE", "go": _back},
			]
	return []


func _act_in_list(_who: int, what: String) -> void:
	# Whoever mashed through the end of a match should still see the results.
	if screen in ["results", "learned", "finale", "held"] and _screen_age < 0.7 or screen == "round" and _screen_age < (0.7 if main.solo.outcome else 0.25) or screen == "run" and _screen_age < (0.7 if main.solo.run.state.lost else 0.25):
		return
	var all := rows()
	var at: int = clampi(_row.get(screen, 0), 0, all.size() - 1)
	match what:
		"up", "down":
			_row[screen] = posmod(at + (1 if what == "down" else -1), all.size())
			_sound("move")
		"left", "right":
			if all[at].has("turn"):
				_pressed_at = _age
				all[at].turn.call(1 if what == "right" else -1)
				main.keep_choices()
				_sound("move")
		"ok":
			_pressed = _row_rects.get(at, Rect2())
			_pressed_at = _age
			_leads_back = all[at].text in BACKS
			if all[at].has("go"):
				_sound("ok")
				if all[at].get("line", "") in ["big", "kept"]:
					# The big ones hit harder.
					main.sounds.play("hit_light", -9.0)
				all[at].go.call()
				main.keep_choices()
			elif all[at].has("turn"):
				all[at].turn.call(1)
				main.keep_choices()
				_sound("move")
		"more":
			if screen in ["results", "tally"] and _can_watch() or survival_screens.can_watch() or target_screens.can_watch():
				_sound("ok")
				main.watch(main.replays.last, true)
		"back":
			match screen:
				"rules", "options", "picture", "online", "lessons", "solo", "training":
					_back()
				"learned":
					_sound("back")
					_to_lessons()
				"lobby":
					_sound("back")
					_close_lobby()
				"pause":
					resume()


func _back() -> void:
	_sound("back")
	if screen == "rules":
		main.online.tell_rules()
	var to: String = _from.get(screen, "title")
	if to == "":
		resume()
	else:
		_from_training = to == "training"
		open(to)


func resume() -> void:
	close()
	main.paused = false


## The one after this in a list that goes round.
static func _after(all: Array, one: Variant, by: int) -> Variant:
	return all[posmod(all.find(one) + by, all.size())]


func _rumble_hint() -> String:
	var who: int = main.devices.last_source
	if who == KEYS:
		return "How strongly a controller shakes, 0 to 10"
	return "How strongly your controller shakes, 0 to 10" if Input.has_joy_vibration(who) else "This controller has nothing in it that could shake"


## A team battle for two makes little sense. Two more join, and leave again if it was only a look.
func _turn_teams(_by: int) -> void:
	var r: Dictionary = main.rules
	r.teams = not r.teams
	if main.online.is_on():
		# There it is for as many as there are.
		return
	if r.teams:
		_were_two = many == 2
		many = MOST if _were_two else many
	elif _were_two:
		many = 2
	if picking_for == "versus" and _from.get("rules", "") == "select":
		seat(many)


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
	if r.teams:
		out = "Teams, %s, team damage %s" % [out[0].to_lower() + out.substr(1), "on" if r.team_damage else "off"]
	return out


# --- Lessons ---

func lesson_name(id: String) -> String:
	return main.book.lessons[id].name


## A lesson that is another one for each fighter has to be learned with each.
func _lesson_key(id: String) -> String:
	return id + ":" + lesson_fighter if main.book.lessons[id].steps is Dictionary else id


func is_learned(id: String) -> bool:
	return _lesson_key(id) in learned


## The first one still to do after the one that has just been taught, or else from the beginning. "" when all are done.
func _next_lesson() -> String:
	var order: Array = main.book.order
	var from: int = order.find(main.lesson.id) + 1 if main.lesson else 0
	for i in order.size():
		var id: String = order[(from + i) % order.size()]
		if not is_learned(id):
			return id
	return ""


func _teach(id: String) -> void:
	close()
	main.begin_lesson(id)


func _to_lessons() -> void:
	main.to_title()
	_from.training = "title"
	_from.lessons = "training"
	open("lessons")


## All steps are through.
func finish_lesson() -> void:
	var key := _lesson_key(main.lesson.id)
	if not main.lesson.skipped and not key in learned:
		learned.append(key)
	_sound("pick")
	open("learned")
	main.keep_choices()


# --- Replays ---

const TAPES_SHOWN := 8
const TAPE_HIGH := 59.0
## As in Replays.all().
var _tapes: Array = []
## The first one in sight.
var _tapes_from := 0
## The file that goes away with the next press.
var _doomed := ""
var _tape_note := ""


func _act_in_replays(what: String) -> void:
	var doomed := _doomed
	_doomed = ""
	if what == "back":
		_back()
		return
	if what == "folder":
		_sound("ok")
		main.replays.show_folder()
		return
	if _tapes.is_empty():
		return
	var at: int = clampi(_row.get("replays", 0), 0, _tapes.size() - 1)
	var tape: Dictionary = _tapes[at]
	_tape_note = ""
	match what:
		"up", "down":
			_row.replays = posmod(at + (1 if what == "down" else -1), _tapes.size())
			_sound("move")
		"left", "right":
			# A page at a time.
			_row.replays = clampi(at + (TAPES_SHOWN if what == "right" else -TAPES_SHOWN), 0, _tapes.size() - 1)
			_sound("move")
		"ok":
			if tape.trouble == "" and main.watch(tape.path):
				_sound("ok")
			else:
				_tape_note = tape.trouble if tape.trouble != "" else "This file cannot be read"
				_sound("back")
		"more":
			if not tape.head.is_empty() and main.replays.keep(tape.path, not tape.head.kept):
				tape.head.kept = not tape.head.kept
				_sound("pick" if tape.head.kept else "back")
		"delete":
			if doomed != tape.path:
				_doomed = tape.path
				_sound("move")
			else:
				main.replays.erase(tape.path)
				_tapes.remove_at(at)
				_row.replays = clampi(at, 0, maxi(_tapes.size() - 1, 0))
				_tape_note = "Deleted"
				_sound("back")


## A click chooses a replay, and one on the chosen one shows it. So the mouse can go down to the labels without choosing
## every other one on the way.
func _click_tape(i: int) -> void:
	if i == _row.get("replays", 0):
		act(KEYS, "ok")
		return
	_row.replays = i
	_doomed = ""
	_tape_note = ""
	_sound("move")


## Straight from the results. Online the others wait for our answer there, so that has to wait for the list.
func _can_watch() -> bool:
	return main.replays.last != "" and not main.online.is_on()


# --- Online: the lobby and its code ---

## In the order they come by with up and down.
const TURNING := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var _entry := {"letters": [], "at": 0}
var _copied := -99.0


func _copy(code: String) -> void:
	if code != "":
		DisplayServer.clipboard_set(code)
		_copied = _age


func _close_lobby() -> void:
	main.online.leave()
	main.online._say("")
	open("online")


func entered() -> String:
	return "".join(_entry.letters)


func _is_calling() -> bool:
	return main.online.state == "joining"


## A key, while a code is typed in. True if it was meant for the code.
func _type(event: InputEventKey) -> bool:
	if not event.pressed or _is_calling():
		return false
	if event.keycode == KEY_V and event.is_command_or_control_pressed():
		_paste()
		return true
	if event.keycode == KEY_BACKSPACE:
		# Empties this place, or the one before if there is nothing here.
		if _entry.letters[_entry.at] == "" and _entry.at > 0:
			_entry.at -= 1
		_entry.letters[_entry.at] = ""
		_sound("back")
		return true
	var letter := Code.tidy(char(event.unicode)) if event.unicode > 32 else ""
	if letter != "":
		_entry.letters[_entry.at] = letter
		_entry.at = mini(_entry.at + 1, Code.LENGTH - 1)
		main.online._say("")
		_sound("move")
	elif event.unicode > 32 and char(event.unicode).to_upper() in "O0I1":
		main.online._say("Codes never have an O, 0, I or 1 in them, as these look too much alike")
		_sound("back")
	# Every key with a letter on it is a letter here, also those that mean yes or back elsewhere.
	return event.unicode > 32 or event.keycode == KEY_SPACE


func _paste() -> void:
	var text := Code.tidy(DisplayServer.clipboard_get())
	if text == "":
		main.online._say("There is no code to paste")
		_sound("back")
		return
	for i in Code.LENGTH:
		_entry.letters[i] = text[i] if i < text.length() else ""
	_entry.at = mini(text.length(), Code.LENGTH - 1)
	main.online._say("")
	_sound("pick")


func _act_in_entry(what: String) -> void:
	# While we look for the lobby, only going back makes sense.
	var calling := _is_calling()
	match what:
		"left", "right":
			if not calling:
				_entry.at = posmod(_entry.at + (1 if what == "right" else -1), Code.LENGTH)
				_sound("move")
		"up", "down":
			if not calling:
				var was := TURNING.find(_entry.letters[_entry.at]) if _entry.letters[_entry.at] != "" else (-1 if what == "up" else 0)
				_entry.letters[_entry.at] = TURNING[posmod(was + (1 if what == "up" else -1), TURNING.length())]
				_sound("move")
		"ok":
			if calling:
				pass
			elif entered().length() < Code.LENGTH:
				_entry.at = maxi(_entry.letters.find(""), 0)
				_sound("move")
			else:
				_sound("ok")
				main.online.join(entered())
		"more":
			if not calling:
				_paste()
		"back":
			if calling:
				main.online.leave()
				_sound("back")
			else:
				main.online._say("")
				_back()


## The first friend is here, or a match is over: everybody chooses a fighter.
func meet_online() -> void:
	picking_for = "online"
	if main.mode != "title" or main.sightseeing:
		main.show_fight()
	open("select")


## Online, everybody on his seat: [{id, color, ready, team}, ...]. What we have chosen ourselves stays, and comes along if
## we sat somewhere else before.
func seat_friends(seats: Array, was := -1) -> void:
	var me: int = main.online.me
	var mine: Dictionary = picks[was if was >= 0 else me].duplicate()
	seat(seats.size())
	for i in seats.size():
		var p: Dictionary = picks[i]
		var s: Dictionary = mine if i == me else seats[i]
		if i != me and screen == "select" and (p.id != s.id or p.color != s.color or s.ready and not p.ready or _in_teams() and p.team != s.team):
			_sound("pick" if s.ready and not p.ready else "move")
		p.merge({"id": s.id, "color": s.color, "ready": s.ready, "team": s.team, "source": KEYS if i == me else AWAY}, true)
	if screen == "stage" and picking_for == "online" and not _can_begin():
		open("select")


## The host is alone again, and the lobby still open.
func wait_in_lobby() -> void:
	seat(2)
	if main.mode != "title" or main.sightseeing:
		main.show_fight()
	_from.online = "title"
	_from.lobby = "online"
	open("lobby")


## Back to those who play at this computer, once online play is over.
func sit_again(all: Array) -> void:
	picks = all.slice(0, 2)
	_spare = all.slice(2)


## A code in five boxes. at is the box that is being filled, or -1.
func _draw_code(middle: Vector2, letters: Array, at: int) -> void:
	var tall := 116.0
	var wide := tall * 0.80
	var gap := 12.0
	var left := middle.x - (wide * Code.LENGTH + gap * (Code.LENGTH - 1)) * 0.5
	for i in Code.LENGTH:
		var box := Rect2(left + i * (wide + gap), middle.y - tall * 0.5, wide, tall)
		Style.bar(self, box, Color(0.24, 0.24, 0.36, 0.98) if i == at else Color(0.10, 0.11, 0.19, 0.92), 6.0)
		if screen == "lobby":
			pointer.spot(box, _copy.bind(main.online.code))
		elif at >= 0:
			pointer.spot(box, func():
				_entry.at = i
				_sound("move"))
		if i == at:
			Style.frame(self, box, Style.GOLD.lerp(Color.WHITE, 0.3 + 0.3 * sin(_age * 7.0)), 3.0, 6.0)
		if i < letters.size() and letters[i] != "":
			Style.write(self, Vector2(box.get_center().x, middle.y + tall * 0.27), letters[i], int(tall * 0.72), Color.WHITE, 0.5, 4)


func _draw_note(at: Vector2, align := 0.5) -> void:
	if main.online.note != "":
		Style.write(self, at, main.online.note, 19, Style.GOOD if main.online.note_is_good else Style.HOT.lightened(0.25), align, 5, Style.plain())


func _dots() -> String:
	return ".".repeat(1 + int(_age * 2.5) % 3)


func _draw_lobby() -> void:
	var middle := size.x * 0.5
	Style.write(self, Vector2(middle, 112), "YOUR LOBBY", 56, Style.GOLD, 0.5, 8)
	Style.write(self, Vector2(middle, 166), "Give this code to your friends. Up to four can play together", 21, Color.WHITE, 0.5, 5, Style.plain())
	_draw_code(Vector2(middle, 248), Array(main.online.code.split("")), -1)
	if _age - _copied < 2.5:
		Style.write(self, Vector2(middle, 346), "Copied", 21, Style.GOOD, 0.5, 5, Style.plain())
	elif not main.online.note_is_good:
		Style.write(self, Vector2(middle, 346), "Waiting for your friends" + _dots(), 21, Style.DIM, 0.5, 5, Style.plain())
	_draw_note(Vector2(middle, 382))
	_draw_rows(Vector2(middle - 260, 418), 520.0, 50.0, 25)
	var all := rows()
	Style.write(self, Vector2(middle, 418 + all.size() * 50.0 + 26), all[clampi(_row.get(screen, 0), 0, all.size() - 1)].get("hint", ""), 16, Style.DIM, 0.5, 4, Style.plain())
	Style.write(self, Vector2(middle, size.y - 58), "Whoever has the code can join, and then knows the internet address of your home. Only give it to people you trust.", 15, Style.DIM, 0.5, 4, Style.plain())
	_foot("{choose}  Choose     {ok}  Pick     {back}  Close the lobby")


func _draw_entry() -> void:
	var middle := size.x * 0.5
	var calling := _is_calling()
	Style.write(self, Vector2(middle, 112), "JOIN A LOBBY", 56, Style.GOLD, 0.5, 8)
	Style.write(self, Vector2(middle, 166), "Enter the code your friend has given you", 21, Color.WHITE, 0.5, 5, Style.plain())
	_draw_code(Vector2(middle, 248), _entry.letters, -1 if calling else _entry.at)
	if not calling:
		# Also for somebody with a controller in hand: a keyboard is quicker.
		Style.write(self, Vector2(middle, 346), "Type it on the keyboard, or paste it with Ctrl+V", 21, Color.WHITE, 0.5, 5, Style.plain())
		_draw_note(Vector2(middle, 390))
		_foot("{steer}  Choose     {more}  Paste     {ok}  %s     {back}  Back" % ("Join" if entered().length() == Code.LENGTH else "Next"))
		return
	var finder = main.online.finder
	var found: bool = finder != null and finder.is_found or main.online.link.state == "joined"
	var waits: bool = main.online.waiting > 0
	Style.write(self, Vector2(middle, 352), ("You are in" if waits else "Lobby found, connecting" + _dots() if found else "Looking for the lobby" + _dots()), 26, Style.GOOD if found else Color.WHITE, 0.5, 5)
	if waits:
		Style.write(self, Vector2(middle, 390), "They are in the middle of a match. You can choose your fighter as soon as they go back to the select" + _dots(), 19, Color.WHITE, 0.5, 5, Style.plain())
	if finder != null and finder.is_blocked():
		Style.bar(self, Rect2(middle - 430, 396, 860, 104), Color(Style.DARK, 0.88))
		Style.write(self, Vector2(middle, 432), "NO WAY THROUGH YET", 26, Style.GOLD, 0.5, 5)
		Style.write(self, Vector2(middle, 463), "The routers do not let the two games talk to each other. Try it the other way round:", 17, Color.WHITE, 0.5, 0, Style.plain())
		Style.write(self, Vector2(middle, 486), "you make a lobby, and your friend joins.", 17, Color.WHITE, 0.5, 0, Style.plain())
	_foot("{back}  Stop")


# --- Fighter select ---

func pick_fighters(kind: String) -> void:
	if main.mode != "title":
		main.to_title()
	picking_for = kind
	seat(many if kind == "versus" else 1 if _is_alone() else 2)
	if kind == "training":
		picks[1].source = CPU
	open("select")


## This many are going to fight. New ones are computers, until somebody takes their place.
func seat(count: int) -> void:
	while picks.size() > count:
		_spare.push_front(picks.pop_back())
	while picks.size() < count:
		var p: Dictionary = _spare.pop_front()
		p.merge({"source": CPU, "ready": false, "team": smaller_team(picks)}, true)
		picks.append(p)
	_fill_teams()
	main.portraits.rest(count)


# --- Teams ---

func _in_teams() -> bool:
	return main.rules.teams and picking_for != "training" and not _is_alone()


## Is this for one of the solo modes?
func _is_alone() -> bool:
	return picking_for in ["solo", "survival", "targets"]


## The one with fewer of these on it, or red.
static func smaller_team(who: Array) -> int:
	return int(who.filter(func(p): return p.team == 1).size() < who.filter(func(p): return p.team == 0).size())


## Is there somebody on each side?
func teams_fit() -> bool:
	return range(1, picks.size()).any(func(i): return picks[i].team != picks[0].team)


## Nobody is left on one side: the last computer goes there, or else the last one of all.
func _fill_teams() -> void:
	if not teams_fit() and picks.size() > 1:
		var at := picks.rfind_custom(func(p): return p.source == CPU)
		picks[at if at > 0 else -1].team = 1 - picks[0].team


## Changes sides. If that leaves a side empty, or takes a person out of even teams, a computer from over there trades places.
func _change_team(side: int) -> void:
	var from: int = picks[side].team
	var had: int = picks.filter(func(p): return p.team == from).size()
	picks[side].team = 1 - from
	if picking_for == "online":
		# The others choose for themselves.
		return
	if picks.size() == 2:
		picks[1 - side].team = from
	elif had == 1 or had * 2 == picks.size() and picks[side].source != CPU:
		var over_there := range(picks.size()).filter(func(i): return i != side and picks[i].source == CPU and picks[i].team == 1 - from)
		if over_there:
			picks[over_there[-1]].team = from


## In a team battle the colour of his side.
func color_of(i: int) -> Color:
	return Style.TEAM[picks[i].team] if _in_teams() else Style.PLAYER[i]


## Who stands where from left to right: teammates side by side, the red ones first.
func _in_order() -> Array:
	var all := range(picks.size())
	return all.filter(func(i): return picks[i].team == 0) + all.filter(func(i): return picks[i].team == 1) if _in_teams() else all


## Those who play and those who sit out, in the order they come in.
func everyone() -> Array:
	return picks + _spare


func _change_count(by: int) -> void:
	if by > 0 and picks.size() < MOST:
		seat(picks.size() + 1)
		_sound("ok")
	elif by < 0 and picks.size() > 2 and _is_computer_there():
		# The last computer goes. People leave by themselves.
		var at := picks.rfind_custom(func(p): return p.source == CPU)
		_spare.push_front(picks.pop_at(at))
		_fill_teams()
		main.portraits.rest(picks.size())
		_sound("back")
	many = picks.size()
	_were_two = false


func _is_computer_there() -> bool:
	return picks.any(func(p): return p.source == CPU)


func _all_ready() -> bool:
	return picks.all(func(p): return p.ready)


func _can_begin() -> bool:
	return _all_ready() and (teams_fit() or not _in_teams())


## Somebody new takes the place of a computer, or one that is still free. If there is none, he gets the one of a controller
## that was pulled out, or of the keyboard.
func _join(who: int) -> void:
	var at := picks.find_custom(func(p): return p.source == CPU)
	if at < 0 and picks.size() < MOST:
		_change_count(1)
		at = picks.size() - 1
	if at < 0:
		at = picks.find_custom(func(p): return not _is_there(p.source))
	if at < 0:
		at = picks.find_custom(func(p): return p.source == KEYS and not p.ready)
	if at < 0:
		return
	picks[at].source = who
	picks[at].ready = false
	_sound("ok")


## A controller has been pulled out. A computer takes over, but for the first one.
func unplugged(who: int) -> void:
	for p in picks.slice(1):
		if screen == "select" and p.source == who:
			p.merge({"source": CPU, "ready": false}, true)


## Whoever opens the select first plays on the left. Every other controller that presses ok joins.
func _act_in_select(who: int, what: String) -> void:
	var side := _side_of(who)
	if side < 0:
		if not _touched or what == "ok" and not _is_there(picks[0].source):
			picks[0].source = who
			_touched = true
			_act_in_select(who, what)
		elif what == "ok":
			_join(who)
		return
	_touched = true
	var p: Dictionary = picks[side]
	var roster: Array = main.data.settings.roster
	match what:
		"left", "right":
			if not p.ready:
				_take_fighter(side, roster[posmod(roster.find(p.id) + (1 if what == "right" else -1), roster.size())])
		"color", "color_back":
			if not p.ready:
				p.color = Colors.next(p.id, worn()[side], 1 if what == "color" else -1, _taken(side))
				_sound("move")
		"team":
			_change_team(side)
			_sound("move")
		"add", "remove":
			if picking_for == "versus":
				_change_count(1 if what == "add" else -1)
			elif picking_for == "online" and what == "add":
				_copy(main.online.code)
				_sound("ok")
		"up", "down":
			if not p.ready and p.source == CPU and picking_for == "versus":
				p.level = clampi(p.level + (1 if what == "up" else -1), 1, MOST_LEVEL)
				_sound("move")
			elif not p.ready and picking_for == "solo":
				# They stand below each other, the hardest one at the bottom.
				main.solo.turn_difficulty(1 if what == "down" else -1)
				_sound("move")
		"ok":
			if _all_ready():
				if picking_for == "solo":
					_sound("ok")
					main.solo.begin(p.id, p.color)
					run_screens.to_map()
				elif picking_for == "survival":
					_sound("ok")
					main.solo.begin_survival(p.id, p.color)
					survival_screens.to_round()
				elif picking_for == "targets":
					_sound("ok")
					go_to("course")
				elif not _can_begin():
					_sound("back")
				elif picking_for != "online" or main.online.is_host():
					_sound("ok")
					go_to("stage")
			elif not p.ready:
				# From now on it is his, and the other one has to look for something else.
				p.color = worn()[side]
				p.ready = true
				_sound("pick")
				main.portraits.live(side, p.id, p.color)
				main.portraits.show_off(side)
				main.sounds.voices.show_off(p.id, "pick", side)
		"back":
			_sound("back")
			_step_back(who, side)
		"more":
			if picking_for == "versus" or picking_for == "online" and main.online.is_host():
				_sound("ok")
				go_to("rules")
	if picking_for == "online" and screen == "select":
		main.online.tell_pick()


func _take_fighter(side: int, id: String) -> void:
	var p: Dictionary = picks[side]
	_wore[side][p.id] = p.color
	p.id = id
	p.color = _wore[side].get(id, 0)
	_sound("move")


## The mouse is on one of the faces: he is shown, for whoever chooses right now.
func _look_at_fighter(id: String) -> void:
	var side := _side_of(mouse_source())
	if side >= 0 and not picks[side].ready and picks[side].id != id:
		_take_fighter(side, id)
		if picking_for == "online":
			main.online.tell_pick()


## A click on a face picks him. If everybody has one already, the last one takes this one instead.
func _click_fighter(id: String) -> void:
	var who := mouse_source()
	if _side_of(who) < 0 and not _touched:
		picks[0].source = who
	_touched = true
	var side := _side_of(who)
	if side < 0:
		return
	picks[side].ready = false
	if picks[side].id != id:
		_take_fighter(side, id)
	act(who, "ok")


## A click on a panel opens that choice again.
func _click_side(i: int) -> void:
	if picks[i].ready and (i == main.online.me if picking_for == "online" else picks[i].source in [CPU, mouse_source()]):
		picks[i].ready = false
		_sound("back")
		if picking_for == "online":
			main.online.tell_pick()


func _click_color(i: int, n: int) -> void:
	if i == _side_of(mouse_source()) and not picks[i].ready and not n in _taken(i):
		picks[i].color = n
		_sound("move")
		if picking_for == "online":
			main.online.tell_pick()


## The colours everyone is shown in, and will wear.
func worn() -> Array:
	return Colors.apart(picks)


## What others who picked the same fighter have on.
func _taken(side: int) -> Array:
	var on := worn()
	return range(picks.size()).filter(func(i): return i != side and picks[i].id == picks[side].id).map(func(i): return on[i])


## Has the skins at hand that one press leads to. A friend's presses are not ours to guess.
func _prepare_colors() -> void:
	var on := worn()
	for i in MOST:
		var paths := []
		if i < picks.size() and not picks[i].ready and picks[i].source != AWAY and not (i > 1 and _is_waiting(i)):
			var id: String = picks[i].id
			var taken := _taken(i)
			# The one he has on as well: it is the way back after the next press.
			paths = [on[i], Colors.next(id, on[i], 1, taken), Colors.next(id, on[i], -1, taken)].map(func(n): return Colors.skin(id, n))
		main.portraits.keep_near(i, paths)


## Has anybody used the select since the game started? Until then the left side is up for grabs.
var _touched := false


## The one this controller moves now, or -1. Player one also picks for the computers, once his own is fixed.
func _side_of(who: int) -> int:
	if picking_for == "online":
		# Everything plugged in here works for the one who sits here.
		return main.online.me
	if _is_alone():
		return 0
	var at := picks.find_custom(func(p): return p.source == who)
	return _computer_to_pick() if at == 0 and picks[0].ready and _is_computer_there() else at


## The first computer without a fighter, or else the last one.
func _computer_to_pick() -> int:
	var open_ := picks.find_custom(func(p): return p.source == CPU and not p.ready)
	return open_ if open_ >= 0 else picks.rfind_custom(func(p): return p.source == CPU)


func _step_back(_who: int, side: int) -> void:
	if picks[side].source == CPU:
		if not picks[side].ready:
			# This one has not begun yet. The one before him opens up again: a computer, or else his own.
			side = maxi(picks.rfind_custom(func(p): return p.source == CPU and p.ready, side), 0)
		picks[side].ready = false
	elif picks[side].ready:
		picks[side].ready = false
	elif picking_for == "online":
		main.online.leave()
		main.online._say("You have left the lobby")
		_from.online = "title"
		open("online")
	elif side > 0:
		# Leaves, and the computer takes over again.
		picks[side].source = CPU
	else:
		# Next time the left one is up for grabs again.
		_touched = false
		if _is_alone():
			open("solo")
		elif picking_for == "training":
			_from.training = "title"
			_from_training = true
			open("training")
		else:
			main.to_title()


## Which gamepads are plugged in. Tests, which cannot plug in any, put their own list here.
var gamepads: Callable = Input.get_connected_joypads


## A keyboard always is. A gamepad only while it is plugged in.
func _is_there(source: int) -> bool:
	return source == KEYS or source in gamepads.call()


# --- Stage select ---

## The next view of the real stage, when it is left to chance, comes after this long. In seconds.
const GLANCE := 1.6

var _stage_at := 0
var _glance := 0.0
## Another stage for the next match of a set that goes on.
var _same_set := false


## All of them, and "" for any.
func _stages() -> Array:
	return main.data.settings.stages + [""]


## From the pause menu or the results, with the same fighters.
func change_stage() -> void:
	_same_set = screen == "results" and _set_goes_on()
	picking_for = main.mode
	if main.mode == "training":
		for i in main.world.fighters.size():
			picks[i].id = main.world.fighters[i].character.id
			picks[i].color = main.colors[i]
	_from.stage = "select"
	open("stage")


## The chosen stage itself is the picture behind the menu.
func _look_at_stage() -> void:
	var id: String = _stages()[_stage_at]
	_glance = GLANCE
	if id == "":
		var all: Array = main.data.settings.stages
		id = all[posmod(all.find(main.data.stage.id) + 1, all.size())]
	if not main.sightseeing or main.data.stage.id != id:
		main.show_stage(id)


func _act_in_stage(_who: int, what: String) -> void:
	match what:
		"left", "right":
			_stage_at = posmod(_stage_at + (1 if what == "right" else -1), _stages().size())
			_look_at_stage()
			_sound("move")
		"ok":
			main.stage_choice = _stages()[_stage_at]
			main.keep_choices()
			_sound("pick")
			_begin()
		"back":
			_back()


## A click on a card chooses it, and one on the chosen card begins.
func _click_stage(i: int) -> void:
	if i == _stage_at:
		act(KEYS, "ok")
		return
	_stage_at = i
	_look_at_stage()
	_sound("move")


func _begin() -> void:
	close()
	if picking_for == "training":
		main.begin_training(picks[0].id, picks[1].id, worn())
	elif picking_for == "online":
		main.online.start(true)
	elif _same_set:
		main.rematch()
	else:
		main.begin_versus(picks)


## Name and line of a stage, and its picture. They never change, so they are read once.
var _cards := {}


func _card_of(id: String) -> Dictionary:
	if not _cards.has(id):
		if id == "":
			_cards[id] = {"name": "Random", "about": "Any of them, and never the same one twice in a row"}
		else:
			var s: Dictionary = main.data.load_stage(id)
			_cards[id] = {"name": s.name, "about": s.about, "picture": load("res://models/%s_card.png" % id)}
	return _cards[id]


func _draw_stage() -> void:
	var dark := Color(0.02, 0.02, 0.06, 0.88)
	var none := Color(dark, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 150), Vector2(0, 150)]), PackedColorArray([dark, dark, none, none]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y - 330), Vector2(size.x, size.y - 330), size, Vector2(0, size.y)]), PackedColorArray([none, none, dark, dark]))
	Style.write(self, Vector2(size.x * 0.5, 54), "CHOOSE THE STAGE", 38, Style.GOLD, 0.5, 6)
	# Who is going to meet there. Between two, the middle is between them.
	var order := _in_order()
	var names := order.map(func(i): return main.fighter_name(picks[i].id).to_upper())
	var widths := names.map(func(n): return Style.width(n, 20))
	var x: float = size.x * 0.5 - 24.0 - widths[0] if picks.size() == 2 else (size.x - widths.reduce(func(a, b): return a + b) - 48.0 * (picks.size() - 1)) * 0.5
	for n in order.size():
		if n > 0:
			var mates: bool = _in_teams() and picks[order[n]].team == picks[order[n - 1]].team
			Style.write(self, Vector2(x + 24.0, 83), "AND" if mates else "VS", 15, Style.DIM, 0.5, 5)
			x += 48.0
		Style.write(self, Vector2(x, 84), names[n], 20, color_of(order[n]), 0.0, 5)
		x += widths[n]
	var all := _stages()
	var chosen := _card_of(all[_stage_at])
	Style.write(self, Vector2(size.x * 0.5, size.y - 254), chosen.name.to_upper(), 50, Color.WHITE, 0.5, 9)
	Style.write(self, Vector2(size.x * 0.5, size.y - 226), chosen.about, 17, Style.DIM.lightened(0.3), 0.5, 5, Style.plain())
	var wide := minf(232.0, (size.x - 80.0) / all.size())
	var card := Vector2(wide - 26.0, (wide - 26.0) * 9.0 / 16.0)
	for i in all.size():
		var on: bool = i == _stage_at
		var info := _card_of(all[i])
		var middle := Vector2(size.x * 0.5 + (i - (all.size() - 1) * 0.5) * wide, size.y - 136.0)
		var r := Rect2(middle - card * 0.5, card).grow(6.0 if on else 0.0)
		draw_rect(r.grow(3.0), Color(0.05, 0.05, 0.10, 0.95))
		if info.has("picture"):
			draw_texture_rect(info.picture, r, false, Color.WHITE if on else Color(0.62, 0.62, 0.70))
		else:
			draw_rect(r, Color(0.16, 0.17, 0.28) if on else Color(0.10, 0.11, 0.19))
			Style.write(self, middle + Vector2(0, 27), "?", 74, Style.GOLD if on else Style.DIM, 0.5, 8)
		if on:
			draw_rect(r.grow(3.0), Style.GOLD.lerp(Color.WHITE, 0.25 + 0.25 * sin(_age * 6.0)), false, 3.0)
		Style.write(self, Vector2(middle.x, size.y - 51.0), info.name.to_upper(), 17, Style.GOLD if on else Style.DIM, 0.5, 5)
		pointer.spot(r.grow_individual(4.0, 4.0, 4.0, 28.0), _click_stage.bind(i))
	_foot("{turn}  Choose     {ok}  %s     {back}  Back" % ("Start" if picking_for == "training" else "Fight"))


# --- Changing the controls ---

const BIND_TABS := {"keyboard": "KEYBOARD", "controller_1": "CONTROLLER 1", "controller_2": "CONTROLLER 2", "controller_3": "CONTROLLER 3", "controller_4": "CONTROLLER 4", "training": "TRAINING KEYS"}
const BIND_NAMES := {"left": "Left", "right": "Right", "up": "Up", "down": "Down", "attack": "Attack", "special": "Special", "jump": "Jump",
	"shield": "Shield", "grab": "Grab", "smash": "Smash, with a direction", "half": "Half tilt, held", "pause": "Pause", "menu": "Menu, in training", "step": "Next frame, in training",
	"reset": "Start positions", "dummy": "Dummy", "character": "Next fighter", "second": "Second player", "boxes": "Boxes", "state": "State", "input": "Input",
	"report": "Last hit", "editor": "Value editor", "buffer": "Input buffer", "tap_jump": "Tap jump", "smooth": "Smooth drawing", "help": "Controls"}
## This long to press something before everything stays as it was, in seconds.
const LISTEN := 5.0

## set is the open tab. Row 0 is the tabs, then the actions, then "usual" and "done". listen is the time left to press something.
var _bind := {"set": "keyboard", "row": 0, "slot": 0, "listen": 0.0, "note": ""}


## Opens on the page of whoever asks.
func change_controls(who: int) -> void:
	_bind.set = main.devices.set_of(who)
	go_to("bind")


func _bind_actions() -> Array:
	return main.controls.sets[_bind.set].keys()


func _bind_rows() -> int:
	return _bind_actions().size() + 3


func _bind_slots() -> int:
	return main.controls.sets[_bind.set].values()[0].size()


## The action of the chosen row, or "" on the tabs and the last two rows.
func _bound_action() -> String:
	var all := _bind_actions()
	return all[_bind.row - 1] if _bind.row >= 1 and _bind.row <= all.size() else ""


func _act_in_bind(_who: int, what: String) -> void:
	var action := _bound_action()
	match what:
		"up", "down":
			_bind.row = posmod(_bind.row + (1 if what == "down" else -1), _bind_rows())
			_bind.note = ""
			_sound("move")
		"left", "right":
			var by := 1 if what == "right" else -1
			if _bind.row == 0:
				_bind.set = Controls.SETS[posmod(Controls.SETS.find(_bind.set) + by, Controls.SETS.size())]
				_bind.slot = 0
				_bind.note = ""
				_sound("move")
			elif action != "" and _bind_slots() > 1:
				_bind.slot = posmod(_bind.slot + by, _bind_slots())
				_sound("move")
		"ok":
			if action != "":
				_listen()
			elif _bind.row == _bind_rows() - 2:
				main.controls.reset(_bind.set)
				main.keep_choices()
				_bind.note = "Everything on this page is as it was in the beginning"
				_sound("ok")
			elif _bind.row == _bind_rows() - 1:
				_back()
		"more":
			if action != "" and main.controls.sets[_bind.set][action][_bind.slot] != "":
				if main.controls.clear(_bind.set, action, _bind.slot):
					main.keep_choices()
					_bind.note = "" if main.controls.names(_bind.set, action) else "Nothing does %s now" % _spoken(action)
					_sound("back")
				else:
					_bind.note = "One button has to stay for Pause"
		"back":
			_back()


func _click_page(n: int) -> void:
	_bind.merge({"set": Controls.SETS[n], "row": 0, "slot": 0, "note": ""}, true)
	_sound("move")


func _look_at_bind(row: int, slot: int) -> void:
	if _bind.row != row or slot >= 0 and _bind.slot != slot:
		_bind.row = row
		_bind.slot = maxi(slot, 0)
		_bind.note = ""
		_sound("move")


func _click_bind(row: int, slot: int) -> void:
	_bind.row = row
	_bind.slot = slot
	act(KEYS, "ok")


## In the middle of a sentence.
func _spoken(action: String) -> String:
	return BIND_NAMES[action].get_slice(",", 0)


## The gamepad this page belongs to, or KEYS. -2 if it is not plugged in.
func _bind_source() -> int:
	if not Controls.is_controller(_bind.set):
		return KEYS
	for device in Input.get_connected_joypads():
		if main.devices.set_of(device) == _bind.set:
			return device
	return -2


func _listen() -> void:
	if _bind_source() == -2:
		_bind.note = "Plug this controller in first"
		_sound("back")
		return
	_bind.listen = LISTEN
	_bind.note = ""
	_sound("ok")


## The next press belongs to the chosen slot. Escape leaves it as it is.
func _hear(who: int, name: String) -> void:
	if who == KEYS and name == "Escape":
		_bind.listen = 0.0
		_sound("back")
	elif main.devices.set_of(who) != ("keyboard" if _bind.set == "training" else _bind.set):
		_bind.note = "Press it on the keyboard" if not Controls.is_controller(_bind.set) else "Press it on controller %s" % _bind.set.right(1)
	else:
		_give(name)
	# Whatever is held down now does not move the menu.
	for source in Input.get_connected_joypads() + [KEYS]:
		_held[source] = [_way_held(source), 999.0]


func _give(name: String) -> void:
	var action := _bound_action()
	var said: Dictionary = main.controls.bind(_bind.set, action, _bind.slot, name)
	var icon := "{=%s}" % name
	_bind.listen = 0.0
	_sound("pick" if said.done else "back")
	if said.done:
		_bind.note = "%s  is %s now" % [icon, _spoken(action)]
		if said.has("other"):
			_bind.note += ".  %s has  {=%s}" % [_spoken(said.other), said.now] if said.now != "" else ".  It was %s before" % _spoken(said.other)
		main.keep_choices()
	else:
		_bind.note = {"reserved": "%s  cannot be used" % icon, "taken": "%s  is needed to play, for %s" % [icon, _spoken(said.get("other", action))],
			"needed": "%s  is the only button for Pause" % icon}[said.why]


func _draw_bind() -> void:
	var set_: String = _bind.set
	var controller := Controls.is_controller(set_)
	var from := _bind_source()
	var look: String = "keys" if not controller else main.prompts.style(from if from >= 0 else main.prompts.some_controller())
	var lit := Color(0.07, 0.06, 0.10)
	Style.write(self, Vector2(70, 74), "CHANGE CONTROLS", 46, Style.GOLD, 0.0, 8)
	Help._draw_tabs(self, BIND_TABS.values(), Controls.SETS.find(set_), 96.0, _bind.row == 0)
	var tabs := Help.tabs(BIND_TABS.values(), 96.0)
	for n in tabs.size():
		pointer.spot(tabs[n], _click_page.bind(n))
	var actions := _bind_actions()
	var step := minf(40.0, (size.y - 144.0 - 96.0) / (actions.size() + 2))
	var letters := int(step * 0.52)
	var wide := 760.0
	for i in actions.size() + 2:
		var on: bool = _bind.row == i + 1
		var y := 144.0 + i * step
		var r := Rect2(70.0 + (12.0 if on else 0.0), y, wide, step - 5.0)
		var base := y + (step - 5.0) * 0.5 + letters * 0.36
		pointer.spot(r, _click_bind.bind(i + 1, 0), _look_at_bind.bind(i + 1, -1))
		if i >= actions.size():
			Style.bar(self, r, Color(Style.GOLD, 0.95) if on else Color(0.10, 0.11, 0.19, 0.55))
			Style.write(self, Vector2(r.position.x + 26, base), "BACK TO THE USUAL CONTROLS" if i == actions.size() else "DONE", letters + 1, lit if on else Color.WHITE)
			continue
		Style.bar(self, r, Color(0.24, 0.24, 0.36, 0.98) if on else Color(0.10, 0.11, 0.19, 0.82))
		Style.write(self, Vector2(r.position.x + 26, base), _spoken(actions[i]) if set_ == "training" else BIND_NAMES[actions[i]], letters, Color.WHITE, 0.0, 0, Style.plain())
		var row: Array = main.controls.sets[set_][actions[i]]
		for slot in row.size():
			var cell := Rect2(r.position.x + 370.0 + slot * 128.0, y + 2.0, 120.0, step - 9.0)
			var here: bool = on and slot == _bind.slot
			var asking: bool = here and _bind.listen > 0.0
			Style.bar(self, cell, Color(Style.HOT, 0.55 + 0.35 * sin(_age * 9.0)) if asking else Color(0.03, 0.04, 0.08, 0.80), 6.0)
			pointer.spot(cell, _click_bind.bind(i + 1, slot), _look_at_bind.bind(i + 1, slot))
			if here:
				Style.frame(self, cell, Style.GOLD, 2.5, 6.0)
			if not asking:
				var high := step - 12.0
				var name: String = row[slot]
				var held: bool = name != "" and from != -2 and main.devices.is_down(from, name)
				Icons.put(self, Vector2(cell.get_center().x + 3.0 - Icons.wide(name, high, look) * 0.5, cell.get_center().y), name, high, look, 0.45 if controller and from == -2 else 1.0, held)
	_draw_bind_side(wide, from)
	if _bind.listen > 0.0:
		_draw_listening(from)
	var foot := "{steer}  Choose     {ok}  Change     {more}  Empty     {back}  Back"
	if _bind.row == 0:
		foot = "{turn}  Page     {choose}  Choose     {back}  Back"
	elif _bound_action() == "":
		foot = "{choose}  Choose     {ok}  Pick     {back}  Back"
	_foot("" if _bind.listen > 0.0 else foot)


## Beside the list: what just happened, or what the page is about.
func _draw_bind_side(wide: float, from: int) -> void:
	var left := 70.0 + wide + 54.0
	var lines: Array = {
		"keyboard": ["Arrows and {=Enter} always work in menus,", "and {=Escape} always opens one.", "", "A key that is already in use", "trades places, so none is lost."],
		"training": ["Only in training, on the keyboard.", "", "A key you need to play", "cannot be used here."],
	}.get(_bind.set, ["The left stick always moves,", "and the right stick is for smashes.", "", "A button that is already in use", "trades places, so none is lost."])
	if from == -2:
		lines = ["Not plugged in right now.", ""] + lines
	for i in lines.size():
		main.prompts.write(self, Vector2(left, 170.0 + i * 27.0), lines[i], 15, Style.DIM, 0.0, KEYS)
	if _bind.note != "":
		main.prompts.write(self, Vector2(74, size.y - 58.0), _bind.note, 18, Style.GOLD, 0.0, from if from >= 0 else KEYS)


func _draw_listening(from: int) -> void:
	var box := Rect2(size.x * 0.5 - 300, size.y * 0.5 - 80, 600, 150)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05, 0.55))
	Style.bar(self, box, Color(Style.DARK, 0.96))
	Style.frame(self, box, Style.GOLD, 3.0)
	Style.write(self, Vector2(size.x * 0.5, box.position.y + 58), BIND_NAMES[_bound_action()].get_slice(",", 0).to_upper(), 42, Style.GOLD, 0.5, 6)
	Style.write(self, Vector2(size.x * 0.5, box.position.y + 90), "Press a key" if from == KEYS else "Press a button", 20, Color.WHITE, 0.5, 0, Style.plain())
	main.prompts.write(self, Vector2(size.x * 0.5, box.position.y + 120), _bind.note if _bind.note != "" else "{=Escape}  Leaves it as it is", 15, Style.DIM, 0.5, KEYS)
	Style.bar(self, Rect2(box.position.x + 12, box.end.y - 12, (box.size.x - 24) * clampf(_bind.listen / LISTEN, 0.0, 1.0), 5), Style.GOLD, 1.0)


# --- Results ---

func _set_goes_on() -> bool:
	return _needed() > 1 and main.wins.max() < _needed()


func _read_result() -> Dictionary:
	var v = main.world.versus
	var out := {"winner": v.winner, "sides": [], "played": v.played, "by": v.ended_by, "teams": v.in_teams(), "own": v.in_teams() and v.rules.team_damage}
	for f in main.world.fighters:
		var i: int = f.index
		out.sides.append({"name": f.character.name, "id": f.character.id, "stocks": v.stocks[i], "points": v.points(i), "endless": v.endless(), "percent": f.percent, "tally": v.tally[i], "wins": main.wins[i], "place": v.places[i], "team": v.team[i]})
	return out


# --- Drawing ---

## Is the fight behind the menu out of focus?
func is_blurred() -> bool:
	return _behind != null and _behind.visible


func _draw() -> void:
	pointer.begin()
	_draw_screen()
	pointer.draw()


func _draw_screen() -> void:
	if screen in QUIET and not _behind.visible:
		_shade(0.40)
	match screen:
		"opening":
			title_screen.draw_opening()
		"title":
			title_screen.draw()
		"training":
			title_screen.draw_list("TRAINING")
			_foot("{choose}  Choose     {ok}  Pick     {back}  Back")
		"pause":
			_shade(0.62)
			_draw_list("THE MATCH GOES ON" if main.online.is_on() else "PAUSED", Vector2(size.x * 0.5 - 210, 190), 420.0)
			_foot("{choose}  Choose     {ok}  Pick     {back}  Back to the game")
		"online":
			title_screen.draw_list("ONLINE")
			var lines := _in_lines(main.online.note, 19, 500.0)
			for n in lines.size():
				Style.write(self, Vector2(title_screen.LEFT + 4, 588.0 + n * 25.0), lines[n], 19, Style.GOOD if main.online.note_is_good else Style.HOT.lightened(0.25), 0.0, 5, Style.plain())
			_foot("{choose}  Choose     {ok}  Pick     {back}  Back")
		"lobby":
			_shade(0.86)
			_draw_lobby()
		"join":
			_shade(0.86)
			_draw_entry()
		"lessons":
			title_screen.draw_list("LESSONS", 45.0)
			_foot("{choose}  Choose     {turn}  Change the fighter     {ok}  Start     {back}  Back" if _row.get(screen, 0) == 0 else "{choose}  Choose     {ok}  Start     {back}  Back")
		"learned":
			_shade(0.55)
			Style.write(self, Vector2(size.x * 0.5 - 208, 168), lesson_name(main.lesson.id).to_upper() if main.lesson else "", 30, Color.WHITE, 0.0, 7)
			_draw_list("LESSON OVER" if main.lesson and main.lesson.skipped else "LESSON DONE", Vector2(size.x * 0.5 - 210, 252), 420.0)
			_foot("{choose}  Choose     {ok}  Pick     {back}  All lessons")
		"replays":
			_shade(0.86)
			_draw_replays()
		"watch":
			main.playback.draw(self)
		"rules", "options":
			_shade(0.80)
			_draw_list(screen.to_upper(), Vector2(size.x * 0.5 - 330, 130), 660.0)
			_foot("{choose}  Choose     {turn}  Change     {back}  Back")
		"picture":
			# On the left, so that the rest shows what every row does.
			_shade_left()
			_draw_list("PICTURE", Vector2(64, 104), 520.0)
			_foot("{choose}  Choose     {turn}  Change     {back}  Back")
		"controls":
			_shade(0.88)
			var pages := Help.tabs(Help.PAGES.map(func(p): return p.name), 110.0)
			for n in pages.size():
				pointer.spot(pages[n], func():
					main.help.page = n
					_sound("move"))
			_foot("{turn}  Page     {ok}  Change the controls     {back}  Back")
		"bind":
			_shade(0.88)
			_draw_bind()
		"select":
			_draw_select()
		"stage":
			_draw_stage()
		"results":
			_draw_results()
		"solo":
			title_screen.draw_list("SOLO")
			_foot("{choose}  Choose     {ok}  Pick     {back}  Back")
		"run", "scene", "tally", "finale", "scores":
			run_screens.draw(screen, _screen_age)
		"round", "held":
			survival_screens.draw(screen, _screen_age)
		"course", "cleared":
			target_screens.draw(screen, _screen_age)


func _shade(strength: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.08, strength))


func _foot(text: String) -> void:
	draw_rect(Rect2(0, size.y - 38, size.x, 38), Color(0.02, 0.02, 0.05, 0.75))
	main.prompts.write(self, Vector2(size.x * 0.5, size.y - 13), text, 15, Style.DIM, 0.5)


## Dark on the left, where the words are. What is behind goes on.
func _shade_left() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.66, 0), Vector2(size.x * 0.46, size.y), Vector2(0, size.y)]),
		PackedColorArray([Color(0.03, 0.03, 0.08, 0.96), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.03, 0.08, 0.0), Color(0.03, 0.03, 0.08, 0.96)]))


func _draw_list(title: String, at: Vector2, wide: float) -> void:
	Style.write(self, at + Vector2(0, -22), title, 52, Style.GOLD, 0.0, 8)
	var all := rows()
	# A long one moves together, so that its last row and the line below it stay clear of the foot.
	var step := minf(47.0, (size.y - 82.0 - at.y) / all.size())
	_draw_rows(at, wide, step, 23)
	var hint: String = all[clampi(_row.get(screen, 0), 0, all.size() - 1)].get("hint", "")
	main.prompts.write(self, at + Vector2(6, all.size() * step + 24), hint, 16, Style.DIM, 0.0, main.prompts.some_controller() if "{=" in hint else main.prompts.source())


func _draw_rows(at: Vector2, wide: float, step: float, letters: int) -> void:
	var all := rows()
	var chosen: int = clampi(_row.get(screen, 0), 0, all.size() - 1)
	for i in all.size():
		var on: bool = i == chosen
		var out := minf(_screen_age * 7.0 - i * 0.35, 1.0)
		if out <= 0.0:
			continue
		# The chosen one steps forward and is a little larger.
		var goal := 1.0 if on else 0.0
		var g: float = move_toward(lerpf(_swell.get(i, goal), goal, 1.0 - exp(-18.0 * _delta)), goal, _delta)
		_swell[i] = g
		var r := Rect2(at + Vector2((1.0 - out) * -60.0 + 12.0 * g, i * step), Vector2(wide, step - 8.0)).grow_individual(0.0, 3.0 * g, 6.0 * g, 3.0 * g)
		if g > 0.05:
			Style.bar(self, Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.40 * g * out))
		Style.bar(self, r, Color(Color(0.10, 0.11, 0.19).lerp(Style.GOLD, g), lerpf(0.82, 0.96, g) * out))
		if on and _age - _pressed_at < 0.16:
			# Like somebody who is hit.
			Style.bar(self, r.grow(2.0), Color(1, 1, 1, 1.0 - (_age - _pressed_at) / 0.16))
		note_row(i, r)
		var ink := Color(Color.WHITE.lerp(Color(0.07, 0.06, 0.10), g), out)
		var base := r.position.y + r.size.y * 0.5 + letters * 0.36
		Style.write(self, Vector2(r.position.x + 26, base), all[i].text, letters + int(g > 0.5) * 2, ink)
		if all[i].has("value"):
			var value: String = all[i].value
			if on:
				value = "<  %s  >" % value
			Style.write(self, Vector2(r.end.x - 14, base), value, letters, ink, 1.0)
			if all[i].has("turn"):
				# Left of its middle goes down, right of it up.
				var half := Style.width(value, letters) * 0.5 + 10.0
				pointer.spot(Rect2(r.end.x - 14.0 - half * 2.0, r.position.y, half + 10.0, r.size.y), _click_row.bind(i, "left"), _stand_at.bind(i))
				pointer.spot(Rect2(r.end.x - 4.0 - half, r.position.y, half + 10.0, r.size.y), _click_row.bind(i, "right"), _stand_at.bind(i))
		if all[i].get("done", false):
			_draw_tick(Vector2(r.end.x - 30, r.get_center().y), r.size.y * 0.30, Color(ink if on else Style.GOOD, out))


## Done.
func _draw_tick(at: Vector2, half: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([at + Vector2(-half, 0), at + Vector2(-half * 0.25, half * 0.75), at + Vector2(half, -half * 0.8)]), col, half * 0.42, true)


func _draw_replays() -> void:
	var middle := size.x * 0.5
	Style.write(self, Vector2(middle - 540, 84), "REPLAYS", 52, Style.GOLD, 0.0, 8)
	Style.write(self, Vector2(middle + 552, 80), "The last %d matches stay here. Those with a star stay for good" % int(main.replays.how.keep_last), 15, Style.DIM, 1.0, 4, Style.plain())
	if _tapes.is_empty():
		Style.write(self, Vector2(middle, size.y * 0.5 - 20), "NO REPLAYS YET", 40, Color.WHITE, 0.5, 6)
		Style.write(self, Vector2(middle, size.y * 0.5 + 16), "Play a match, here or online, and you find it in this list", 19, Style.DIM, 0.5, 4, Style.plain())
		_foot("{extra}  Open the folder     {back}  Back")
		return
	var at: int = clampi(_row.get("replays", 0), 0, _tapes.size() - 1)
	_tapes_from = clampi(_tapes_from, maxi(at - TAPES_SHOWN + 1, 0), at)
	_tapes_from = mini(_tapes_from, maxi(_tapes.size() - TAPES_SHOWN, 0))
	for i in mini(TAPES_SHOWN, _tapes.size()):
		var r := Rect2(middle - 546 + (12.0 if _tapes_from + i == at else 0.0), 104.0 + i * TAPE_HIGH, 1080, TAPE_HIGH - 7.0)
		_draw_tape(r, _tapes[_tapes_from + i], _tapes_from + i == at)
		pointer.spot(r, _click_tape.bind(_tapes_from + i))
	if _tapes.size() > TAPES_SHOWN:
		var track := Rect2(middle + 574, 104, 6, TAPES_SHOWN * TAPE_HIGH - 7.0)
		draw_rect(track, Color(0.10, 0.11, 0.19, 0.9))
		pointer.spot(track.grow(9.0), func():
			_row.replays = clampi(int((pointer.at.y - track.position.y) / track.size.y * _tapes.size()), 0, _tapes.size() - 1)
			_doomed = ""
			_sound("move"))
		draw_rect(Rect2(track.position.x, track.position.y + track.size.y * _tapes_from / _tapes.size(), 6, track.size.y * TAPES_SHOWN / _tapes.size()), Style.GOLD)
	var chosen: Dictionary = _tapes[at]
	var line := "%d of %d" % [at + 1, _tapes.size()]
	if _doomed != "":
		main.prompts.write(self, Vector2(middle, size.y - 82), "Press  {delete}  again to delete this replay", 19, Style.HOT.lightened(0.25), 0.5)
	elif _tape_note != "" or chosen.trouble != "":
		Style.write(self, Vector2(middle, size.y - 82), _tape_note if _tape_note != "" else chosen.trouble, 19, Style.GOLD, 0.5, 5, Style.plain())
	Style.write(self, Vector2(middle, size.y - 54), line, 15, Style.DIM, 0.5, 4, Style.plain())
	_foot("{choose}  Choose     {ok}  Watch     {more}  %s     {delete}  Delete     {extra}  Open the folder     {back}  Back" % ("Take the star off" if chosen.head.get("kept", false) else "Give it a star"))


## Who fought whom, how it went, and when.
func _draw_tape(r: Rect2, tape: Dictionary, on: bool) -> void:
	var h: Dictionary = tape.head
	var ink := Color(0.07, 0.06, 0.10) if on else Color.WHITE
	var soft := Color(0.07, 0.06, 0.10, 0.78) if on else Style.DIM
	Style.bar(self, r, Color(Style.GOLD, 0.95) if on else Color(0.10, 0.11, 0.19, 0.82))
	if h.is_empty():
		Style.write(self, r.position + Vector2(30, 33), tape.file, 18, soft, 0.0, 0, Style.plain())
		return
	var x := r.position.x + 44.0
	var fine := 1.0 if tape.trouble == "" else 0.45
	var teams: Array = h.teams if h.rules.get("teams", false) else []
	var order := range(h.fighters.size())
	if teams:
		order = order.filter(func(i): return teams[i] == 0) + order.filter(func(i): return teams[i] != 0)
	for n in order.size():
		var i: int = order[n]
		var spot := Vector2(x + n * 48.0, r.get_center().y)
		draw_circle(spot, 23.0, Color(Style.TEAM[mini(teams[i], 1)] if teams else Style.PLAYER[i], fine), true, -1.0, true)
		draw_circle(spot, 20.5, Color(0.10, 0.11, 0.19), true, -1.0, true)
		if main.portraits.heads.has(h.fighters[i]):
			draw_texture_rect(main.portraits.heads[h.fighters[i]], Rect2(spot - Vector2(21, 23), Vector2(43, 43)), false, Color(1, 1, 1, fine))
	x += 4 * 48.0 + 2.0
	var names: Array = h.fighters.map(func(id): return main.fighter_name(id) if id in main.data.settings.roster else id.capitalize())
	var title: String = (" vs " if names.size() == 2 else ", ").join(names)
	if teams:
		title = " vs ".join([0, 1].map(func(t): return " and ".join(order.filter(func(i): return mini(teams[i], 1) == t).map(func(i): return names[i]))))
	Style.write(self, Vector2(x, r.position.y + 24), title.to_upper(), 21 if title.length() < 48 else 18, Color(ink, fine))
	var stage: String = _card_of(h.stage).name if h.stage in main.data.settings.stages + main.data.settings.courses else h.stage.capitalize()
	Style.write(self, Vector2(x, r.position.y + 43), "%s,  %s,  %s" % [stage, Replays.length_text(h.played), Replays.result_text(h)], 14, Color(soft, soft.a * fine), 0.0, 0, Style.plain())
	Style.write(self, Vector2(r.end.x - 18, r.position.y + 24), Replays.when_text(h.when), 17, Color(ink, fine), 1.0)
	Style.write(self, Vector2(r.end.x - 18, r.position.y + 43), "Online" if h.me >= 0 else "At this computer", 14, Color(soft, soft.a * fine), 1.0, 0, Style.plain())
	if h.kept:
		_draw_star(Vector2(r.end.x - 196, r.get_center().y), 13.0, ink if on else Style.GOLD)


func _draw_star(at: Vector2, radius: float, col: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * radius * (1.0 if i % 2 == 0 else 0.42))
	draw_colored_polygon(points, col)


func _draw_select() -> void:
	_shade(0.86)
	var training := picking_for == "training"
	var alone := _is_alone()
	var arcade := picking_for == "solo"
	var course := picking_for == "targets"
	Style.write(self, Vector2(size.x * 0.5, 54), "TRAINING" if training else "ARCADE" if arcade else "BREAK THE TARGETS" if course else "SURVIVAL" if alone else "TEAM BATTLE" if _in_teams() else "CHOOSE YOUR FIGHTER", 38, Style.GOLD, 0.5, 6)
	var online: bool = picking_for == "online"
	if arcade:
		run_screens.draw_choice()
	elif course:
		target_screens.draw_choice()
	elif alone:
		survival_screens.draw_choice()
	elif not training:
		main.prompts.write(self, Vector2(size.x * 0.5, 82), rules_text() + ("" if online and not main.online.is_host() else "     {more}  Change the rules"), 15, Style.DIM, 0.5)
	if picking_for == "versus":
		_draw_count(Vector2(24, 50))
	var turn := _turn()
	for i in picks.size():
		_draw_side(i, turn == i)
	_draw_roster()
	var ready := _can_begin()
	if ready:
		var beat := 0.5 + 0.5 * sin(_age * 6.0)
		Style.bar(self, Rect2(size.x * 0.5 - 250, size.y * 0.5 - 62, 500, 84), Color(Style.DARK, 0.92))
		Style.frame(self, Rect2(size.x * 0.5 - 250, size.y * 0.5 - 62, 500, 84), Style.GOLD, 3.0)
		Style.write(self, Vector2(size.x * 0.5, size.y * 0.5), "READY TO GO" if course else "READY FOR THE RUN" if alone else "READY TO FIGHT", 50, Style.GOLD.lerp(Color.WHITE, beat), 0.5, 6)
		pointer.spot(Rect2(size.x * 0.5 - 250, size.y * 0.5 - 62, 500, 84), func(): act(mouse_source(), "ok"))
	elif _all_ready():
		# All of them on one side.
		var box := Rect2(size.x * 0.5 - 300, size.y * 0.5 - 70, 600, 100)
		Style.bar(self, box, Color(Style.DARK, 0.94))
		Style.frame(self, box, Style.HOT, 3.0)
		Style.write(self, Vector2(size.x * 0.5, box.position.y + 48), "NOBODY IS ON THE %s" % Style.TEAM_NAMES[1 - picks[0].team].to_upper(), 36, Style.HOT.lightened(0.3), 0.5, 6)
		main.prompts.write(self, Vector2(size.x * 0.5, box.position.y + 80), "{team}  Change sides", 18, Color.WHITE, 0.5)
	if online and main.online.is_together():
		_draw_lobby_line()
	var host := "Your friend" if picks.size() == 2 else "P1"
	var on_ready := host + " picks the stage" if online and not main.online.is_host() else "{ok}  Go on to the course" if course else "{ok}  Begin" if alone else "{ok}  Go on to the stage"
	_foot((on_ready if ready else "{turn}  Choose     {color}  Colors     %s{ok}  Pick" % ("{team}  Team     " if _in_teams() else "{choose}  Difficulty     " if arcade else "")) + "     {back}  %s" % ("Leave the lobby" if online and not picks[main.online.me].ready else "Back"))
	if picking_for == "versus" and (_is_computer_there() or picks.size() < MOST):
		# Whoever holds the other controller reads this, so it shows his button.
		var other: int = main.prompts.some_controller()
		main.prompts.write(self, Vector2(size.x - 24, 50), "{=%s}  On another controller joins" % main.prompts.ok_button(other), 15, Style.DIM, 1.0, other)


## Online: the code for those who are still missing, the ping, and news in the corner next to the heads.
func _draw_lobby_line() -> void:
	var at := Vector2(24, 50)
	Style.write(self, at, "LOBBY", 26, Style.DIM, 0.0, 6)
	at.x += Style.width("LOBBY", 26) + 10.0
	Style.write(self, at, main.online.code, 26, Color.WHITE, 0.0, 6)
	at.x += Style.width(main.online.code, 26) + 16.0
	main.prompts.write(self, at + Vector2(0, -3), "{extra}  " + ("Copied" if _age - _copied < 2.5 else "Copy the code"), 15, Style.GOOD if _age - _copied < 2.5 else Style.DIM)
	Style.write(self, Vector2(size.x - 24, 47), "Ping %d ms" % main.online.ping_ms(), 16, Style.DIM, 1.0, 4, Style.plain())
	var lines := _in_lines(main.online.note, 19, 335.0)
	for i in lines.size():
		Style.write(self, Vector2(24, size.y - 150.0 + i * 25.0), lines[i], 19, Style.GOOD if main.online.note_is_good else Style.HOT.lightened(0.25), 0.0, 5, Style.plain())


## A text in lines of this width at most.
static func _in_lines(text: String, letters: int, wide: float) -> Array:
	var out := []
	for word in text.split(" ", false):
		if out.is_empty() or Style.width(out[-1] + " " + word, letters, Style.plain()) > wide:
			out.append(word)
		else:
			out[-1] += " " + word
	return out


## Whose choice is open, for the marker, or -1. Several people choose at once.
func _turn() -> int:
	if picking_for == "online" or not _is_computer_there():
		return -1
	if picks[0].ready:
		return _computer_to_pick()
	return 0 if picks.filter(func(p): return p.source != CPU).size() == 1 else -1


## A computer whose fighter is chosen later.
func _is_waiting(i: int) -> bool:
	return picks[i].source == CPU and not picks[i].ready and _turn() != i


## How many fight, and the buttons that change it.
func _draw_count(at: Vector2) -> void:
	var text := "%d FIGHTERS" % picks.size()
	Style.write(self, at, text, 26, Color.WHITE, 0.0, 6)
	at.x += Style.width(text, 26) + 16.0
	var parts := [["{extra}  Add", picks.size() < MOST], ["{fewer}  Remove", picks.size() > 2 and _is_computer_there()]]
	for part in parts:
		main.prompts.write(self, at + Vector2(0, -3), part[0], 15, Color(Style.DIM, 1.0 if part[1] else 0.35))
		at.x += main.prompts.width(part[0], 15) + 16.0


func who_is(i: int) -> String:
	var p: Dictionary = picks[i]
	if picking_for == "training" and i == 1:
		return "DUMMY"
	if picking_for == "online":
		return "YOU" if i == main.online.me else "FRIEND" if picks.size() == 2 else "P%d" % (i + 1)
	return "CPU %d" % p.level if p.source == CPU else "P%d" % (i + 1)


## Between two teams there is this much more room.
const TEAM_GAP := 34.0


func _draw_side(i: int, turn: bool) -> void:
	var p: Dictionary = picks[i]
	var col := color_of(i)
	var teams := _in_teams()
	var at: int = _in_order().find(i)
	# Those on the right half look to the left, and teams at each other.
	var way := (-1.0 if p.team == 0 else 1.0) if teams else -1.0 if i * 2 < picks.size() else 1.0
	var gap := TEAM_GAP if teams and teams_fit() and picks.size() > 2 else 0.0
	var step := size.x * 0.54 if picks.size() == 2 else (size.x - 44.0 - gap) / picks.size()
	var middle: float = size.x * 0.5 + (at - (picks.size() - 1) * 0.5) * step + gap * (p.team - 0.5)
	var top := 96.0
	var high := size.y - top - 190.0
	var across := minf(430.0, step - 40.0)
	var panel := Rect2(middle - across * 0.5, top, across, high)
	Style.bar(self, panel, Color(col.darkened(0.72), 0.75), 26.0)
	pointer.spot(panel, _click_side.bind(i))
	var waiting := _is_waiting(i)
	var color: int = worn()[i]
	var picture: Texture2D = main.portraits.live(i, p.id, color)
	# With little room he may reach into the next panel a bit, but not over whoever stands there.
	var tall := minf(high + 26.0, across * 1.5)
	var wide := tall * 560.0 / 620.0
	draw_texture_rect(picture, Rect2(middle - wide * 0.5, top + high + 12.0 - tall, wide * -way, tall), false, Color(1, 1, 1, 0.45 if waiting else 1.0))
	if p.ready or turn:
		Style.frame(self, panel, col if p.ready else Color(col, 0.45 + 0.35 * sin(_age * 7.0)), 3.0, 26.0)
	Style.write(self, Vector2(panel.position.x + 38, top + 38), who_is(i), 30, col, 0.0, 6)
	if teams:
		Style.write(self, Vector2(panel.position.x + 33, top + 60), Style.TEAM_NAMES[p.team].to_upper(), 18, Color.WHITE, 0.0, 5)
	Style.write(self, Vector2(middle, top + high - 40), main.fighter_name(p.id).to_upper(), 36, Color.WHITE, 0.5, 8)
	_draw_colors(Vector2(middle, top + high - 18), p.id, color, 0.45 if waiting else 1.0, i)
	if p.ready:
		Style.write(self, Vector2(panel.end.x - 4, top + 38), "READY", 26, Style.GOOD, 1.0, 6)
	elif p.source == CPU and picking_for == "versus" and turn:
		main.prompts.write(self, Vector2(panel.end.x - 4, top + 34), "{choose}  Level", 15, Style.DIM, 1.0)


## All sets of a fighter as small discs, with the name of the one he has on.
func _draw_colors(at: Vector2, id: String, on: int, alpha: float, side: int) -> void:
	var sets: Array = Colors.of(id)
	var title: String = sets[on].name
	var step := 27.0
	var wide := sets.size() * step + 6.0 + Style.width(title, 18)
	var x := at.x - wide * 0.5 + step * 0.5
	for n in sets.size():
		var middle := Vector2(x + n * step, at.y)
		var r := 11.0 if n == on else 8.0
		pointer.spot(Rect2(middle - Vector2(13, 13), Vector2(26, 26)), _click_color.bind(side, n))
		draw_circle(middle, r + (3.0 if n == on else 1.5), Color(Color.WHITE if n == on else Style.DARK, alpha), true, -1.0, true)
		for k in 3:
			var piece := PackedVector2Array([middle])
			for s in 9:
				piece.append(middle + Vector2.from_angle((k + s / 8.0) * TAU / 3.0 - PI * 0.5) * r)
			draw_colored_polygon(piece, Color(Color(sets[n].chips[k]), alpha))
	Style.write(self, Vector2(x + (sets.size() - 0.5) * step + 6.0, at.y + 6.0), title, 18, Color(Color.WHITE, alpha), 0.0, 5)


func _draw_roster() -> void:
	var roster: Array = main.data.settings.roster
	var step := 132.0
	var left := size.x * 0.5 - (roster.size() - 1) * step * 0.5
	for n in roster.size():
		var id: String = roster[n]
		var middle := Vector2(left + n * step, size.y - 104.0)
		var card := Rect2(middle - Vector2(58, 52), Vector2(112, 104))
		pointer.spot(card, _click_fighter.bind(id), _look_at_fighter.bind(id))
		var on := range(picks.size()).filter(func(i): return picks[i].id == id and not _is_waiting(i))
		Style.bar(self, card, Color(0.13, 0.14, 0.23, 0.95) if on.is_empty() else Color(0.24, 0.24, 0.36, 0.98), 10.0)
		draw_texture_rect(main.portraits.heads[id], Rect2(middle - Vector2(47, 51), Vector2(100, 100)), false)
		for k in on.size():
			var i: int = on[k]
			Style.frame(self, card.grow(3.0 + (4.0 * i if picks.size() == 2 else 3.0 * k)), color_of(i), 3.0, 10.0)
			if picks.size() == 2:
				Style.write(self, Vector2(card.position.x + (16 if i == 0 else 108), card.position.y - 10), who_is(i), 16, color_of(i), 0.0 if i == 0 else 1.0, 5)
			else:
				# Up to four at once: only a number for each.
				var spot := Vector2(card.get_center().x + 8.0 + (k - (on.size() - 1) * 0.5) * 27.0, card.position.y - 16.0)
				draw_circle(spot, 11.5, Style.DARK, true, -1.0, true)
				draw_circle(spot, 10.0, color_of(i), true, -1.0, true)
				Style.write(self, spot + Vector2(-1, 6), str(i + 1), 16, Style.DARK, 0.5)


func _draw_results() -> void:
	_shade(0.84)
	var r := _result
	var side: Dictionary = r.sides[r.winner]
	var col: Color = main.color_of(r.winner)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.46, 0), Vector2(size.x * 0.34, size.y), Vector2(0, size.y)]), Color(col.darkened(0.62), 0.85))
	var heroes := _heroes()
	for n in range(heroes.size() - 1, -1, -1):
		# Whoever did best stands in front, his mates behind him at his sides.
		var tall: float = size.y * (1.0 if n == 0 else 0.74)
		var middle: float = size.x * float(0.225 if heroes.size() == 1 else [0.205, 0.36, 0.095][n])
		draw_texture_rect(main.portraits.live(n, r.sides[heroes[n]].id, main.colors[heroes[n]], true), Rect2(middle - tall * 0.45, (size.y - tall) * 0.42, tall * 0.9, tall), false, Color.WHITE if n == 0 else Color(0.78, 0.78, 0.84))
	var left := size.x * 0.44
	var set_over: bool = _needed() > 1 and main.wins.max() >= _needed()
	Style.write(self, Vector2(left, 96), (Style.TEAM_NAMES[side.team] if r.teams else side.name).to_upper(), 56, Color.WHITE, 0.0, 10)
	Style.write(self, Vector2(left, 148), "WINS THE SET" if set_over else "WINS", 46, col, 0.0, 10)
	var how: String = {"stocks": "By knockout", "time": "Time ran out", "sudden death": "In sudden death", "called": "Ended early", "left": "The others have left"}.get(r.by, "")
	var count: int = r.sides.size()
	if count > 2:
		# Two of them may be the same fighter.
		Style.write(self, Vector2(left + Style.width("WINS THE SET" if set_over else "WINS", 46) + 18.0, 147), " and ".join(main.in_order().filter(func(i): return i in heroes).map(func(i): return main.player_names[i])), 24, col, 0.0, 6)
	Style.write(self, Vector2(left + 4, 176), "%s, after %d:%02d" % [how, r.played / 3600, r.played / 60 % 60], 17, Style.DIM, 0.0, 0, Style.plain())
	# A little more room between two teams.
	var order: Array = main.in_order()
	var columns := range(count).map(func(i): return left + (320.0 + order.find(i) * 160.0 if count == 2 else 270.0 + order.find(i) * 420.0 / count + (18.0 * (2 * r.sides[i].team - 1) if r.teams else 0.0)))
	for i in count:
		if count > 2:
			draw_texture_rect(main.portraits.head(i, r.sides[i].id, main.colors[i]), Rect2(columns[i] - 26.0, 150, 52, 52), false)
		Style.write(self, Vector2(columns[i], 224), main.player_names[i], 26 if count == 2 else 22, main.color_of(i), 0.5, 5)
	var lines := [["Place", "place"]] if count > 2 and not r.teams else []
	lines += [["Matches won", "wins"]] if _needed() > 1 else []
	lines += [["Points", "points"] if side.endless else ["Stocks left", "stocks"], ["Knockouts", "kos"], ["Fell by himself", "selfs"], ["Damage dealt", "dealt"], ["Longest combo", "best_combo"]]
	lines += [["Hit his own team", "own"]] if r.own else []
	# All of it has to fit above the last line of the screen.
	var step := 34.0 if lines.size() < 7 else 30.0
	for n in lines.size():
		var y := 262.0 + n * step
		draw_rect(Rect2(left, y - 22, 560 if count == 2 else 650, step - 4.0), Color(0.10, 0.11, 0.19, 0.75 if n % 2 == 0 else 0.4))
		Style.write(self, Vector2(left + 14, y), lines[n][0], 18, Style.DIM, 0.0, 0, Style.plain())
		for i in count:
			var from: Dictionary = r.sides[i]
			var key: String = lines[n][1]
			var v: float = from[key] if from.has(key) else from.tally[key]
			var text: String = {"dealt": "%d%%" % roundi(v), "own": "%d%%" % roundi(v), "points": "%+d" % int(v), "place": Style.place(int(v))}.get(key, str(int(v)))
			Style.write(self, Vector2(columns[i], y + 2), text, 23, Style.GOLD if key == "place" and v == 1 else Color.WHITE, 0.5)
	_draw_rows(Vector2(left, 262.0 + lines.size() * step + 14.0), 420.0, 48.0, 24)
	if main.online.is_on() and main.online.wants.size() == count:
		var y := 262.0 + lines.size() * step + 14.0 + 3 * 48.0 + 24.0
		Style.write(self, Vector2(left + 4, y), _others_want(), 18, Style.GOLD, 0.0, 4, Style.plain())
		if main.online.is_host() and main.online.waiting > 0:
			Style.write(self, Vector2(left + 4, y + 26.0), "Somebody is waiting to join. Change fighters lets them in", 18, Style.GOOD, 0.0, 4, Style.plain())
	var foot := "{choose}  Choose     {ok}  Pick"
	if _can_watch():
		foot = "{more}  Watch the replay     " + foot
	elif main.replays.last != "":
		foot = "Saved under Replays     " + foot
	main.prompts.write(self, Vector2(size.x - 40, size.y - 13), foot, 15, Style.DIM, 1.0)


## Those who have won, the one who did best first.
func _heroes() -> Array:
	return [_result.winner] + range(_result.sides.size()).filter(func(i): return i != _result.winner and _result.teams and _result.sides[i].team == _result.sides[_result.winner].team)


## Online, after a match: what the others are waiting for, or whom we wait for.
func _others_want() -> String:
	var o = main.online
	var many: int = o.wants.size()
	var others := range(many).filter(func(i): return i != o.me)
	if o.wants[o.me] == "":
		var ready := others.filter(func(i): return o.wants[i] == "rematch")
		return "" if ready.is_empty() else o.names_of(ready, many) + (" wants" if ready.size() == 1 else " want") + " to go on"
	var open_ := others.filter(func(i): return o.wants[i] == "")
	return "" if open_.is_empty() or o.wants[o.me] != "rematch" else "Waiting for " + o.names_of(open_, many, false) + _dots()
