extends Node
## Playing with friends far away. The host makes a lobby and gets a code of five letters, up to three friends type it
## in, and their games find his by it (net/finder.gd). From then on they talk to him directly, and he passes on what the
## others need to know. The lobby and its code stay until the host closes it: friends can come and go. What they say:
##
##   hello   version, fingerprints and options: do the two games fit together? The host adds whether a match is on
##   lobby   from the host: who sits where, as which fighter, on which team, and ready or not. Everybody is choosing now
##   pick    which fighter, which team, and ready or not
##   rules   the host's rules. They count for all
##   start   the host begins a match: stage, rules, fighters, teams, everybody's options, and which one is yours
##   loaded  everything is on screen here
##   go      from the host: it is on screen everywhere, the match begins
##   want    after a match: "rematch" or "fighters"
##   wants   from the host: what everybody wants so far
##   mend    the host's game as it is, should the games ever differ. See net/rollback.gd

const GameData := preload("res://sim/game_data.gd")
const Pad := preload("res://sim/pad.gd")
const Code := preload("res://net/code.gd")
const Wire := preload("res://net/wire.gd")
const Link := preload("res://net/link.gd")
const Meeting := preload("res://net/meeting.gd")
const Finder := preload("res://net/finder.gd")
const Router := preload("res://net/router.gd")
const Rollback := preload("res://net/rollback.gd")
const ShownOnce := preload("res://view/shown_once.gd")
const Colors := preload("res://view/colors.gd")

const NO_INTERNET := "The internet cannot be reached. The code works for games in the same house"
const WANTS := ["rematch", "fighters"]
## The host and three friends.
const MOST := 4

var main
var how: Dictionary
## "off", "hosting" while the host is alone, "joining" until a guest has a seat, "lobby", "loading", "playing" or
## "results".
var state := "off"
## Which side is ours: the host is player one.
var me := 0
var link
var finder
var router
var roll
## The code of the lobby.
var code := ""
## Something the players should know, for the menus.
var note := ""
## Is that good news?
var note_is_good := false
## The host's friends, in the order of their seats: {peer, habits, id, color, team, ready, side, loaded}. The first of them
## has the seat after his. side is the one he played in the last match or plays in the one that is on, or -1 if he came later.
var friends: Array = []
## Host: friends who are here but have to wait. Guest: a match is on over there, and we get in after it.
var waiting := 0
## What each side wants after a match: "", "rematch" or "fighters", or "gone" for somebody who has left.
var wants: Array = []
## Makes the socket. Tests put another one here.
var make_wire: Callable = func(): return Wire.new()
var make_places: Callable = func(): return how.meeting_places.map(func(address): return Meeting.new(address))

var _port := 0
var _since := 0
var _number := 0
## How long news take from the host to each side and back, as he saw it when the match began.
var _reach: Array = []
var _looked := ""
var _shown_once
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


## Everybody sits together: friends, and we with them.
func is_together() -> bool:
	return state in ["lobby", "loading", "playing", "results"]


func is_playing() -> bool:
	return state in ["loading", "playing"]


func is_host() -> bool:
	return is_on() and link != null and link.is_host


func _now() -> int:
	return Time.get_ticks_msec()


func _say(text: String, good := false) -> void:
	note = text
	note_is_good = good


## What to call somebody. With only two there is no need for numbers.
func name_of(side: int, how_many: int, first := true) -> String:
	if how_many <= 2:
		return "Your friend" if first else "your friend"
	return "P%d" % (side + 1)


## Several of them in one sentence: "P2 and P3".
func names_of(sides: Array, how_many: int, first := true) -> String:
	var all := sides.map(func(s): return name_of(s, how_many, first))
	return all[0] if all.size() == 1 else ", ".join(all.slice(0, -1)) + " and " + all[-1] if all.size() > 1 else ""


# --- Making and joining a lobby ---

func host() -> void:
	leave()
	_say("")
	var wire = make_wire.call()
	_port = wire.open(how.ports)
	if _port < 0:
		_say("Every port for online play is in use. Is the game open more than once?")
		return
	_begin_talks(wire, "hosting")
	router = Router.new()
	if how.open_router:
		router.open(_port, int(how.router_lease_seconds))
	code = Code.make()
	var it := Code.read(code)
	link.wait_for(it.key, MOST - 1)
	finder = Finder.new(link, make_places.call(), it, true, how, _my_address)


func join(text: String) -> void:
	var to := Code.read(text)
	leave()
	if to.is_empty():
		_say("A code has %d letters and digits" % Code.LENGTH)
		return
	_say("")
	_begin_talks(make_wire.call(), "joining")
	code = Code.tidy(text)
	# Whoever sits in the same room or at the same computer is called directly.
	var targets := []
	for port in how.ports:
		targets.append([Link.HERE, int(port)])
		targets.append([Link.EVERYBODY, int(port)])
	link.call_to(to.key, targets)
	finder = Finder.new(link, make_places.call(), to, false, how, _my_address)


func _begin_talks(wire, as_what: String) -> void:
	me = 0
	link = Link.new(wire, how)
	state = as_what
	_since = _now()
	_looked = ""
	friends = []
	waiting = 0
	code = ""
	wants = []
	main.menus.seat(2)
	_own = {"rules": main.rules, "picks": main.menus.everyone().duplicate(true)}


## Ends everything online, and tells the others.
func leave() -> void:
	if state == "off":
		return
	state = "off"
	var was_host: bool = link != null and link.is_host
	_stop_looking()
	if link:
		link.close()
	if router:
		router.close()
	link = null
	router = null
	roll = null
	friends = []
	_shown_once = null
	main.still = false
	if not was_host:
		main.rules = _own.rules
	main.menus.sit_again(_own.picks)


## What to remember for the next time, while a friend's rules are in force.
func own_rules() -> Dictionary:
	return _own.rules


## The same for who we play with at home. Our own fighter is the one we have now.
func own_picks() -> Array:
	var mine: Dictionary = main.menus.picks[me]
	return [_own.picks[0].merged({"id": mine.id, "color": mine.color}, true)] + _own.picks.slice(1)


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


func _stop_looking() -> void:
	if finder:
		finder.close()
	finder = null


## Where the internet can reach this game, as [address, port], for the other one. Empty while there is hope to find out.
func _my_address() -> Array:
	if router and router.state == "asking" and waited() < how.address_patience_ms * 1.5:
		return []
	if link.outside_ip == "" and waited() < how.address_patience_ms:
		return []
	var is_let_in: bool = router != null and router.state == "open"
	if is_let_in and link.outside_ip == "" and router.outside_ip != "":
		return [router.outside_ip, _port]
	if link.outside_ip == "":
		return [Finder.NOWHERE, 0]
	return [link.outside_ip, _port if is_let_in and router.outside_ip in ["", link.outside_ip] else link.outside_port]


## How it goes with those who are not in yet, and when it makes no sense to go on.
func _look() -> void:
	finder.tick()
	if link.is_host:
		var text := ""
		if finder.is_blocked():
			text = "A friend's game cannot get through to yours. Try it the other way round: let them make the lobby"
		elif finder.is_found:
			text = "A friend has the code and is connecting"
		elif finder.is_shut() and friends.is_empty():
			text = NO_INTERNET
		# Only says something new, or it would talk over everything else.
		if text != _looked:
			if text != "" or note == _looked:
				_say(text, finder.is_found and not finder.is_blocked())
			_looked = text
	elif finder.is_in_vain():
		_fall_back("There is no lobby with this code. Check the letters, and that the lobby is still open")
	elif finder.is_shut() and waited() > how.nobody_after_ms:
		_fall_back("The internet cannot be reached, and nobody in your house has this lobby")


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
	for p in link.peers.duplicate():
		if not p.is_greeted:
			p.is_greeted = true
			_greet(p)
		while link and not p.inbox.is_empty():
			_hear(p, p.inbox.pop_front())
		if link == null:
			return false
		if link.is_host and (p.state == "lost" or p.until > 0 and _now() > p.until):
			_lose(p)
	if link.state == "lost":
		_fall_back({"left": "The host has closed the lobby", "silent": "The connection to the host is gone", "full": "This lobby is full. Up to four can play together"}[link.why])
		return false
	if finder and link.state == "joined":
		_stop_looking()
	if finder:
		_look()
	match state:
		"loading":
			_listen()
			return true
		"playing":
			_play()
			return true
		"results":
			_finish_telling()
			main.world.step([])
			return true
		"lobby":
			_finish_telling()
	return false


## The peer this side is reached by, or null: for a guest that is always the host.
func _line_to(side: int):
	if not link.is_host:
		return link.peers[0] if link.peers else null
	var at := friends.find_custom(func(f): return f.side == side)
	return friends[at].peer if at >= 0 else null


func _friend_of(peer) -> Dictionary:
	var at := friends.find_custom(func(f): return f.peer == peer)
	return friends[at] if at >= 0 else {}


## Everybody but us who is still here and plays the match that is on, or in the lobby the next one.
func _players() -> Array:
	return friends.filter(func(f): return f.side > 0 or state == "lobby")


func _tell_all(m: Dictionary) -> void:
	for f in friends:
		f.peer.say(m)


## Takes in the inputs that have arrived. Those of a match that is over go nowhere.
func _listen() -> void:
	for p in link.peers:
		var side := 0
		if link.is_host:
			side = _friend_of(p).get("side", -1)
		if roll and side >= 0:
			roll.pings[side] = p.ping_ms
			for b in p.casts:
				roll.hear(side, b)
		p.casts.clear()


## The others may still need the last inputs to get to the end of the match.
func _finish_telling() -> void:
	_listen()
	if roll and not roll.is_all_told():
		roll.tell()


func _cast(side: int, bytes: PackedByteArray) -> void:
	var line = _line_to(side)
	if line:
		line.cast(bytes)


func _greet(peer) -> void:
	if _prints.is_empty():
		_prints = GameData.fingerprints()
	peer.say({"t": "hello", "version": int(how.version), "game": game_version(), "engine": Engine.get_version_info().string, "data": _prints.data, "code": _prints.code, "habits": _habits()})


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
func _hear(peer, m: Dictionary) -> void:
	if m.t == "hello":
		_hear_hello(peer, m)
	elif link.is_host:
		var f := _friend_of(peer)
		if not f.is_empty():
			_hear_friend(f, m)
	else:
		_hear_host(m)


func _hear_hello(peer, m: Dictionary) -> void:
	var fits: bool = m.get("version") == int(how.version) and m.get("game") == game_version() and m.get("data") == _prints.data and m.get("engine") == Engine.get_version_info().string \
			and (_prints.code == 0 or m.get("code") == 0 or m.get("code") == _prints.code)
	if not link.is_host:
		if not fits:
			_fall_back("Your friend has another version of the game. Everybody needs exactly the same one")
		return
	if not fits:
		# The other one hears our hello, finds the same, and leaves. If not, we see to it.
		peer.until = _now() + 4000
		_say("Somebody with another version of the game tried to join. Everybody needs exactly the same one")
		return
	if not _friend_of(peer).is_empty():
		return
	friends.append({"peer": peer, "habits": _clean_habits(m.get("habits")), "id": main.data.settings.roster[friends.size() % main.data.settings.roster.size()], "color": 0,
		"team": main.menus.smaller_team([main.menus.picks[0]] + friends), "ready": false, "side": -1, "loaded": false})
	peer.say({"t": "rules", "rules": main.rules})
	if state in ["hosting", "lobby"]:
		_say("Your friend is here" if friends.size() == 1 else "P%d is here" % (friends.size() + 1), true)
		main.sounds.play("revive")
		_gather(state == "hosting")
	else:
		waiting += 1
		peer.say({"t": "wait"})


func _hear_friend(f: Dictionary, m: Dictionary) -> void:
	match m.t:
		"pick":
			if m.get("id") in main.data.settings.roster:
				f.id = m.id
				f.color = Colors.clean(m.id, _whole(m.get("color")))
				f.team = clampi(_whole(m.get("team")), 0, 1)
				f.ready = m.get("ready") == true
				if state == "lobby":
					_tell_seats()
					_show_seats()
		"loaded":
			if m.get("match") == _number and f.side > 0:
				f.loaded = true
				_start_when_ready()
		"want":
			if m.get("what") in WANTS and state in ["playing", "results"] and f.side > 0:
				wants[f.side] = m.what
				_tell_all({"t": "wants", "wants": wants})
				_decide()


func _hear_host(m: Dictionary) -> void:
	match m.t:
		"rules":
			main.rules = _clean_rules(m.get("rules"))
		"lobby":
			_hear_lobby(m)
		"wait":
			waiting = 1
		"start":
			if state != "joining":
				_begin(m)
		"go":
			if state == "loading" and m.get("match") == _number:
				state = "playing"
		"wants":
			if state in ["playing", "results"] and m.get("wants") is Array and m.wants.size() == wants.size():
				var mine: String = wants[me]
				wants = m.wants.map(func(w): return w if w is String else "")
				if wants[me] == "":
					# Ours is still on its way.
					wants[me] = mine
		"mend":
			if state == "playing" and m.get("match") == roll.number and m.get("picture") is Array and m.picture.size() == main.world.fighters.size() + 5 and m.get("frame") is int and m.get("epoch") is int:
				roll.mend(m)
				# Our presses alone do not make the host's match, and some of his may be missing.
				main.replays.give_up()


# --- In the lobby ---

## The host: everybody who is here sits down and chooses. At first, after a match, and when somebody comes or goes.
func _gather(afresh: bool) -> void:
	state = "lobby"
	link.patience = int(how.silent_ms)
	waiting = 0
	wants = []
	if afresh:
		for f in friends:
			f.ready = false
	_show_seats()
	if afresh:
		main.menus.meet_online()
	else:
		_tell_seats()


## How the seats look, for everybody but us as they are here.
func _seats() -> Array:
	var p: Dictionary = main.menus.picks[0]
	return [{"id": p.id, "color": p.color, "team": p.team, "ready": p.ready and state == "lobby"}] + friends.map(func(f): return {"id": f.id, "color": f.color, "team": f.team, "ready": f.ready})


func _tell_seats() -> void:
	var seats := _seats()
	for i in friends.size():
		friends[i].peer.say({"t": "lobby", "seats": seats, "you": i + 1})


## Puts everybody on his seat in the select. What we have chosen ourselves stays.
func _show_seats() -> void:
	main.menus.seat_friends(_seats())


func _hear_lobby(m: Dictionary) -> void:
	if not m.get("seats") is Array or m.seats.size() < 2 or m.seats.size() > MOST or not m.get("you") is int or m.you < 1 or m.you >= m.seats.size():
		return
	var seats := []
	for s in m.seats:
		if not s is Dictionary or not s.get("id") in main.data.settings.roster:
			return
		seats.append({"id": s.id, "color": Colors.clean(s.id, _whole(s.get("color"))), "team": clampi(_whole(s.get("team")), 0, 1), "ready": s.get("ready") == true})
	var afresh := state != "lobby"
	var was := me
	me = m.you
	waiting = 0
	if afresh:
		if state == "joining":
			_say("You are in", true)
			main.sounds.play("revive")
			was = 0
			# The host has put us where somebody is missing.
			main.menus.picks[0].team = seats[me].team
		state = "lobby"
		wants = []
	elif seats.size() < main.menus.picks.size():
		_say("Somebody has left")
	elif seats.size() > main.menus.picks.size():
		_say("P%d is here" % seats.size(), true)
	main.menus.seat_friends(seats, was)
	if afresh:
		main.menus.meet_online()


## Our own choice. The host tells everybody how all sit.
func tell_pick() -> void:
	if state != "lobby":
		return
	if link.is_host:
		_tell_seats()
	else:
		var p: Dictionary = main.menus.picks[me]
		link.peers[0].say({"t": "pick", "id": p.id, "color": p.color, "team": p.team, "ready": p.ready})


func tell_rules() -> void:
	if is_host():
		_tell_all({"t": "rules", "rules": main.rules})


## The host has lost somebody.
func _lose(peer) -> void:
	var f := _friend_of(peer)
	link.remove(peer)
	if f.is_empty():
		return
	var in_lobby := state == "lobby"
	var many: int = 1 + friends.size() if in_lobby else main.world.fighters.size()
	var side: int = friends.find(f) + 1 if in_lobby else f.side
	var was_heard: bool = peer.why == "left"
	var who := name_of(side, many, was_heard) if side > 0 else "Somebody" if was_heard else "somebody"
	_say(("%s has left" if was_heard else "The connection to %s is gone") % who)
	friends.erase(f)
	if roll and f.side > 0:
		roll.drop(f.side)
	if side < 0:
		waiting -= 1
		return
	if _players().is_empty():
		# Nobody left to play with. The lobby stays open, also for whoever has just gone.
		_play_no_more()
		return
	match state:
		"lobby":
			_gather(false)
		"loading", "playing":
			wants[f.side] = "gone"
			_tell_all({"t": "wants", "wants": wants})
			_start_when_ready()
		"results":
			wants[f.side] = "gone"
			_tell_all({"t": "wants", "wants": wants})
			_decide()


## The match is over for want of others. Whoever waits outside comes in now.
func _play_no_more() -> void:
	roll = null
	main.still = false
	if friends.is_empty():
		state = "hosting"
		wants = []
		note += ". The lobby is still open"
		main.menus.wait_in_lobby()
	else:
		_gather(true)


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


## The host has chosen the stage, or everybody wants to go on. Those who wait outside have to wait on.
func start(fresh_set: bool) -> void:
	var players := _players()
	if players.is_empty():
		return
	var mine: Dictionary = main.menus.picks[0]
	if main.rules.teams and players.all(func(f): return f.team == mine.team):
		# A whole team has left, or somebody has just changed sides.
		_gather(true)
		_say("Somebody has to be on the other team")
		return
	var sides := [0] + players.map(func(f): return f.side)
	if fresh_set or main.wins.max() >= main.wins_needed():
		main.wins = sides.map(func(_s): return 0)
	else:
		# Somebody may have left since the last match. The others keep what they have won.
		main.wins = sides.map(func(s): return main.wins[s])
	for f in friends:
		f.side = players.find(f) + 1 if f in players else -1
		f.loaded = false
	var picks := [mine] + players
	var m := {"t": "start", "match": (_number + 1) & 255, "stage": main.next_stage(), "rules": _clean_rules(main.rules), "fighters": picks.map(func(p): return p.id), "colors": Colors.apart(picks), "teams": picks.map(func(p): return p.team), "wins": main.wins,
		"habits": [_habits()] + players.map(func(f): return f.habits), "reach": [0.0] + players.map(func(f): return f.peer.ping_ms), "you": 0}
	for f in players:
		f.peer.say(m.merged({"you": f.side}, true))
	_begin(m)


func _is_fair(m: Dictionary) -> bool:
	for key in ["fighters", "habits", "wins", "colors", "teams", "reach"]:
		if not m.get(key) is Array or m[key].size() != m.fighters.size():
			return false
	if not m.teams.all(func(t): return t is int and t in [0, 1]) or _clean_rules(m.get("rules")).teams and m.teams.min() == m.teams.max():
		return false
	return m.get("stage") in main.data.settings.stages and m.fighters.size() >= 2 and m.fighters.size() <= MOST and m.fighters.all(func(id): return id in main.data.settings.roster) \
		and m.get("you") is int and m.you >= 0 and m.you < m.fighters.size() and (m.you == 0) == link.is_host


func _begin(m: Dictionary) -> void:
	if not m.get("fighters") is Array or not _is_fair(m):
		_fall_back("Your friend's game said something that makes no sense")
		return
	var count: int = m.fighters.size()
	_number = _whole(m.get("match")) & 255
	me = m.you
	wants = m.fighters.map(func(_id): return "")
	state = "loading"
	note = ""
	main.menus.close()
	main.rules = _clean_rules(m.get("rules"))
	main.wins = m.wins.map(func(n): return _whole(n))
	# The host settles what everybody wears, in case several reached for the same.
	var worn := range(count).map(func(i): return Colors.clean(m.fighters[i], _whole(m.colors[i])))
	if not link.is_host:
		main.menus.seat_friends(range(count).map(func(i): return {"id": m.fighters[i], "color": worn[i], "team": m.teams[i], "ready": false}))
	main.menus.picks[me].merge({"id": m.fighters[me], "color": worn[me], "team": m.teams[me]}, true)
	_reach = m.reach.map(func(r): return clampf(r, 0.0, 5000.0) if r is float and is_finite(r) else 0.0)
	main.begin_online(m.stage, m.fighters, m.habits.map(_clean_habits), me, worn, m.teams)
	roll = Rollback.new(main.world, how, me, _number, _delay(), _cast)
	# With several others, one who is gone must not stop them for long.
	link.patience = int(how.silent_ms if count == 2 or not link.is_host else how.silent_among_many_ms)
	_shown_once = ShownOnce.new()
	_sound_memory = {main.world.frame: main.sounds.memory()}
	roll.before = _before_again
	roll.after = _after_frame
	roll.certain = main.replays.hear
	if link.is_host:
		_start_when_ready()
	else:
		link.peers[0].say({"t": "loaded", "match": _number})


## How many frames an input waits. More of them for a slower line, so that most arrive in time. What counts is the way
## to the one who is furthest off: to the host, and from there on to him.
func _delay() -> int:
	var chosen: int = int(main.data.settings.online_delay_frames)
	if chosen >= 0:
		return mini(chosen, int(how.most_delay_frames))
	var furthest := 0.0
	for i in _reach.size():
		if i != me:
			furthest = maxf(furthest, _reach[i])
	for step in how.delay_by_ping:
		if _reach[me] + furthest <= step[0]:
			return int(step[1])
	return 2


func _start_when_ready() -> void:
	if state == "loading" and link.is_host and _players().all(func(f): return f.loaded):
		state = "playing"
		for f in _players():
			f.peer.say({"t": "go", "match": _number})


# --- Playing ---

func _play() -> void:
	_listen()
	var moved: bool = roll.tick(_read)
	if link.is_host and roll.is_split and _now() - _mended_at > how.mend_every_ms:
		_mended_at = _now()
		var it: Dictionary = roll.mend_message()
		for f in _players():
			f.peer.say(it)
	main.still = not moved
	if moved:
		_show()
		if main.is_match_done():
			state = "results"
			main.finish_match()
			# Somebody may have been quicker to choose.
			_decide()


## Our pad. With a menu open the fighter stands still, but the match goes on.
func _read():
	var pad = Pad.new() if main.menus.is_open() else main.devices.read(me, main.data.settings, true)
	main.devices.clear_latched()
	return pad


func _before_again(frame: int) -> void:
	_again = true
	_shown_once.before(frame)
	if _sound_memory.has(frame - 1):
		main.sounds.remember(_sound_memory[frame - 1])


func _after_frame(frame: int, _is_again: bool) -> void:
	for e in main.world.events:
		_shown_once.note(frame, e)
	for s in main.sounds.overhear():
		_shown_once.note(frame, s)
	_sound_memory[frame] = main.sounds.memory()
	_sound_memory.erase(frame - ShownOnce.KEPT)


## All views see one frame, however many were played.
func _show() -> void:
	var events := []
	for what in _shown_once.take(roll.known):
		if what is Dictionary:
			events.append(what)
		else:
			main.sounds.play_note(what)
	main.world.events = events
	main.replays.note(events, roll.known)
	if _again:
		_again = false
		for v in main.fighter_views:
			v.replayed = true
	main.show_frame()
	main.sounds.hear_events()
	main.rumble.tick()


## Whom the match stands still for, as "your friend" or "P2 and P3", or "" if it does not.
func waits_for() -> String:
	var many: int = main.world.fighters.size()
	if state == "loading":
		var slow := _players().filter(func(f): return not f.loaded).map(func(f): return f.side) if link.is_host else []
		return names_of(slow, many, false) if slow else "the others" if many > 2 else "your friend"
	if state != "playing":
		return ""
	if not link.is_host and link.peers[0].quiet_for() > how.waiting_shown_ms:
		return name_of(0, many, false)
	return names_of(roll.late_ones(), many, false) if roll.stood * 1000.0 / 60.0 > how.waiting_shown_ms else ""


## How long news take, in milliseconds: to the host and back, or for him to the slowest friend.
func ping_ms() -> int:
	return roundi(link.peers.map(func(p): return p.ping_ms).max()) if link and link.peers else 0


# --- After a match ---

func want(what: String) -> void:
	if state != "results":
		return
	wants[me] = what
	if link.is_host:
		_tell_all({"t": "wants", "wants": wants})
		_decide()
	else:
		link.peers[0].say({"t": "want", "what": what})


## The host does what everybody wants. One who wants to change is enough to go back.
func _decide() -> void:
	if state != "results" or not link.is_host:
		return
	if "fighters" in wants:
		_gather(true)
	elif wants.all(func(w): return w in ["rematch", "gone"]):
		start(false)
