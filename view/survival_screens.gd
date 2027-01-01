extends RefCounted
## The screens of Survival: what it is about and how far he has come in the fighter select, who comes next and what is
## left of him between the rounds, and the end of a run. view/menus.gd opens them, hands on what is pressed, and draws
## the rows. What a run is made of is in sim/survival.gd, and the run he is on in view/solo.gd.

const Style := preload("res://view/style.gd")
const RunScreens := preload("res://view/run_screens.gd")
const Colors := preload("res://view/colors.gd")
const GameData := preload("res://sim/game_data.gd")
const Cpu := preload("res://sim/cpu.gd")

## His damage stands there for so many seconds, and then goes down for so many.
const HEAL_FROM := 0.6
const HEAL_FOR := 0.9
## For so many seconds the end of a run does not listen.
const CALM := 0.7
## Meanwhile the computer gets to know those who come, one after the other, so many seconds apart.
const STUDY := 0.12
const NUMBERS := ["", "one", "two", "three"]
## The faces of all who come next, below: as tall as this if there is room, and the gap between two pairs.
const FACE := 92.0
const FACE_GAP := 10.0
const WAVE_GAP := 30.0

var menus
var _shown := 0
var _all_at_once := false
## When the last line was there, in seconds since the screen opened.
var _complete_at := 0.0
var _healing := false
var _to_study: Array = []
var _studied := 0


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
				{"text": "OPTIONS", "go": menus.go_to.bind("options")},
				{"text": "CONTROLS", "go": menus.go_to.bind("controls")},
				{"text": "END THE RUN", "go": _give_up, "hint": "Everybody you have beaten so far still counts"},
			]
		"round":
			return [{"text": "FIGHT", "go": _fight}]
		"held":
			return [
				{"text": "ONCE MORE", "go": func():
					solo.begin_survival(solo.ending.fighter, solo.ending.color)
					to_round()},
				{"text": "ANOTHER FIGHTER", "go": menus.pick_fighters.bind("survival")},
				{"text": "MAIN MENU", "go": menus.main.to_title},
			]
	return []


func go_on() -> void:
	_solo().go_on_surviving()
	to_round()


## Is there still something to come, which a press brings up at once?
func is_counting() -> bool:
	return _shown < _steps()


func kept_text() -> String:
	var s: Dictionary = _solo().survival_kept
	return "%s, round %d, %d beaten, %d%% damage" % [menus.main.fighter_name(s.fighter), s.round + 1, s.beaten, int(s.percent)]


## Who comes next, with their stage behind them.
func to_round() -> void:
	menus.main.show_stage(_solo().run.fight().stage)
	menus.open("round")


## The fight is over, one way or the other.
func after_round() -> void:
	_solo().finish(menus.main.world.versus)
	if _solo().is_on():
		to_round()
	else:
		menus.open("held")


func _fight() -> void:
	# The menu lets go of what it has fetched when it closes. The fight still needs it.
	var _fetched: Dictionary = menus.main.portraits.fetched(0)
	menus.close()
	menus.main.begin_fight()


## In the middle of a round.
func _give_up() -> void:
	var main = menus.main
	main.replays.end(false)
	_solo().finish(main.world.versus)
	main.to_title()
	menus.open("held")


func open(which: String) -> void:
	var main = menus.main
	menus._row[which] = 0
	_shown = 0
	_all_at_once = false
	_healing = which == "round" and not _solo().outcome.is_empty() and _solo().outcome.before > _solo().outcome.after
	var e: Dictionary = _solo().ending
	var big: Array = _solo().picks() if which == "round" else [{"id": e.fighter, "color": e.color}]
	main.portraits.rest(big.size())
	for i in big.size():
		main.portraits.live(i, big[i].id, big[i].color)
	if which == "round":
		# Their bodies and what they wear are fetched while he reads, so that the fight begins at once.
		var things := []
		_to_study = []
		_studied = 0
		for line in _solo().run.state.next.places:
			for who in line.filter(func(w): return w.id in main.data.settings.roster):
				for path in [main.portraits.model_of(who.id), Colors.skin(who.id, who.color)]:
					if not path in things:
						things.append(path)
				if not who.id in _to_study:
					_to_study.append(who.id)
		main.portraits.keep_near(0, things)
	if which == "held" and e.record:
		main.portraits.show_off(0, main.portraits.WON)
		main.sounds.voices.show_off(e.fighter, "win")


## What the lists do not understand. Returns true if that was all.
func act(what: String) -> bool:
	if menus.screen == "held" and what in ["ok", "back"]:
		if menus._screen_age < CALM:
			# He was still fighting a moment ago.
			return true
		if _shown < _steps():
			_all_at_once = true
			age(menus._screen_age)
			return true
		return menus._screen_age < _complete_at + CALM * 0.5
	if menus.screen == "round" and what == "back":
		menus._sound("back")
		menus.run_screens.leave()
		return true
	return false


func age(seconds: float) -> void:
	if menus.screen == "round":
		if _to_study and seconds >= STUDY * (_studied + 1):
			_studied += 1
			Cpu.learn(menus.main.data, GameData.load_character(_to_study.pop_back()))
		if _healing and seconds >= HEAL_FROM:
			_healing = false
			menus._sound("pick")
		return
	var now := _steps() if _all_at_once else clampi(floori((seconds - RunScreens.FIRST_LINE) / RunScreens.NEXT_LINE) + 1, 0, _steps())
	if now > _shown:
		menus._sound("pick" if now == _steps() else "move")
		if now == _steps():
			_complete_at = seconds
	_shown = now


## There is a replay of the last round to see, if he has not run away from it.
func can_watch() -> bool:
	return menus.screen == "held" and menus.main.mode == "versus" and menus._can_watch()


# --- Drawing ---

func draw(screen: String, seconds: float) -> void:
	if screen == "round":
		_draw_round(seconds)
	else:
		_draw_end()


static func time_text(frames: int) -> String:
	return "%d:%02d" % [frames / 3600, frames / 60 % 60]


## In the fighter select, on both sides of him.
func draw_choice() -> void:
	var size: Vector2 = menus.size
	var solo = _solo()
	Style.write(menus, Vector2(size.x * 0.5, 82), "One stock against everybody who comes", 15, Style.DIM, 0.5, 0, Style.plain())
	var left := size.x * 0.5 - 588.0
	Style.write(menus, Vector2(left, 150), "HOW IT WORKS", 24, Style.DIM, 0.0, 5)
	var y := 184.0
	for text in ["You have one stock, and no clock.", "Your damage stays with you. Every round you survive takes up to %d%% off it." % int(solo.survival.heal),
			"They come one after the other. Later there are two or three at the same time.", "Every fifth round is a big one.", "What counts is how many you beat."]:
		menus.draw_circle(Vector2(left + 8, y - 6), 4.0, Style.GOLD)
		for line in menus._in_lines(text, 18, 290.0):
			Style.write(menus, Vector2(left + 24, y), line, 18, Color.WHITE, 0.0, 4, Style.plain())
			y += 24.0
		y += 10.0
	left = size.x * 0.5 + 290.0
	Style.write(menus, Vector2(left, 150), "BEST RESULT", 24, Style.DIM, 0.0, 5)
	var b: Dictionary = solo.survival_best.get(menus.picks[0].id, {})
	if b.is_empty():
		Style.write(menus, Vector2(left, 200), "None yet", 34, Color(Style.DIM, 0.7), 0.0, 6)
	else:
		Style.write(menus, Vector2(left, 208), str(b.beaten), 48, Style.GOLD, 0.0, 8)
		Style.write(menus, Vector2(left + Style.width(str(b.beaten), 48) + 12, 208), "BEATEN", 24, Style.GOLD, 0.0, 6)
		Style.write(menus, Vector2(left + 2, 240), _how_long(b), 17, Color.WHITE, 0.0, 4, Style.plain())
	var top: String = solo.best_survivor()
	if top != "":
		Style.write(menus, Vector2(left, 330), "BEST OF ALL", 24, Style.DIM, 0.0, 5)
		menus.draw_texture_rect(menus.main.portraits.still(top), Rect2(left - 6, 340, 96, 96), false)
		Style.write(menus, Vector2(left + 98, 388), menus.main.fighter_name(top).to_upper(), 24, Color.WHITE, 0.0, 6)
		Style.write(menus, Vector2(left + 98, 416), "%d beaten" % solo.survival_best[top].beaten, 18, Style.GOLD, 0.0, 4, Style.plain())


static func _how_long(b: Dictionary) -> String:
	return "%d round%s survived, %s" % [b.rounds, "" if b.rounds == 1 else "s", time_text(b.frames)]


func _draw_round(seconds: float) -> void:
	var size: Vector2 = menus.size
	var main = menus.main
	var solo = _solo()
	var run = solo.run
	var s: Dictionary = run.state
	var f: Dictionary = run.fight()
	var o: Dictionary = solo.outcome
	menus.run_screens.dim_edges(0.34)
	var middle := size.x * 0.5
	Style.write(menus, Vector2(middle, 46), "SURVIVAL", 34, Style.GOLD, 0.5, 6)
	Style.write(menus, Vector2(middle, 72), "Nobody beaten yet" if s.beaten == 0 else "%d beaten     %s" % [s.beaten, time_text(s.frames)], 16, Style.DIM.lightened(0.3), 0.5, 4, Style.plain())

	var who: Array = solo.picks()
	var bottom := size.y - 206.0
	var full := bottom - 78.0
	for team in 2:
		var side := range(who.size()).filter(func(i): return (i > 0) == (team == 1))
		var stands: Array = RunScreens.STANDS[side.size()]
		for n in range(side.size() - 1, -1, -1):
			var x: float = size.x * stands[n][0]
			var tall: float = full * stands[n][1] * (RunScreens.BOSS_TALL if team == 1 and f.kind == "boss" else 1.0)
			menus.run_screens.picture(side[n], who[side[n]], x if team == 0 else size.x - x, bottom, tall, -1.0 if team == 0 else 1.0, false, Color.WHITE if n == 0 else Color(0.80, 0.80, 0.86))
	Style.write(menus, Vector2(size.x * 0.165, bottom - 4), main.fighter_name(s.fighter).to_upper(), 32, Style.TEAM[0].lightened(0.25), 0.5, 8)
	var foes := " & ".join(f.foes.map(func(id): return main.fighter_name(id).to_upper()))
	Style.write(menus, Vector2(size.x * 0.835, bottom - 4), foes, 32 if f.foes.size() == 1 else 25 if f.foes.size() == 2 else 21, Style.TEAM[1].lightened(0.25), 0.5, 8)

	# What is left of him.
	var t := clampf((seconds - HEAL_FROM) / HEAL_FOR, 0.0, 1.0)
	var healed: float = o.before - o.after if o else 0.0
	var percent: float = lerpf(o.before, o.after, 1.0 - pow(1.0 - t, 3.0)) if o else s.percent
	var plate := Rect2(26, 108, 190, 88 if healed > 0.0 else 66)
	Style.bar(menus, plate, Color(Style.DARK, 0.80))
	Style.write(menus, plate.position + Vector2(24, 26), "YOUR DAMAGE", 17, Style.DIM.lightened(0.2), 0.0, 4)
	Style.write(menus, plate.position + Vector2(20, 60), "%d%%" % roundi(percent), 38, main.match_hud.heat(percent).lerp(Style.GOOD, 0.6 * sin(PI * t) if healed > 0.0 else 0.0), 0.0, 6)
	if healed > 0.0:
		Style.write(menus, plate.position + Vector2(18, 81), "%d%% healed" % roundi(healed), 17, Color(Style.GOOD, clampf((seconds - HEAL_FROM) * 4.0, 0.0, 1.0)), 0.0, 4, Style.plain())

	if o:
		Style.write(menus, Vector2(middle, 108), "Round %d survived" % s.round, 18, Style.GOOD, 0.5, 4, Style.plain())
	Style.write(menus, Vector2(middle, 142), solo.step_text().to_upper(), 24, Style.DIM.lightened(0.3), 0.5, 5)
	Style.write(menus, Vector2(middle, 200), f.title.to_upper(), 54 if Style.width(f.title.to_upper(), 54) < 560.0 else 44, Color.WHITE, 0.5, 10)
	var y := 234.0
	for line in menus._in_lines(f.about, 18, 430.0 if f.foes.size() < 3 else 330.0):
		Style.write(menus, Vector2(middle, y), line, 18, Color.WHITE, 0.5, 5, Style.plain())
		y += 25.0
	Style.write(menus, Vector2(middle, 366), "VS", 76, Color(Style.GOLD, 0.95), 0.5, 12)
	Style.write(menus, Vector2(middle, 406), main.data.stage.name.to_upper(), 24, Color.WHITE, 0.5, 6)
	var small := Style.DIM.lightened(0.2)
	if f.kind == "boss":
		Style.write(menus, Vector2(middle, 431), "His health: %d" % f.health, 16, Style.HOT, 0.5, 4, Style.plain())
	else:
		Style.write(menus, Vector2(middle, 431), "%d opponents, %s at a time" % [f.many, NUMBERS[f.places]], 16, small, 0.5, 4, Style.plain())
	Style.write(menus, Vector2(middle, 453), "Computer level %d" % f.levels[0] if f.levels[0] == f.levels[1] else "Computer level %d to %d" % f.levels, 16, small, 0.5, 4, Style.plain())
	_draw_line_up(f, size.y - 180.0)
	menus._foot("{ok}  Fight     {back}  Leave. The run waits for you")


## The faces of everybody who comes in this round, in the order they come. Those who fight at the same time stand together.
func _draw_line_up(f: Dictionary, top: float) -> void:
	var size: Vector2 = menus.size
	var places: Array = _solo().run.state.next.places
	var waves: int = places[0].size()
	var loose: float = (waves * (places.size() - 1)) * FACE_GAP + (waves - 1) * WAVE_GAP
	var face := minf(FACE, (size.x - 80.0 - loose) / (waves * places.size()))
	var x := (size.x - loose - face * waves * places.size()) * 0.5
	var y := top + (FACE - face) * 0.5
	for n in waves:
		var from := x
		for p in places.size():
			var who: Dictionary = places[p][n]
			var r := Rect2(x, y, face, face)
			menus.draw_rect(r, Color(0.09, 0.10, 0.18, 0.88))
			menus.draw_texture_rect(menus.main.portraits.still(who.id), r.grow(-2.0), false, Color.WHITE if n == 0 else Color(0.72, 0.73, 0.82))
			Style.write(menus, Vector2(r.get_center().x, r.end.y + 19), "Level %d" % who.level, 15, Style.GOLD if n == 0 else Style.DIM, 0.5, 4, Style.plain())
			x += face + (FACE_GAP if p < places.size() - 1 else 0.0)
		if n == 0:
			menus.draw_rect(Rect2(from, y, x - from, face).grow(4.0), Style.GOLD.lerp(Color.WHITE, 0.25 + 0.25 * sin(menus._age * 6.0)), false, 3.0)
		if n < waves - 1:
			var tip := Vector2(x + WAVE_GAP * 0.5 + 5.0, y + face * 0.5)
			menus.draw_polyline(PackedVector2Array([tip + Vector2(-8, -9), tip, tip + Vector2(-8, 9)]), Color(Style.DIM, 0.8), 3.0, true)
		x += WAVE_GAP


## What there is to say at the end of a run: [[what, how much]]
func _end_lines() -> Array:
	var e: Dictionary = _solo().ending
	return [["Rounds survived", str(e.rounds)], ["Time in the fights", time_text(e.frames)], ["Damage dealt", "%d%%" % int(e.dealt)], ["Longest combo", "%d hit%s" % [e.combo, "" if e.combo == 1 else "s"]],
		["Knocked out by", menus.main.fighter_name(e.by)] if e.by != "" else ["The end", "Fell by himself" if e.fell else "Left in round %d" % (e.rounds + 1)]]


func _steps() -> int:
	return _end_lines().size() + 1


func _draw_end() -> void:
	var e: Dictionary = _solo().ending
	var left: float = menus.run_screens.draw_hero([{"id": e.fighter, "color": e.color}], Style.GOLD if e.record else Style.PLAYER[0], e.record)
	Style.write(menus, Vector2(left, 92), "SURVIVAL, %s" % menus.main.fighter_name(e.fighter).to_upper(), 26, Style.DIM.lightened(0.2), 0.0, 5)
	Style.write(menus, Vector2(left, 146), "THE RUN IS OVER", 58, Color.WHITE, 0.0, 10)
	var lines := _end_lines()
	for n in mini(_shown, lines.size()):
		menus.run_screens.draw_line(left, 200.0 + n * 38.0, n, lines[n][0], "", "")
		Style.write(menus, Vector2(left + 576, 201.0 + n * 38.0), lines[n][1], 21, Color.WHITE, 1.0)
	var y := 200.0 + lines.size() * 38.0 + 30.0
	if _shown >= _steps():
		var before: int = e.before.get("beaten", 0)
		Style.write(menus, Vector2(left + 14, y + 10), "OPPONENTS BEATEN", 26, Color.WHITE, 0.0, 5)
		Style.write(menus, Vector2(left + 576, y + 16), str(e.beaten), 62, Style.GOLD, 1.0, 10)
		if e.record:
			Style.write(menus, Vector2(left + 14, y + 58), "NEW BEST RESULT" if before > 0 else "YOUR FIRST RESULT WITH %s" % menus.main.fighter_name(e.fighter).to_upper(), 28 if before == 0 else 32, Style.GOOD.lerp(Color.WHITE, 0.5 + 0.5 * sin(menus._age * 6.0)), 0.0, 7)
			if before > 0:
				Style.write(menus, Vector2(left + 576, y + 56), "Before: %d" % before if before < e.beaten else "As many as before, but faster", 18, Style.DIM, 1.0, 0, Style.plain())
		else:
			Style.write(menus, Vector2(left + 14, y + 54), "Your best: %d beaten" % before if before > 0 else "Beat somebody for a place among the best", 18, Style.DIM.lightened(0.2), 0.0, 0, Style.plain())
		menus._draw_rows(Vector2(left, y + 86.0), 420.0, 46.0, 23)
	var foot := "{ok}  Go on" if _shown < _steps() else "{choose}  Choose     {ok}  Pick"
	if can_watch():
		foot = "{more}  Watch the last round     " + foot
	menus.main.prompts.write(menus, Vector2(menus.size.x - 40, menus.size.y - 13), foot, 15, Style.DIM, 1.0)
