extends "res://tests/base.gd"
## Playing online, over a pretended internet: lobby codes, two games finding each other through all kinds of routers,
## messages on a bad line, and matches with rollback. Run:
##   Godot --headless --path . --script res://tests/run_net_tests.gd [-- 1/6]

const Code := preload("res://net/code.gd")
const Link := preload("res://net/link.gd")
const Finder := preload("res://net/finder.gd")
const Meeting := preload("res://net/meeting.gd")
const FakeMeeting := preload("res://tests/fake_meeting.gd")
const Rollback := preload("res://net/rollback.gd")
const Keeper := preload("res://sim/keeper.gd")
const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const FakeNet := preload("res://tests/fake_net.gd")
const Replay := preload("res://view/replay.gd")
const TICK := 17

var how: Dictionary = GameData.load_json("res://data/net.json")


# --- Codes ---

func test_codes() -> void:
	var codes := {}
	for i in 3000:
		codes[Code.make()] = true
	check("codes have five letters or digits, none of which look alike", codes.keys().all(func(c): return c.length() == 5 and Code.tidy(c) == c and not c.contains("O") and not c.contains("0") and not c.contains("I") and not c.contains("1")))
	check("and every lobby gets another one", codes.size() > 2990, codes.size())
	var one := Code.read("K7M2X")
	check("both games work out the same from a code", Code.read(" k7-m2x\n") == one and one.place.length() == 32 and one.lock.size() == 32)
	var other := Code.read("K7M2Y")
	check("and something else from another", one.place != other.place and one.key != other.key and one.lock != other.lock)
	check("the place does not tell the code", not one.place.to_upper().contains("K7M2X"))
	check("too short is no code", Code.read("ABCD").is_empty() and Code.read("").is_empty() and Code.read("AB-01").is_empty())
	var began := Time.get_ticks_msec()
	Code.read("ABCDE")
	check("that takes no time worth mentioning", Time.get_ticks_msec() - began < 60, Time.get_ticks_msec() - began)


func test_what_is_said_is_locked() -> void:
	var lock: PackedByteArray = Code.read("K7M2X").lock
	var wrong := 0
	for text in ["ask 123 81.0.0.1 47600", "x", "", "exactly8", "just 24 letters in here!", "Grüße"]:
		wrong += int(Code.unseal(Code.seal(text, lock), lock) != text)
	check("what is locked can be read again", wrong == 0, wrong)
	var sealed := Code.seal("ask 123 81.0.0.1 47600", lock)
	check("it looks different every time", sealed != Code.seal("ask 123 81.0.0.1 47600", lock))
	check("somebody with another code cannot read it", Code.unseal(sealed, Code.read("K7M2Y").lock) == "")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var believed := 0
	for i in 600:
		var bad := sealed
		match i % 4:
			0:
				var at := rng.randi() % sealed.length()
				bad = sealed.left(at) + "0123456789abcdef"[("0123456789abcdef".find(sealed[at]) + 1 + rng.randi() % 15) % 16] + sealed.substr(at + 1)
			1:
				bad = sealed.left(rng.randi() % sealed.length())
			2:
				bad = "z".repeat(rng.randi() % 200)
			3:
				bad = "ab".repeat(16 * (rng.randi() % 40))
		believed += int(Code.unseal(bad, lock) != "")
	check("nothing that was changed or made up is believed", believed == 0, believed)


# --- Finding each other ---

func _run_links(net, links: Array, ms: int, until := Callable()) -> int:
	for t in range(0, ms, TICK):
		net.pass_time(TICK)
		for l in links:
			l.tick()
		if until.is_valid() and until.call():
			return t
	return -1


func _both_in(links: Array) -> bool:
	return links.all(func(l): return l.state == "joined")


## A host behind one kind of router and a friend behind another, who only share a code.
func _meet(host_router: String, guest_router: String, before := Callable(), friends_code := "K7M2X", ms := 20000) -> Dictionary:
	var net = FakeNet.new(3)
	net.delay = 30
	net.jitter = 10
	net.loss = 0.05
	if before.is_valid():
		before.call(net)
	var wire = net.wire("81.0.0.1", "192.168.0.5", host_router)
	wire.open(how.ports)
	var links := [Link.new(wire, how), Link.new(net.wire("82.0.0.2", "192.168.0.7", guest_router), how)]
	var finders := []
	for i in 2:
		var link = links[i]
		var it := Code.read("K7M2X" if i == 0 else friends_code)
		if i == 0:
			link.wait_for(it.key)
		else:
			link.call_to(it.key, [[Link.EVERYBODY, 47600]])
		finders.append(Finder.new(link, [net.place()], it, i == 0, how, func(): return [link.outside_ip, link.outside_port] if link.outside_ip != "" else []))
	var began: int = net.time
	var in_vain := -1
	while net.time - began < ms and not _both_in(links):
		net.pass_time(TICK)
		for i in 2:
			links[i].tick()
			finders[i].tick()
		if in_vain < 0 and finders[1].is_in_vain():
			in_vain = net.time - began
	return {"met": _both_in(links), "ms": net.time - began, "links": links, "finders": finders, "in_vain": in_vain, "net": net}


func test_ways_through_routers() -> void:
	for pair in [["open", "home"], ["open", "strict"], ["home", "home"], ["home", "open"], ["strict", "open"]]:
		var r := _meet(pair[0], pair[1])
		check("the code is enough with routers %s and %s" % pair, r.met, r.ms)
		check("and it is quick", r.ms < 4000, r.ms)
	var strict := _meet("home", "strict")
	check("a strict router and a usual one do not come together", not strict.met)
	check("both players are told so", strict.finders.all(func(f): return f.is_blocked()) and not strict.finders[1].is_in_vain())
	check("a strict router is recognised", strict.links[1].is_strict and not strict.links[0].is_strict)
	check("the friend asks a few times, not all the time", strict.net.said.size() <= 10, strict.net.said.size())


func test_finding_the_lobby() -> void:
	var lossy := _meet("home", "home", func(net): net.place_loss = 0.5)
	check("they meet even if the meeting place loses every second word", lossy.met, lossy.ms)
	var wrong := _meet("home", "home", Callable(), "K7M2Y")
	check("with another code nobody is found", not wrong.met and not wrong.finders[0].is_found and not wrong.finders[1].is_found)
	check("and the friend is told after some seconds", wrong.in_vain > 5000 and wrong.in_vain < 10000, wrong.in_vain)
	var shut := _meet("home", "home", func(net): net.is_place_shut = true)
	check("without a meeting place both know why", not shut.met and shut.finders.all(func(f): return f.is_shut() and not f.is_open()))
	check("that is not the same as no lobby", shut.in_vain < 0, shut.in_vain)
	var said: Array = lossy.net.said
	check("nothing readable is said there", said.size() > 1 and not said.any(func(s): return "81.0" in s[1] or "82.0" in s[1] or "ask" in s[1]), said)
	# A friend who asks and then gives up.
	var gone := _meet("home", "strict")
	gone.finders[1].close()
	for t in 46000 / TICK:
		gone.net.pass_time(TICK)
		gone.finders[0].tick()
	check("a friend who gives up is forgotten", not gone.finders[0].is_found)


func test_rubbish_at_the_meeting_place() -> void:
	var net = FakeNet.new(3)
	var it := Code.read("K7M2X")
	var link = Link.new(net.wire("81.0.0.1", "192.168.0.5", "home"), how)
	link.wait_for(it.key)
	var place = net.place()
	var finder = Finder.new(link, [place], it, true, how, func(): return ["81.0.0.1", 5000])
	for text in ["", "ask", "ask 1 2", "here 1 81.0.0.1 5", "ask 1 0.0.0.0 0", "ask 1 255.255.255.255 80", "ask 1 239.1.1.1 80", "ask 1 1.2.3 80", "ask 1 1.2.3.4 99999", "ask 1 1.2.3.4 -5", "ask 1 a.b.c.d 80", "ask 1 ::1 80"]:
		place.heard.append(Code.seal(text, it.lock))
		place.heard.append(text)
	finder.tick()
	check("only a real address is ever called", link._found.is_empty(), link._found)
	for i in 50:
		place.heard.append(Code.seal("ask %d 81.2.3.%d 80" % [i, i + 1], it.lock))
	finder.tick()
	check("and not many at once", link._found.size() <= Link.MOST_FOUND and finder._to_answer.size() <= Finder.MOST_WAITING, [link._found.size(), finder._to_answer.size()])


## The real thing, against a small meeting place on this computer that speaks like the one on the internet.
func test_a_real_meeting_place() -> void:
	var there = FakeMeeting.new()
	there.open()
	var two := [Meeting.new(there.address()), Meeting.new(there.address())]
	for m in two:
		m.open("abc")
	var other = Meeting.new(there.address())
	other.open("xyz")
	var all := two + [other]
	check("everybody can listen", _wait_there(there, all, func(): return all.all(func(m): return m.state == "open")), all.map(func(m): return m.state))
	two[0].say("one")
	two[0].say("two")
	two[1].say("three")
	check("what is said is heard by all who are there", _wait_there(there, all, func(): return two.all(func(m): return m.heard.size() == 3)), two.map(func(m): return m.heard))
	check("in the order it was said", two[1].heard.filter(func(t): return t != "three") == ["one", "two"], two[1].heard)
	check("and not somewhere else", other.heard.is_empty())
	check("we ask that nothing is kept", there.said.all(func(s): return "Cache: no" in s[2] and "Firebase: no" in s[2]))
	there.hang_up()
	check("a broken line is made again", _wait_there(there, all, func(): return two[0].state != "open") and _wait_there(there, all, func(): return all.all(func(m): return m.state == "open")))
	two[0].heard.clear()
	two[1].say("still here")
	check("and works as before", _wait_there(there, all, func(): return two[0].heard == ["still here"]), two[0].heard)
	there.refuse = true
	there.hang_up()
	check("a place that sends us away counts as shut", _wait_there(there, all, func(): return two[0].state == "shut"), two[0].state)
	there.refuse = false
	check("until it takes us again", _wait_there(there, all, func(): return two[0].state == "open"), two[0].state)
	there.close()
	check("and so does one that is gone", _wait_there(there, all, func(): return two[0].state == "shut", 11000), two[0].state)
	for m in all:
		m.close()


func _wait_there(there, all: Array, is_so: Callable, ms := 5000) -> bool:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		there.tick()
		for m in all:
			m.tick(Time.get_ticks_msec())
		if is_so.call():
			return true
		OS.delay_msec(4)
	return false


func test_same_house() -> void:
	var net = FakeNet.new(3)
	var wire = net.wire("81.0.0.1", "192.168.0.5", "home")
	wire.open(how.ports)
	var host = Link.new(wire, how)
	host.wait_for(77)
	var guest = Link.new(net.wire("81.0.0.1", "192.168.0.6", "home"), how)
	guest.call_to(77, [["81.0.0.1", 40000]] + how.ports.map(func(p): return [Link.EVERYBODY, int(p)]))
	check("in one house they find each other without the internet", _run_links(net, [host, guest], 1000, func(): return _both_in([host, guest])) >= 0)
	check("and talk directly", guest.ip == "192.168.0.5" and host.ip == "192.168.0.6", [guest.ip, host.ip])
	var third = Link.new(net.wire("81.0.0.1", "192.168.0.8", "home"), how)
	third.call_to(77, [[Link.EVERYBODY, 47600]])
	_run_links(net, [host, guest, third], 600)
	check("a third one is told that it is full", third.state == "lost" and third.why == "full", [third.state, third.why])
	var stranger = Link.new(net.wire("81.0.0.1", "192.168.0.9", "home"), how)
	stranger.call_to(78, [[Link.EVERYBODY, 47600]])
	_run_links(net, [host, guest, stranger], 600)
	check("somebody with another code gets no answer", stranger.state == "calling")
	check("and the two still play", _both_in([host, guest]))


func _pair(net) -> Array:
	var wires := [net.wire("81.0.0.1", "10.0.0.1", "open"), net.wire("82.0.0.2", "10.0.0.2", "open")]
	wires[0].open([47600])
	wires[1].open([47601])
	var out := [Link.new(wires[0], how), Link.new(wires[1], how)]
	out[0].wait_for(5)
	out[1].call_to(5, [["81.0.0.1", 47600]])
	_run_links(net, out, 5000, func(): return _both_in(out))
	return out


func test_messages_on_a_bad_line() -> void:
	var net = FakeNet.new(8)
	net.delay = 60
	net.jitter = 80
	net.loss = 0.25
	net.doubled = 0.1
	var links := _pair(net)
	check("they meet although every fourth packet is lost", _both_in(links))
	var noise := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 90000:
		noise.append(rng.randi() & 255)
	for n in 60:
		links[0].say({"t": "n", "n": n, "more": noise if n == 30 else null})
		links[1].say({"t": "n", "n": 100 + n})
	var took := _run_links(net, links, 60000, func(): return links[0].inbox.size() >= 60 and links[1].inbox.size() >= 60)
	check("all messages arrive", took >= 0, links.map(func(l): return l.inbox.size()))
	check("once each and in order", links[1].inbox.map(func(m): return m.n) == range(60) and links[0].inbox.map(func(m): return m.n) == range(100, 160))
	check("a large one is whole", links[1].inbox.size() > 30 and links[1].inbox[30].more == noise)
	check("the ping is about right", links[0].ping_ms > 100 and links[0].ping_ms < 260, links[0].ping_ms)


func test_endings() -> void:
	var net = FakeNet.new(2)
	net.delay = 20
	var links := _pair(net)
	links[0].close()
	_run_links(net, links, 300)
	check("whoever is left is told at once", links[1].state == "lost" and links[1].why == "left", [links[1].state, links[1].why])
	links = _pair(FakeNet.new(2))
	var other = links[0].wire.net
	other.cut = true
	_run_links(other, links, int(how.silent_ms) - 500)
	check("silence is borne for a while", _both_in(links))
	check("and can be shown", links[0].quiet_for() > 5000, links[0].quiet_for())
	_run_links(other, links, 1500)
	check("then the other one counts as gone", links.all(func(l): return l.state == "lost" and l.why == "silent"))


func test_rubbish_from_outside() -> void:
	var net = FakeNet.new(2)
	var links := _pair(net)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 4000:
		var b := PackedByteArray()
		for k in rng.randi() % 60:
			b.append(rng.randi() & 255)
		if i % 4 == 0:
			b = Link._packet(rng.randi() % 12, links[0]._key, b)
		elif i % 4 == 1:
			# The worst case: somebody who knows the session.
			b = Link._packet(rng.randi() % 9, links[0]._session, b)
		elif i % 4 == 2:
			b = PackedByteArray([1, 1]) + b
		links[0]._hear("66.6.6.6", 666, b, net.time)
	links[0].ip = "82.0.0.2"
	links[0].port = 47601
	links[0].say({"t": "still"})
	check("4000 packets of rubbish break nothing", links[0].state == "joined", links[0].state)
	links[0].inbox.clear()
	for bad in [var_to_bytes([1, 2]), var_to_bytes("x"), var_to_bytes({"t": 5})]:
		var all := Link._word(bad.size())
		all.append_array(bad.compress(FileAccess.COMPRESSION_ZSTD))
		links[0]._open_message(all)
	check("and what is no message is not taken for one", links[0].inbox.is_empty(), links[0].inbox)


# --- Matches ---

## Somebody who presses everything.
class Masher:
	var rng := RandomNumberGenerator.new()
	var pad = Pad.new()

	func _init(seed_: int) -> void:
		rng.seed = seed_

	func think(world):
		if rng.randf() < 0.22:
			# Mostly toward the other one, or there would be little to see.
			var me = world.fighters[rng.seed % 2]
			var toward: float = 1.0 if world.fighters[1 - me.index].x > me.x else -1.0
			pad = Pad.make(toward if rng.randf() < 0.5 else rng.randf_range(-1, 1), rng.randf_range(-1, 1) if rng.randf() < 0.5 else 0.0)
			for b in [[0.25, Pad.JUMP_X], [0.15, Pad.SHIELD_R], [0.4, Pad.ATTACK], [0.25, Pad.SPECIAL], [0.1, Pad.GRAB]]:
				if rng.randf() < b[0]:
					pad.buttons |= b[1]
		return pad


const RULES := {"stocks": 0, "minutes": 0, "tie": "percent", "start_percent": 40, "launch_rate": 1.0}


func _new_match(pair: Array, stage: String, rules := RULES):
	var data = GameData.new()
	data.load_all()
	data.use_stage(stage)
	var world = World.new(data)
	for id in pair:
		world.add_fighter(GameData.load_character(id))
		Cpu.learn(data, world.fighters[-1].character)
	world.versus = Versus.new(world, rules)
	return world


## Two games play this many frames against each other. Each side is played by a computer player who sees his own screen,
## guesses and all. Then a third game without any network plays the same inputs: all three must be the same.
func _play_online(weather: Dictionary, frames_: int, pair := ["flak", "yuzu"], stage := "springs", delays := [2, 2], late := 0, middle := Callable()) -> Dictionary:
	var net = FakeNet.new(weather.get("seed", 21))
	var links := _pair(net)
	for key in ["delay", "jitter", "loss", "doubled"]:
		net.set(key, weather.get(key, 0.0))
	var games := []
	for i in 2:
		var world = _new_match(pair, stage)
		var link = links[i]
		games.append({"world": world, "cpu": Cpu.new(i, 9, 40 + i), "real": {}, "prints": {},
			"roll": Rollback.new(world, how, i, 1, delays[i], func(b): link.cast(b))})
		var g: Dictionary = games[i]
		g.replay = Replay.new()
		g.shown = []
		g.roll.before = func(f_): g.replay.before(f_)
		g.roll.after = func(f_, _again):
			for e in world.events:
				g.replay.note(f_, e)
			g.real[f_] = g.roll._inputs[i][f_]
			g.prints[f_] = world.state_hash() if f_ % 15 == 0 else 0
	var ticks := 0
	var most_apart := 0
	while (games[0].world.frame < frames_ or games[1].world.frame < frames_) and ticks < frames_ * 6:
		ticks += 1
		net.pass_time(17 if ticks % 3 else 16)
		for i in 2:
			links[i].tick()
			var g: Dictionary = games[i]
			g.roll.ping_ms = links[i].ping_ms
			for b in links[i].casts:
				g.roll.hear(b)
			links[i].casts.clear()
			if i == 1 and ticks <= late:
				continue
			if g.roll.tick(func(): return g.cpu.think(g.world)):
				g.shown.append_array(g.replay.take(g.roll.known).map(func(e): return [g.world.frame, Replay.key_of(e)]))
			if g.roll.is_split and i == 0:
				links[0].say(g.roll.mend_message())
			for m in links[i].inbox:
				if m.t == "mend":
					g.roll.mend(m)
			links[i].inbox.clear()
		if middle.is_valid():
			middle.call(ticks, games, net)
		if ticks > 200:
			most_apart = maxi(most_apart, absi(games[0].world.frame - games[1].world.frame))
	var until: int = mini(mini(games[0].roll.known, games[1].roll.known), mini(games[0].world.frame, games[1].world.frame))
	var plain = _new_match(pair, stage)
	var truth := []
	var same := 0
	var differ := 0
	for f_ in range(1, until + 1):
		plain.step([Rollback.unpack(games[0].real[f_]), Rollback.unpack(games[1].real[f_])])
		truth.append_array(plain.events.map(func(e): return [f_, Replay.key_of(e)]))
		if f_ % 15 == 0:
			var p: int = plain.state_hash()
			var ok: bool = p == games[0].prints[f_] and p == games[1].prints[f_]
			same += int(ok)
			differ += int(not ok)
	return {"truth": truth, "until": until, "same": same, "differ": differ, "ticks": ticks, "apart": most_apart, "rolls": games.map(func(g): return g.roll), "games": games, "net": net}


func _tell(what: String, r: Dictionary) -> void:
	print("        %s: %d frames in %d ticks, again %s, deepest %s, sat out %s, stalled %s, apart %d" % [what, r.until, r.ticks, r.rolls.map(func(x): return x.played_again),
		r.rolls.map(func(x): return x.deepest), r.rolls.map(func(x): return x.sat_out), r.rolls.map(func(x): return x.stalled), r.apart])


func _judge(what: String, r: Dictionary, frames_: int) -> void:
	_tell(what, r)
	check("%s: both games and a third without a network are the same" % what, r.differ == 0 and r.same >= frames_ / 15 - 2, [r.same, r.differ])



func test_match_on_a_good_line() -> void:
	var r := _play_online({"delay": 15, "jitter": 3}, 390)
	_judge("30 ms", r, 390)
	check("hardly anything is played again", r.rolls.all(func(x): return x.deepest <= 1), r.rolls.map(func(x): return x.deepest))
	check("nobody ever waits", r.rolls.all(func(x): return x.stalled == 0), r.rolls.map(func(x): return x.stalled))


func test_match_on_a_usual_line() -> void:
	var r := _play_online({"delay": 40, "jitter": 15, "loss": 0.02}, 390, ["halvard", "talon"], "rooftop")
	_judge("80 to 110 ms", r, 390)
	check("frames were played again", r.rolls.all(func(x): return x.rollbacks > 5), r.rolls.map(func(x): return x.rollbacks))
	check("it runs at nearly full speed", r.ticks < 390 * 1.04 + 10, r.ticks)


func test_match_on_a_bad_line() -> void:
	var r := _play_online({"delay": 75, "jitter": 40, "loss": 0.12, "doubled": 0.05}, 390, ["yuzu", "halvard"], "airstrip")
	_judge("150 to 230 ms, every eighth packet lost", r, 390)
	check("never further back than allowed", r.rolls.all(func(x): return x.deepest <= int(how.most_rollback_frames)), r.rolls.map(func(x): return x.deepest))


## What is seen and heard: everything that happened, once, and hardly anything that did not.
func test_nothing_is_shown_twice() -> void:
	for line in [[{"delay": 60, "jitter": 30, "loss": 0.08}, ["flak", "yuzu"], "springs"], [{"delay": 45, "jitter": 10, "loss": 0.03}, ["halvard", "talon"], "airstrip"]]:
		var r := _play_online(line[0], 1900, line[1], line[2], [2, 2], 0, func(ticks: int, games: Array, _net):
			if ticks == 1:
				for i in 2:
					games[i].cpu = Masher.new(60 + i))
		for i in 2:
			# The last few frames are not certain yet.
			var truth: Array = r.truth.filter(func(e): return e[0] < 1880)
			var shown: Array = r.games[i].shown.filter(func(e): return e[0] < 1896)
			var missing := 0
			for e in truth:
				var at: int = shown.find_custom(func(s): return s[1] == e[1] and s[0] >= e[0] - 4 and s[0] <= e[0] + 12)
				if at < 0:
					missing += 1
				else:
					shown.remove_at(at)
			var extra: Array = shown.filter(func(e): return e[0] < 1870)
			check("%s, side %d: nothing that happened is left out, of %d things" % [line[1], i + 1, truth.size()], missing == 0 and truth.size() > 20, missing)
			check("...few things are seen that never were", extra.size() <= truth.size() / 8, [extra.size(), truth.size(), extra.slice(0, 5)])
			check("...and no false knockout or end", not extra.any(func(e): return e[1].get_slice(" ", 0) in Replay.CERTAIN), extra)


func test_different_delays_and_a_late_start() -> void:
	var r := _play_online({"delay": 30, "jitter": 5}, 390, ["talon", "flak"], "springs", [0, 5], 25)
	_judge("one starts 25 frames late", r, 390)
	var lead: int = r.games[0].world.frame - r.games[1].world.frame
	check("they end up side by side", absi(lead) <= 2, lead)


func test_a_break_in_the_line() -> void:
	var stood := [0]
	var r := _play_online({"delay": 25}, 390, ["flak", "yuzu"], "springs", [2, 2], 0, func(ticks: int, games: Array, net):
		net.cut = ticks >= 150 and ticks < 210
		if ticks == 205:
			stood[0] = games[0].world.frame - games[0].roll.known)
	_judge("nothing for a second", r, 390)
	check("the game stands still for that time", stood[0] == int(how.most_rollback_frames), stood)
	check("and goes on after it", r.until >= 380, r.until)


func test_mending() -> void:
	# The other computer calculates something differently, once. The host's game counts.
	var seen := [false]
	var r := _play_online({"delay": 35, "jitter": 10, "loss": 0.05}, 390, ["halvard", "yuzu"], "springs", [2, 2], 0, func(ticks: int, games: Array, _net):
		if ticks == 120:
			games[1].world.fighters[0].percent += 7.0
			var pictures: Dictionary = games[1].roll._pictures
			for f_ in pictures:
				pictures[f_] = games[1].roll._keeper.save()
				pictures[f_][0][0] = f_
		seen[0] = seen[0] or games[1].roll.epoch > 0)
	_tell("mended", r)
	check("the difference is noticed and mended", seen[0], r.rolls.map(func(x): return x.epoch))
	check("only once", r.rolls.all(func(x): return x.epoch == 1), r.rolls.map(func(x): return x.epoch))
	var late: Array = [r.games[0].prints.get(375, 1), r.games[1].prints.get(375, 2)]
	check("after that both are the same again", late[0] == late[1], late)


func test_false_inputs() -> void:
	var p = Rollback.unpack(0xFFFFFFFFFFFFFF)
	check("a stick goes no further than it can", absi(p.sx) <= 80 and absi(p.sy) <= 80 and p.cx <= 80 and p.cy <= 80 and p.sx * p.sx + p.sy * p.sy <= 82 * 82, [p.sx, p.sy])
	for i in 200:
		var q = Pad.make(randf_range(-1, 1), randf_range(-1, 1), randi() & 127)
		q.cx = randi_range(-80, 80)
		q.cy = randi_range(-80, 80)
		var z = Rollback.unpack(Rollback.pack(q))
		if [z.sx, z.sy, z.cx, z.cy, z.buttons] != [q.sx, q.sy, q.cx, q.cy, q.buttons]:
			check("a real input comes through unchanged", false, [q.sx, q.sy, z.sx, z.sy])
			return
	check("a real input comes through unchanged", true)
	var world = _new_match(["flak", "yuzu"], "airstrip")
	var roll = Rollback.new(world, how, 0, 1, 2, func(_b): pass)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 3000:
		var b := PackedByteArray([1])
		for k in 25 + 5 * (rng.randi() % 3):
			b.append(rng.randi() & 255)
		if i % 2:
			b.encode_u16(24, (b.size() - 26) / 5)
		roll.hear(b)
	for i in 40:
		roll.tick(func(): return Pad.new())
	check("rubbish for inputs breaks nothing", world.frame <= roll.known + int(how.most_rollback_frames) and not is_nan(world.fighters[0].x))


# --- The picture of the game ---

## Plays on, goes back, plays something else, goes back again, and plays the first again: nothing may be left over.
func test_pictures() -> void:
	for setting in [["flak", "yuzu", "springs"], ["halvard", "talon", "rooftop"]]:
		var world = _new_match(setting.slice(0, 2), setting[2], {"stocks": 3, "minutes": 1, "tie": "sudden death", "start_percent": 60, "launch_rate": 1.0})
		var keeper = Keeper.new(world)
		var cpus := [Cpu.new(0, 9, 5), Cpu.new(1, 9, 6)]
		var pads_: Array = [[]]
		var pictures := {}
		var bad := 0
		for t in 1500:
			pads_.append([cpus[0].think(world), cpus[1].think(world)])
			world.step(pads_[-1])
			pictures[world.frame] = keeper.save()
			pictures.erase(world.frame - 10)
			if t > 20 and t % 11 == 0:
				var now := var_to_bytes(keeper.save())
				var at: int = world.frame - 9
				keeper.restore(pictures[at])
				for j in range(1, 10):
					world.step([pads_[at + j][1], pads_[at + 10 - j][0]])
				# Every second time by way of bytes, as if sent.
				keeper.restore(bytes_to_var(var_to_bytes(pictures[at])) if t % 2 else pictures[at])
				for j in range(1, 10):
					world.step(pads_[at + j])
				bad += int(var_to_bytes(keeper.save()) != now)
		check("%s against %s: going back leaves nothing behind" % [setting[0], setting[1]], bad == 0, bad)


## A new variable has to be kept, or named among those that are not.
func test_nothing_is_forgotten() -> void:
	var world = _new_match(["yuzu", "flak"], "springs")
	var g = world.fighters[0]
	for part in [[world, Keeper.WORLD_OUT], [g, Keeper.FIGHTER_OUT], [g.special, Keeper.OTHER_OUT], [g.pose, Keeper.OTHER_OUT], [g.pad, Keeper.OTHER_OUT], [world.versus, Keeper.OTHER_OUT], [world.projectiles, Keeper.OTHER_OUT]]:
		var odd := []
		for name in Keeper.names_of(part[0], part[1]):
			var v = part[0].get(name)
			if v is Object or v is Callable:
				odd.append(name)
		check("%s keeps plain values only" % part[0].get_script().resource_path.get_file(), odd.is_empty(), odd)
