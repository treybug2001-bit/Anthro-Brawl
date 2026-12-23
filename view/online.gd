extends Node
## Playing with somebody far away. The host makes a lobby and gets a code, a friend types it in, and from then on the two
## games talk to each other directly: no server in between. What they say:
##
##   hello   version, fingerprints and options: do the two games fit together?
##   pick    which fighter, and ready or not
##   rules   the host's rules. They count for both
##   start   the host begins a match: stage, rules, fighters, everybody's options
##   loaded  everything is on screen here. The match begins when both have said so
##   want    after a match: "rematch" or "fighters"
##   mend    the host's game as it is, should the two ever differ. See net/rollback.gd

const GameData := preload("res://sim/game_data.gd")
const Pad := preload("res://sim/pad.gd")
const Code := preload("res://net/code.gd")
const Wire := preload("res://net/wire.gd")
const Link := preload("res://net/link.gd")
const Router := preload("res://net/router.gd")
const Rollback := preload("res://net/rollback.gd")
const Replay := preload("res://view/replay.gd")

const NOWHERE := "0.0.0.0"
const WANTS := ["rematch", "fighters"]

var main
var how: Dictionary
## "off", "hosting", "joining", "lobby", "loading", "playing" or "results".
var state := "off"
## Which side is ours: the host is player one.
var me := 0
var link
var router
var roll
## The code of our lobby, once it is known.
var code := ""
## For the host, when the friend cannot get in by the code alone.
var reply_code := ""
## Something the players should know, for the menus.
var note := ""
## Is that good news?
var note_is_good := false
## What each side wants after a match: "", "rematch" or "fighters".
var wants := ["", ""]
## Makes the socket. Tests put another one here.
var make_wire: Callable = func(): return Wire.new()

var _port := 0
var _since := 0
var _number := 0
var _their_habits := {}
var _loaded := [false, false]
var _greeted := false
var _replay
var _sound_memory := {}
var _again := false
var _mended_at := -99999
var _prints := {}
## Our own rules and fighters, for when we are alone again.
var _own := {}


func _ready() -> void:
	how = GameData.load_json("res://data/net.json")


func _exit_tree() -> void:
	leave()


func is_on() -> bool:
	return state != "off"


## Two games are connected.
func is_together() -> bool:
	return state in ["lobby", "loading", "playing", "results"]


func is_playing() -> bool:
	return state in ["loading", "playing"]


func is_host() -> bool:
	return is_on() and me == 0


func _now() -> int:
	return Time.get_ticks_msec()


func _say(text: String, good := false) -> void:
	note = text
	note_is_good = good


# --- Making and joining a lobby ---

func host() -> void:
	leave()
	_say("")
	var wire = make_wire.call()
	_port = wire.open(how.ports)
	if _port < 0:
		_say("Every port for online play is in use. Is the game open more than once?")
		return
	_begin_talks(wire, 0, "hosting")
	_chance = randi()
	# Nobody can know this one. The real key comes with the code.
	link.wait_for(randi() | 1 << 31)
	router = Router.new()
	if how.open_router:
		router.open(_port, int(how.router_lease_seconds))


func join(text: String) -> void:
	var to := Code.read(text)
	leave()
	if to.is_empty():
		_say("That is not a code. Check every letter: there is no O, 0, I or 1 in it")
		return
	if to.reply:
		_say("That is a reply code. It is for the one who made the lobby")
		return
	_say("")
	_begin_talks(make_wire.call(), 1, "joining")
	# Whoever sits in the same room or at the same computer is called directly.
	var targets := [] if to.ip == NOWHERE else [[to.ip, to.port]]
	for port in how.ports:
		targets.append([Link.HERE, int(port)])
		targets.append([Link.EVERYBODY, int(port)])
	link.call_to(to.key, targets)


## The host types in the code the friend's game shows when it gets no answer.
func let_in(text: String) -> bool:
	var to := Code.read(text)
	if to.is_empty():
		_say("That is not a code. Check every letter: there is no O, 0, I or 1 in it")
	elif not to.reply:
		_say("That is the code of a lobby. This needs the one your friend's game shows after a few seconds")
	else:
		link.knock_at([to.ip, to.port])
		_say("Calling your friend's game now", true)
		return true
	return false


func _begin_talks(wire, side: int, as_what: String) -> void:
	me = side
	link = Link.new(wire, how)
	state = as_what
	_since = _now()
	_greeted = false
	code = ""
	reply_code = ""
	wants = ["", ""]
	_own = {"rules": main.rules, "picks": main.menus.picks.duplicate(true)}


## Ends everything online, and tells the other one.
func leave() -> void:
	if state == "off":
		return
	state = "off"
	if link:
		link.close()
	if router:
		router.close()
	link = null
	router = null
	roll = null
	_replay = null
	main.still = false
	if me == 1:
		main.rules = _own.rules
	main.menus.picks = _own.picks


## What to remember for the next time, while a friend's rules are in force.
func own_rules() -> Dictionary:
	return _own.rules


## Back in the menu for playing online, with a word on why.
func _fall_back(why: String) -> void:
	var was := state
	leave()
	_say(why)
	if was in ["loading", "playing", "results", "lobby"]:
		main.to_title()
		main.menus.go_to("online")
	elif main.menus.screen == "lobby":
		main.menus.open("online")


## A code can be made once we know how the internet sees us. Without an answer it still works in the same house.
func _make_code() -> void:
	if router.state == "asking" and _now() - _since < how.address_patience_ms * 1.5:
		return
	if link.outside_ip == "" and _now() - _since < how.address_patience_ms:
		return
	var ip: String = link.outside_ip if link.outside_ip != "" else router.outside_ip
	var port: int = link.outside_port
	if router.state == "open" and (link.outside_ip == "" or router.outside_ip in ["", link.outside_ip]):
		port = _port
	if ip == "":
		ip = NOWHERE
		# Nobody needs this port. It keeps two lobbies in one house from having the same code.
		port = _chance >> 5 & 0xFFFF
		_say("The internet cannot be reached. The code works for games in the same house")
	var fresh := Code.make(ip, port, false, _chance)
	if fresh != code:
		if code != "":
			_say("Your address has changed. This is the new code")
		code = fresh
		link.wait_for(Code.read(code).key)


var _chance := 0


## Milliseconds since we began to host or to call.
func waited() -> int:
	return _now() - _since


# --- Every tick ---

## True if there is a match online, which then moves the world by itself.
func tick() -> bool:
	if link == null:
		return false
	link.tick()
	if router:
		router.tick()
	if state == "hosting":
		_make_code()
	elif state == "joining" and reply_code == "" and waited() > how.reply_code_after_ms and link.outside_ip != "":
		reply_code = Code.make(link.outside_ip, link.outside_port, true, randi())
	if link.state == "joined" and not _greeted:
		_greeted = true
		_say("")
		_greet()
	while link and not link.inbox.is_empty():
		_hear(link.inbox.pop_front())
	if link and link.state == "lost":
		_fall_back({"left": "Your friend has left", "silent": "The connection to your friend is gone", "full": "Somebody else is playing in this lobby already"}[link.why])
	match state:
		"loading":
			link.casts.clear()
			return true
		"playing":
			_play()
			return true
		"results":
			link.casts.clear()
			_tell_the_end()
			main.world.step([])
			return true
		"lobby":
			link.casts.clear()
			_tell_the_end()
	return false


## The other one may still need our last inputs to get to the end of the match.
func _tell_the_end() -> void:
	if roll and roll.theirs_known < roll.last_given():
		roll.tell()


func _greet() -> void:
	if _prints.is_empty():
		_prints = GameData.fingerprints()
	link.say({"t": "hello", "version": int(how.version), "game": game_version(), "engine": Engine.get_version_info().string, "data": _prints.data, "code": _prints.code, "habits": _habits()})


## Which release this is. A finished build cannot compare its code, so the number has to change with every release.
static func game_version() -> String:
	return ProjectSettings.get_setting("application/config/version", "")


## Options of ours that change what a press does in the simulation.
func _habits() -> Dictionary:
	return {"tap_jump": main.data.settings.tap_jump, "input_buffer_frames": int(main.data.settings.input_buffer_frames)}


static func _clean_habits(h: Variant) -> Dictionary:
	if not h is Dictionary:
		h = {}
	return {"tap_jump": h.get("tap_jump") is bool and h.tap_jump, "input_buffer_frames": clampi(_whole(h.get("input_buffer_frames")), 0, 9)}


static func _whole(v: Variant) -> int:
	return int(v) if v is int or v is float and is_finite(v) else 0


## Whatever comes in is only believed as far as it makes sense.
func _hear(m: Dictionary) -> void:
	match m.t:
		"hello":
			_hear_hello(m)
		"pick":
			if state in ["lobby", "results"] and m.get("id") in main.data.settings.roster:
				var p: Dictionary = main.menus.picks[1 - me]
				if p.id != m.id or not p.ready and m.get("ready") == true:
					main.sounds.play("menu_pick" if m.get("ready") == true else "menu_move")
				p.id = m.id
				p.ready = m.get("ready") == true
				if not p.ready and main.menus.screen == "stage":
					main.menus.open("select")
		"rules":
			if me == 1:
				main.rules = _clean_rules(m.get("rules"))
		"start":
			if me == 1 and state in ["lobby", "results"]:
				_begin(m)
		"loaded":
			if m.get("match") == _number:
				_loaded[1 - me] = true
				_start_when_ready()
		"want":
			if m.get("what") in WANTS and state in ["playing", "results"]:
				wants[1 - me] = m.what
				_decide()
		"mend":
			if me == 1 and state == "playing" and m.get("match") == roll.number and m.get("picture") is Array and m.picture.size() == 7 and m.get("frame") is int and m.get("epoch") is int:
				roll.mend(m)


func _hear_hello(m: Dictionary) -> void:
	if state in ["hosting", "joining"]:
		if m.get("version") != int(how.version) or m.get("game") != game_version() or m.get("data") != _prints.data or m.get("engine") != Engine.get_version_info().string \
				or _prints.code != 0 and m.get("code") != 0 and m.get("code") != _prints.code:
			# The other one hears our hello and finds the same.
			_fall_back("Your friend has another version of the game. Both need exactly the same one")
			return
		_their_habits = _clean_habits(m.get("habits"))
		state = "lobby"
		_say("Your friend is here", true)
		main.sounds.play("revive")
		main.menus.meet_online()
		if me == 0:
			tell_rules()
		tell_pick()


# --- In the lobby ---

func tell_pick() -> void:
	if is_together():
		var p: Dictionary = main.menus.picks[me]
		link.say({"t": "pick", "id": p.id, "ready": p.ready})


func tell_rules() -> void:
	if is_together() and me == 0:
		link.say({"t": "rules", "rules": main.rules})


## Rules from the other side. Both games clean them in the same way, so both play by the same ones.
func _clean_rules(r: Variant) -> Dictionary:
	var out: Dictionary = main.data.rules.duplicate()
	if r is Dictionary:
		for key in out:
			if typeof(r.get(key)) == typeof(out[key]) or out[key] is float and r.get(key) is int:
				out[key] = r[key]
	out.stocks = clampi(_whole(out.stocks), 0, 10)
	out.minutes = clampi(_whole(out.minutes), 0, 20)
	if out.stocks == 0 and out.minutes == 0:
		out.minutes = 8
	if not out.tie in ["percent", "sudden death"]:
		out.tie = "percent"
	if not _whole(out.set_length) in [1, 3, 5]:
		out.set_length = 1
	out.start_percent = clampi(_whole(out.start_percent), 0, 150)
	out.launch_rate = clampf(out.launch_rate, 0.5, 2.0) if is_finite(out.launch_rate) else 1.0
	return out


## The host has chosen the stage, or both want to go on.
func start(fresh_set: bool) -> void:
	if fresh_set or main.wins.max() >= main.wins_needed():
		main.wins = [0, 0]
	var ids: Array = main.menus.picks.map(func(p): return p.id)
	var m := {"t": "start", "match": (_number + 1) & 255, "stage": main.next_stage(), "rules": _clean_rules(main.rules), "fighters": ids, "wins": main.wins, "habits": [_habits(), _their_habits]}
	link.say(m)
	_begin(m)


func _begin(m: Dictionary) -> void:
	if not m.get("stage") in main.data.settings.stages or not m.get("fighters") is Array or m.fighters.size() != 2 or m.fighters.any(func(id): return not id in main.data.settings.roster) \
			or not m.get("habits") is Array or m.habits.size() != 2 or not m.get("wins") is Array or m.wins.size() != 2:
		_fall_back("Your friend's game said something that makes no sense")
		return
	_number = _whole(m.get("match")) & 255
	wants = ["", ""]
	_loaded = [false, false]
	state = "loading"
	main.menus.close()
	main.rules = _clean_rules(m.get("rules"))
	main.wins = m.wins.map(func(n): return _whole(n))
	for i in 2:
		main.menus.picks[i].id = m.fighters[i]
	main.begin_online(m.stage, m.fighters, m.habits.map(_clean_habits), me)
	roll = Rollback.new(main.world, how, me, _number, _delay(), func(b): link.cast(b))
	_replay = Replay.new()
	_sound_memory = {main.world.frame: main.sounds.memory()}
	roll.before = _before_again
	roll.after = _after_frame
	_loaded[me] = true
	link.say({"t": "loaded", "match": _number})
	_start_when_ready()


## How many frames an input waits. More of them for a slower line, so that most arrive in time.
func _delay() -> int:
	var chosen: int = int(main.data.settings.online_delay_frames)
	if chosen >= 0:
		return mini(chosen, int(how.most_delay_frames))
	for step in how.delay_by_ping:
		if link.ping_ms <= step[0]:
			return int(step[1])
	return 2


func _start_when_ready() -> void:
	if state == "loading" and _loaded[0] and _loaded[1]:
		state = "playing"


# --- Playing ---

func _play() -> void:
	roll.ping_ms = link.ping_ms
	for b in link.casts:
		roll.hear(b)
	link.casts.clear()
	var moved: bool = roll.tick(_read)
	if me == 0 and roll.is_split and _now() - _mended_at > how.mend_every_ms:
		_mended_at = _now()
		link.say(roll.mend_message())
	main.still = not moved
	if moved:
		_show()
		if main.is_match_done():
			state = "results"
			main.finish_match()
			# He may have been quicker to choose.
			_decide()


## Our pad. With a menu open the fighter stands still, but the match goes on.
func _read():
	var pad = Pad.new() if main.menus.is_open() else main.devices.read(me, main.data.settings, true)
	main.devices.clear_latched()
	return pad


func _before_again(frame: int) -> void:
	_again = true
	_replay.before(frame)
	if _sound_memory.has(frame - 1):
		main.sounds.remember(_sound_memory[frame - 1])


func _after_frame(frame: int, _is_again: bool) -> void:
	for e in main.world.events:
		_replay.note(frame, e)
	for s in main.sounds.overhear():
		_replay.note(frame, s)
	_sound_memory[frame] = main.sounds.memory()
	_sound_memory.erase(frame - Replay.KEPT)


## All views see one frame, however many were played.
func _show() -> void:
	var events := []
	for what in _replay.take(roll.known):
		if what is Dictionary:
			events.append(what)
		else:
			main.sounds.play(what[0], what[1], what[2])
	main.world.events = events
	if _again:
		_again = false
		for v in main.fighter_views:
			v.replayed = true
	main.show_frame()
	main.sounds.hear_events()


## Nothing has come from the other side for a moment, and the match stands still.
func is_line_quiet() -> bool:
	return state == "playing" and link.quiet_for() > how.waiting_shown_ms or state == "loading"


# --- After a match ---

func want(what: String) -> void:
	if state != "results":
		return
	wants[me] = what
	link.say({"t": "want", "what": what})
	_decide()


func _decide() -> void:
	if state != "results":
		return
	if "fighters" in wants:
		wants = ["", ""]
		state = "lobby"
		main.menus.meet_online()
		tell_pick()
	elif wants == ["rematch", "rematch"] and me == 0:
		start(false)
