extends SceneTree
## The sounds of blows in the real game: which one, how loud, and the boom when somebody takes off.
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_sound_tests.gd

const Pad := preload("res://sim/pad.gd")
const World := preload("res://sim/world.gd")
const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const Keeper := preload("res://sim/keeper.gd")
const GameData := preload("res://sim/game_data.gd")
const Sounds := preload("res://view/sounds.gd")
const ShownOnce := preload("res://view/shown_once.gd")
const A := 16
const TAKES := {"hit_light": 4, "hit_medium": 4, "hit_heavy": 3, "hit_launch": 2, "hit_sweet": 2, "ko": 3, "ko_hard": 2, "ko_last": 2, "crowd_cheer": 2, "crowd_gasp": 2,
	"lion_breath": 2, "lion_growl": 2, "lion_roar": 2, "whip_crack": 4, "whip_up": 2, "whip_whirl": 2, "target_break": 3}

var main
var passed := 0
var failed := 0


## Presses what he is told, one pad a frame.
class Puppet:
	var pads := []
	func think(_w):
		return pads.pop_front() if not pads.is_empty() else Pad.new()


## What the sounds need to know of a game.
class Stage:
	var world
	var data


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await frames(10)
	main.menus.close()
	_takes()
	_by_damage()
	_loudness()
	await _every_blow()
	await _doomed()
	await _both_at_once()
	for i in 3:
		_the_same_again(i)
	main.queue_free()
	await frames(5)
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


## What the last sound came out of.
func last_voice() -> AudioStreamPlayer:
	var s = main.sounds
	return s._voices[posmod(s._next - 1, s._voices.size())]


func _takes() -> void:
	var s = main.sounds
	for sound in TAKES:
		check("%s has %d takes" % [sound, TAKES[sound]], s._streams.get(sound, []).size() == TAKES[sound], s._streams.get(sound, []).size())
		var used := {}
		var twice := 0
		var before = null
		var pitches := []
		for i in 60:
			s.play(sound)
			var now: AudioStream = last_voice().stream
			twice += int(now == before)
			before = now
			used[now] = true
			pitches.append(last_voice().pitch_scale)
		check("...all of them are heard, and never the same twice in a row", used.size() == TAKES[sound] and twice == 0, [used.size(), twice])
		check("...at nearly the pitch they were made in", pitches.min() >= 0.97 and pitches.max() <= 1.03, [pitches.min(), pitches.max()])
	check("everything else has one", s._streams.keys().all(func(k): return s._streams[k].size() == TAKES.get(k, 1)), s._streams.keys().filter(func(k): return s._streams[k].size() != TAKES.get(k, 1)))
	s.play("menu_ok")
	check("the menus stay true to their pitch", last_voice().pitch_scale == 1.0, last_voice().pitch_scale)


## One blow, as the simulation would tell of it.
func heard(who: String, damage: float, more := {}) -> Array:
	main.begin_training(who, "bruno")
	main.sounds.played.clear()
	main.sounds._last.clear()
	main.sounds._hear_event({"type": "hit", "x": 0.0, "y": 0.0, "damage": damage, "side": 1, "angle": 45.0, "tumble": false, "victim": 1, "attacker": 0, "move": "jab1", "lethal": false, "doomed": false, "sweet": false, "at": "", "electric": false}.merged(more, true))
	return main.sounds.played.duplicate()


func _by_damage() -> void:
	check("a small blow is a light hit", heard("flak", 3.0) == ["hit_light"], heard("flak", 3.0))
	check("a punch is a medium one", heard("flak", 10.0) == ["hit_medium"], heard("flak", 10.0))
	check("a big one is heavy", heard("flak", 17.0) == ["hit_heavy"], heard("flak", 17.0))
	check("a sweetspot rings on top of it", heard("talon", 17.0, {"sweet": true}) == ["hit_heavy", "hit_sweet"], heard("talon", 17.0, {"sweet": true}))
	check("...quieter than the blow", last_voice().volume_db == Sounds.RING and Sounds.RING < 0.0, last_voice().volume_db)
	check("a sword cuts as before", heard("halvard", 12.0) == ["hit_slash"] and heard("halvard", 12.0, {"sweet": true}) == ["hit_tip"], heard("halvard", 12.0, {"sweet": true}))
	check("the bat, the chair and the hammer sound as before", heard("bruno", 17.0, {"move": "usmash", "sweet": true}) == ["hit_bat"] and heard("bruno", 17.0, {"move": "fsmash"}) == ["hit_chair"] and heard("bruno", 17.0, {"move": "dsmash"}) == ["hit_hammer"], heard("bruno", 17.0, {"move": "usmash"}))
	check("the last blow booms on top", heard("flak", 17.0, {"doomed": true}) == ["hit_heavy", "hit_final"], heard("flak", 17.0, {"doomed": true}))


## The loudest twentieth of a second of a sound as it is played, in decibels. Deep bass counts for little, as it does to an ear.
func loudness(sound: String) -> float:
	var most := 0.0
	for i in TAKES.get(sound, 1):
		var file := "res://sounds/%s%s.wav" % [sound, "_%d" % (i + 1) if TAKES.has(sound) else ""]
		var bytes := FileAccess.get_file_as_bytes(file)
		var low := 0.0
		var sum := 0.0
		var window := []
		var from := bytes.size() % 2 + 44
		for k in range(from, bytes.size() - 1, 2):
			var x := bytes.decode_s16(k) / 32768.0
			low += (x - low) * 0.09
			var e := (x - low) * (x - low)
			window.append(e)
			sum += e
			if window.size() > 2205:
				sum -= window[window.size() - 2206]
			most = maxf(most, sum)
	main.sounds.play(sound)
	return 10.0 * log(most / 2205.0) / log(10.0) + last_voice().volume_db


func _loudness() -> void:
	var by := {}
	for sound in ["swing_light", "swing_heavy", "hit_light", "hit_medium", "hit_heavy"]:
		by[sound] = loudness(sound)
	check("a hit is louder than the swing before it", by.hit_light > by.swing_light + 2.0 and by.hit_heavy > by.swing_heavy + 2.0, by)
	check("the harder, the louder", by.hit_light < by.hit_medium and by.hit_medium < by.hit_heavy, by)
	for sound in ["swing_light", "swing_heavy", "swing_sword"]:
		main.sounds.play(sound, 1.0)
		check("%s steps back" % sound, last_voice().volume_db < -1.5, last_voice().volume_db)


## A strikes B with this pad. Stops on the frame the blow lands.
func strike(a: String, b: String, gap: float, pad, percent := 0.0) -> Dictionary:
	main.begin_training(a, b)
	main.training.options.percent = percent
	await frames(5)
	var f = main.world.fighters[0]
	var g = main.world.fighters[1]
	for z in [f, g]:
		z._stand_on(0)
		z._set_state("wait", 0)
	f.x = 0.0
	g.x = gap
	f.facing = int(signf(gap))
	g.facing = -f.facing
	g.percent = percent
	var puppet := Puppet.new()
	main.cpus[0] = puppet
	await frames(5)
	main.sounds.played.clear()
	for i in 2:
		puppet.pads.append(pad)
	for i in 60:
		await physics_frame
		for e in main.world.events:
			if e.type == "hit":
				return e
	return {}


func booms() -> int:
	return main.sounds.played.count("hit_launch")


func _every_blow() -> void:
	for q in [["flak", "halvard", 9.0, Pad.make(0, 0, A), 0.0, false], ["flak", "halvard", 11.0, Pad.make(1, 0, A), 0.0, false], ["talon", "yuzu", 10.0, Pad.make(1, 0, A), 60.0, true],
			["halvard", "flak", 24.0, Pad.make(1, 0, A), 40.0, true], ["halvard", "flak", 14.0, Pad.make(1, 0, A), 70.0, true]]:
		var e: Dictionary = await strike(q[0], q[1], q[2], q[3], q[4])
		var name_ := "%s on %s at %d%%" % [q[0], q[1], q[4]]
		if e.is_empty() or e.tumble != q[5] or e.doomed:
			check("%s lands and %s" % [name_, "launches" if q[5] else "does not launch"], false, e)
			continue
		var g = main.world.fighters[1]
		var frozen := 0
		while g.hitlag > 0:
			frozen += booms()
			await physics_frame
		check("%s: no boom while both are frozen" % name_, frozen == 0, frozen)
		# Heard on the frame the freeze ends, or on none.
		check("...%s as it ends" % ("a boom" if q[5] else "and none"), booms() == int(q[5]), main.sounds.played)
		if q[5]:
			check("...not too quiet and not too loud", main.sounds._voices.any(func(v): return v.stream in main.sounds._streams.hit_launch and v.volume_db >= Sounds.BOOM[0] and v.volume_db <= Sounds.BOOM[2]))
		await frames(30)
		check("...and no more after that", booms() == int(q[5]), main.sounds.played)


func _doomed() -> void:
	var e: Dictionary = await strike("talon", "yuzu", 10.0, Pad.make(1, 0, A), 500.0)
	await frames(40)
	check("the last blow has its own boom, and needs no second one", e.get("doomed", false) and booms() == 0 and "hit_final" in main.sounds.played, [e, main.sounds.played])


## Two who trade blows take off together.
func _both_at_once() -> void:
	main.begin_training("flak", "talon")
	await frames(5)
	var s = main.sounds
	for f in main.world.fighters:
		f._stand_on(0)
		f._set_state("wait", 0)
	main.paused = true
	s.overhear()
	for f in main.world.fighters:
		f.take_hit(120.0, 45.0, 1, 1)
	s.overhear()
	for f in main.world.fighters:
		f._wait_in_hitlag()
	var notes: Array = s.overhear()
	main.paused = false
	check("two who take off on the same frame boom once", notes.filter(func(n): return n[0] == "hit_launch").size() == 1, notes)


## Rollback goes back a few frames and plays them again, over and over. All of it must be heard once.
func _the_same_again(n: int) -> void:
	var data := GameData.new()
	data.load_all()
	var w = World.new(data)
	for id in [["talon", "yuzu"], ["halvard", "trotter"], ["bruno", "flak"]][n]:
		w.add_fighter(GameData.load_character(id))
	w.versus = Versus.new(w, data.rules)
	var stage := Stage.new()
	stage.world = w
	stage.data = main.data
	var ear := Sounds.new()
	ear.main = stage
	root.add_child(ear)
	var keeper := Keeper.new(w)
	var cpus := [Cpu.new(0, 9, 5 + n), Cpu.new(1, 9, 6 + n)]
	var pads: Array = [[]]
	var pictures := {}
	var knew := {}
	var notes := {}
	var other := []
	# {victim: the frame his freeze ends}, and what came of it
	var due := {}
	var wrong := []
	var right := 0
	var silent := 0
	var once := ShownOnce.new()
	var shown := 0
	for t in 3600:
		pads.append([cpus[0].think(w), cpus[1].think(w)])
		w.step(pads[-1])
		var now: Array = ear.overhear().duplicate(true)
		notes[w.frame] = now
		pictures[w.frame] = keeper.save()
		knew[w.frame] = ear.memory()
		var boomed: bool = now.any(func(s): return s[0] == "hit_launch")
		var ends: Array = due.keys().filter(func(v): return due[v] == w.frame)
		if boomed and ends.is_empty():
			wrong.append(w.frame)
		right += int(boomed)
		silent += int(not boomed and not ends.is_empty())
		for v in ends:
			due.erase(v)
		for e in w.events:
			if e.type == "hit":
				due.erase(e.victim)
				if e.tumble and not e.doomed:
					due[e.victim] = w.frame + w.fighters[e.victim].hitlag
		for s in now:
			once.note(w.frame, s)
		if t % 12 == 11:
			var back: int = w.frame - 7
			once.before(back + 1)
			keeper.restore(pictures[back])
			ear.remember(knew[back])
			for i in 7:
				w.step(pads[back + i + 1])
				var again: Array = ear.overhear().duplicate(true)
				if again != notes[w.frame]:
					other.append([w.frame, notes[w.frame], again])
				for s in again:
					once.note(w.frame, s)
		shown += once.take(w.frame - 8).filter(func(s): return s[0] == "hit_launch").size()
	check("match %d: every boom comes as a freeze ends" % n, wrong.is_empty() and right >= 8, [wrong, right])
	check("...and nearly every launch has one (%d, and %d without: teched, or hit again)" % [right, silent], silent * 8 <= right, [right, silent])
	check("...frames that are played again sound the same", other.is_empty(), other.slice(0, 3))
	check("...and are heard once", shown == right, [shown, right])
	ear.queue_free()
