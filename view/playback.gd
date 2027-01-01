extends RefCounted
## Shows a match again that was written down before. The simulation plays it from the same presses, so everything is there
## as it was, and the views do not know the difference. On the way it keeps a picture of the match for every second
## (sim/keeper.gd). To go back, it takes the last picture before that moment and plays on from there.
##
## The menus pass on what is pressed, see "watch" in view/menus.gd.

const Keeper := preload("res://sim/keeper.gd")
const Replays := preload("res://view/replays.gd")
const Style := preload("res://view/style.gd")

const PICTURE_EVERY := 60
## Before the moment somebody jumps to, so many frames are played in full view, or the trails, sparks and scarves would be missing.
const LEAD_IN := 24
## A long way takes more than one tick. No tick spends more than this on it, in milliseconds.
const MOST_WORK := 12

var main
var how: Dictionary
## The recording, or null.
var tape = null
## The end is reached.
var is_over := false
## It went another way than it was written down, so what follows would not be the match any more.
var is_lost := false
## Where this one leads back to: {} to the list, or how things stood after the match, see view/main.gd.
var back_to := {}

var _keeper
## {frame: picture}
var _pictures := {}
var _speed_at := 0
## The frame we are on the way to, or -1.
var _goal := -1
## Seconds since something was last pressed.
var _idle := 0.0


func _init(owner_) -> void:
	main = owner_
	how = main.replays.how


## The match is set up, and nothing has moved yet.
func begin(with, leads_back_to: Dictionary) -> void:
	tape = with
	back_to = leads_back_to
	is_over = false
	is_lost = false
	_goal = -1
	_idle = 0.0
	_keeper = Keeper.new(main.world)
	_pictures = {0: _keeper.save()}
	_speed_at = how.speeds.find(1.0)
	tape.set_habits(main.world, 0)


func end() -> void:
	tape = null
	_keeper = null
	_pictures.clear()


func speed() -> float:
	return how.speeds[_speed_at]


# --- Every tick ---

func tick() -> void:
	if _goal >= 0:
		_travel()
		return
	if main.paused:
		return
	if main.wait_a_tick():
		return
	for i in maxi(int(speed()), 1):
		if not _step():
			return
		main.show_frame()
		main.sounds.tick()
	main.set_pace(speed())


## One frame further. False if there is none, or if it is not the same match any more.
func _step() -> bool:
	var w = main.world
	if w.frame >= tape.frames:
		_stop()
		return false
	tape.prepare(w, w.frame + 1)
	w.step(tape.pads_at(w.frame + 1))
	if w.frame % PICTURE_EVERY == 0 and not _pictures.has(w.frame):
		_pictures[w.frame] = _keeper.save()
	if not tape.agrees(w):
		is_lost = true
		_stop()
		return false
	return true


func _stop() -> void:
	is_over = true
	_goal = -1
	main.paused = true


# --- Going somewhere else ---

func go_to(frame: int) -> void:
	_goal = clampi(frame, 0, tape.frames)
	is_over = false
	is_lost = false
	var from: int = main.world.frame
	var lead := maxi(_goal - LEAD_IN, 0)
	if from > lead or lead - from > PICTURE_EVERY:
		var near: int = _pictures.keys().filter(func(f): return f <= lead).max()
		if near > from or from > lead:
			_keeper.restore(_pictures[near])
			tape.set_habits(main.world, near)
			main.world.events.clear()
	_travel()


func _travel() -> void:
	var until := Time.get_ticks_msec() + MOST_WORK
	var lead := maxi(_goal - LEAD_IN, 0)
	while main.world.frame < lead:
		if not _step():
			break
		if Time.get_ticks_msec() >= until:
			return
	main.clear_views()
	while not is_over and main.world.frame < _goal and _step():
		main.show_frame()
	if main.world.frame == 0:
		main.show_frame()
	# What was to be heard on the way is not made up for.
	main.sounds.overhear()
	_goal = -1


## The next moment worth seeing, a little before it. After the last one it begins again with the first.
func _next_knockout() -> int:
	var early := int(how.before_knockout_seconds * 60)
	var spots: Array = tape.head.kos.map(func(k): return maxi(k[0] - early, 0))
	var later := spots.filter(func(f): return f > main.world.frame)
	return -1 if spots.is_empty() else later.min() if later else spots.min()


# --- What is pressed ---

func act(what: String) -> void:
	# Going frame by frame does not call the line back: whoever looks that closely wants to see the match.
	if is_over or not main.paused or not what in ["left", "right"]:
		_idle = 0.0
	match what:
		"ok":
			if is_over:
				main.paused = false
				go_to(0)
			else:
				main.paused = not main.paused
			main.menus._sound("ok")
		"left", "right":
			var by := 1 if what == "right" else -1
			if main.paused and not is_over:
				# One by one.
				if by > 0:
					if _goal < 0 and _step():
						main.show_frame()
						main.sounds.tick()
				else:
					go_to(main.world.frame - 1)
			elif not is_over or by < 0:
				main.paused = false
				go_to((_goal if _goal >= 0 else main.world.frame) + by * int(how.jump_seconds * 60))
		"up", "down":
			var to := clampi(_speed_at + (1 if what == "up" else -1), 0, how.speeds.size() - 1)
			if to != _speed_at:
				_speed_at = to
				main._ticks_to_wait = 0
				main.menus._sound("move")
		"more":
			var next := _next_knockout()
			main.menus._sound("move" if next >= 0 else "back")
			if next >= 0:
				main.paused = false
				go_to(next)
		"back":
			main.menus._sound("back")
			main.leave_replay()


# --- Drawing ---

func age(delta: float) -> void:
	_idle += delta


## The mouse has moved: somebody wants to see the line.
func stir() -> void:
	_idle = 0.0


## The line steps aside while somebody just watches.
func _strength() -> float:
	return 1.0 if is_over else clampf((how.hide_after_seconds - _idle) * 3.0 + 1.0, 0.0, 1.0)


func draw(on: Control) -> void:
	if tape == null:
		return
	var size := on.size
	var tag := "REPLAY" if speed() == 1.0 else "REPLAY  x %s" % String.num(speed(), 2)
	Style.write(on, Vector2(24, 40), tag, 26, Style.GOLD, 0.0, 6)
	if main.paused:
		_draw_state(on, Vector2(44 + Style.width(tag, 26), 31), Style.GOLD)
	Style.write(on, Vector2(25, 60), Replays.when_text(tape.head.when), 14, Style.DIM.lightened(0.3), 0.0, 4, Style.plain())
	var a := _strength()
	if a <= 0.0:
		return
	var box := Rect2(size.x * 0.5 - 400, 68, 800, 66)
	Style.bar(on, box, Color(Style.DARK, 0.80 * a))
	var now: int = main.world.frame
	var y := box.position.y + 24.0
	_draw_state(on, Vector2(box.position.x + 38, y), Color(Style.GOLD, a))
	Style.write(on, Vector2(box.position.x + 104, y + 6), Replays.length_text(now), 18, Color(1, 1, 1, a), 0.5)
	Style.write(on, Vector2(box.end.x - 38, y + 6), Replays.length_text(tape.frames), 18, Color(Style.DIM, a), 0.5)
	var line := Rect2(box.position.x + 140, y - 3, box.size.x - 218, 6)
	on.draw_rect(line, Color(0.32, 0.34, 0.44, a))
	main.menus.pointer.spot(line.grow_individual(6.0, 14.0, 6.0, 12.0), func():
		_idle = 0.0
		main.paused = false
		go_to(int((main.menus.pointer.at.x - line.position.x) / line.size.x * tape.frames)))
	on.draw_rect(Rect2(line.position, Vector2(line.size.x * now / tape.frames, line.size.y)), Color(Style.GOLD, a))
	for k in tape.head.kos:
		# Who lost a stock here.
		var x: float = line.position.x + line.size.x * k[0] / tape.frames
		on.draw_rect(Rect2(x - 2.5, y - 10, 5, 20), Color(Style.DARK, a))
		on.draw_rect(Rect2(x - 1.5, y - 9, 3, 18), Color(main.color_of(k[1]), a))
	on.draw_circle(Vector2(line.position.x + line.size.x * now / tape.frames, y), 7.0, Color(1, 1, 1, a), true, -1.0, true)
	var help := "{ok}  Pause     {turn}  %d seconds     {choose}  Speed     {more}  Next knockout     {back}  Leave" % int(how.jump_seconds)
	if is_lost:
		help = "Made with version %s, which plays differently from here on     {back}  Leave" % tape.head.version
	elif is_over:
		help = "{ok}  From the start     {turn}  Back     {more}  Knockouts     {back}  Leave"
	elif main.paused:
		help = "{ok}  Go on     {turn}  Frame by frame     {choose}  Speed     {more}  Next knockout     {back}  Leave"
	main.prompts.write(on, Vector2(size.x * 0.5 + 7, box.end.y - 10), help, 14, Color(Style.DIM.lightened(0.2), a), 0.5)


## A triangle while it runs, and two bars while it stands.
func _draw_state(on: Control, at: Vector2, col: Color) -> void:
	if main.paused:
		on.draw_rect(Rect2(at + Vector2(-7, -9), Vector2(5, 18)), col)
		on.draw_rect(Rect2(at + Vector2(3, -9), Vector2(5, 18)), col)
	else:
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -10), at + Vector2(10, 0), at + Vector2(-6, 10)]), col)
