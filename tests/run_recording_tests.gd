extends "res://tests/base.gd"
## A match written down and played again has to be the same match, to the last bit. Without any pictures. Run:
##   Godot --headless --path . --script res://tests/run_recording_tests.gd [-- 1/2]

const Recording := preload("res://sim/recording.gd")
const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")

var rng := RandomNumberGenerator.new()


func _match(ids: Array, stage: String, how: Dictionary):
	var d = GameData.new()
	d.load_all()
	d.use_stage(stage)
	var out = World.new(d)
	for id in ids:
		out.add_fighter(GameData.load_character(id))
	out.versus = Versus.new(out, d.rules.duplicate().merged(how, true))
	return out


func _head(w_, frames := 0) -> Dictionary:
	var many: int = w_.fighters.size()
	return {"version": "1.0", "print": 5, "when": 1700000000, "stage": w_.data.stage.id, "rules": w_.versus.rules.duplicate(), "fighters": w_.fighters.map(func(q): return q.character.id),
		"colors": range(many).map(func(_i): return 0), "names": range(many).map(func(i): return "P%d" % (i + 1)),
		"habits": range(many).map(func(_i): return {"tap_jump": true, "input_buffer_frames": 4}), "numbers": {}, "me": -1, "check_every": 60, "frames": frames, "kos": [], "played": 0, "winner": -1, "kept": false}


## Computers play, or somebody who presses anything at all. between(tape, world, frame) may meddle.
func _write_down(w_, frames: int, wild: bool, between := Callable()):
	var tape = Recording.new()
	tape.begin(w_.fighters.size())
	tape.head = _head(w_)
	tape.set_habits(w_, 0)
	var cpus := []
	for i in w_.fighters.size():
		Cpu.learn(w_.data, w_.fighters[i].character)
		cpus.append(Cpu.new(i, 9, 20 + i))
	var held := range(w_.fighters.size()).map(func(_i): return Pad.new())
	while w_.frame < frames and w_.versus.phase != "over":
		if between.is_valid():
			between.call(tape, w_, w_.frame + 1)
		var pads := []
		for i in w_.fighters.size():
			if not wild:
				pads.append(cpus[i].think(w_))
				continue
			if rng.randf() < 0.2:
				held[i] = Pad.make(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randi() & 127)
				held[i].cx = rng.randi_range(-80, 80) if rng.randf() < 0.3 else 0
				held[i].cy = rng.randi_range(-80, 80) if rng.randf() < 0.3 else 0
			pads.append(held[i])
		tape.add(pads)
		w_.step(pads)
		if w_.frame % 60 == 0:
			tape.add_check(w_.frame, w_.state_hash())
	tape.head.frames = tape.frames
	return tape


func _play_again(tape):
	var h: Dictionary = tape.head
	var w_ = _match(h.fighters, h.stage, h.rules)
	tape.set_habits(w_, 0)
	while w_.frame < tape.frames:
		tape.prepare(w_, w_.frame + 1)
		w_.step(tape.pads_at(w_.frame + 1))
		if not tape.agrees(w_):
			return w_
	return w_


func _judge(what: String, w_, tape) -> void:
	var bytes: PackedByteArray = tape.to_bytes()
	var read = Recording.from_bytes(bytes)
	check("%s: it can be read again" % what, read != null and read.frames == tape.frames and read.head == tape.head and read.changes == tape.changes and read.checks == tape.checks)
	if read == null:
		return
	var again = _play_again(read)
	check("%s: the same match, over %d frames" % [what, w_.frame], again.frame == w_.frame and again.state_hash() == w_.state_hash(), [again.frame, w_.frame])
	check("...with the same end", [again.versus.winner, again.versus.places, again.versus.tally] == [w_.versus.winner, w_.versus.places, w_.versus.tally])
	print("        %d bytes for %d seconds" % [bytes.size(), w_.frame / 60])


func test_two_computers_to_the_end() -> void:
	var w_ = _match(["flak", "halvard"], "rooftop", {"stocks": 2, "launch_rate": 1.3})
	var tape = _write_down(w_, 9000, false)
	check("the match has an end", w_.versus.phase == "over", w_.versus.phase)
	_judge("two computers", w_, tape)
	check("three minutes would take less than 20 KB", tape.to_bytes().size() * 10800 / tape.frames < 20000, tape.to_bytes().size())


func test_four_of_them() -> void:
	var w_ = _match(["yuzu", "talon", "flak", "yuzu"], "airstrip", {"stocks": 2, "minutes": 1})
	_judge("four computers", w_, _write_down(w_, 4000, false))


func test_somebody_presses_anything() -> void:
	rng.seed = 4
	for ids in [["halvard", "yuzu"], ["talon", "flak", "halvard"]]:
		var w_ = _match(ids, "springs", {"stocks": 5, "start_percent": 60})
		_judge("%d who press anything" % ids.size(), w_, _write_down(w_, 2400, true))


func test_sudden_death() -> void:
	rng.seed = 9
	var w_ = _match(["flak", "talon"], "springs", {"stocks": 0, "minutes": 1, "tie": "sudden death"})
	w_.versus.clock = 400
	var tape = _write_down(w_, 1500, true)
	# The clock was turned, which no recording knows of: so it must notice.
	var again = _play_again(Recording.from_bytes(tape.to_bytes()))
	check("a match that goes another way is noticed within a second", again.frame <= 60, again.frame)


func test_one_goes_home() -> void:
	var w_ = _match(["flak", "talon", "yuzu"], "airstrip", {"stocks": 3})
	var tape = _write_down(w_, 1500, true)
	# From here on nobody plays the last one any more, as online.
	var gone = Pad.make(0, 0, Pad.GONE)
	for i in 300:
		var pads := [Pad.make(0.5, 0), Pad.make(-0.5, 0), gone]
		tape.add(pads)
		w_.step(pads)
	tape.head.frames = tape.frames
	check("he is out", w_.versus.quit == [false, false, true], w_.versus.quit)
	_judge("one goes home", w_, tape)


func test_options_change_in_the_middle() -> void:
	rng.seed = 21
	var w_ = _match(["halvard", "flak"], "airstrip", {"stocks": 0, "minutes": 8})
	var tape = _write_down(w_, 1800, true, func(t, w2, frame):
		if frame in [500, 1100]:
			var to := {"tap_jump": frame == 1100, "input_buffer_frames": 9 if frame == 500 else 0}
			t.changes.append([frame, "habits", to])
			for q in w2.fighters:
				q.habits = to.duplicate())
	_judge("options changed on the way", w_, tape)
	# Without them it is another match, or the test would prove nothing.
	tape.changes = []
	check("they do make a difference", _play_again(tape).frame < w_.frame)


func test_ended_early() -> void:
	rng.seed = 33
	var w_ = _match(["yuzu", "flak"], "rooftop", {"stocks": 0, "minutes": 8})
	var tape = _write_down(w_, 1800, true, func(t, w2, frame):
		if frame == 900:
			t.changes.append([frame, "called"])
			w2.versus.called = true)
	check("it ended there", w_.versus.phase == "over" and w_.versus.ended_by == "called", [w_.versus.phase, w_.versus.ended_by])
	_judge("ended early", w_, tape)


func test_only_the_head() -> void:
	var w_ = _match(["yuzu", "flak"], "rooftop", {})
	var tape = _write_down(w_, 200, false)
	var b: PackedByteArray = tape.to_bytes()
	var size := Recording.head_size(b.slice(0, 8))
	check("the head can be read alone", Recording.read_head(b.slice(8, 8 + size)) == tape.head)
	var star := Recording.with_head(b, tape.head.merged({"kept": true}, true))
	var read = Recording.from_bytes(star)
	check("and changed without touching the rest", read != null and read.head.kept and read.frames == tape.frames and _play_again(read).state_hash() == w_.state_hash())


## A replay may come from anybody, or from half a disk.
func test_nonsense() -> void:
	rng.seed = 2
	var w_ = _match(["yuzu", "flak"], "rooftop", {})
	var tape = _write_down(w_, 200, false)
	var good: PackedByteArray = tape.to_bytes()
	check("the good one is good", Recording.from_bytes(good) != null)
	var taken := 0
	for n in [0, 3, 7, 8, 9, 40, good.size() / 2, good.size() - 1]:
		taken += int(Recording.from_bytes(good.slice(0, n)) != null)
	check("a file that stops too early is refused", taken == 0, taken)
	var size := Recording.head_size(good)
	for i in 60:
		var bad := good.duplicate()
		bad[rng.randi_range(8 + size, bad.size() - 1)] ^= 1 << rng.randi_range(0, 7)
		taken += int(Recording.from_bytes(bad) != null)
	check("a single wrong bit in the presses is noticed", taken == 0, taken)
	var wrong := {"fighters": ["flak"], "colors": [0], "names": ["P1", 7], "winner": 2, "frames": 199, "check_every": 0, "rules": {"stocks": "many"}, "numbers": {"gravity": "low"}, "habits": [{}, {}], "kos": [[5, 9]], "stage": 4, "me": 3, "kept": 1}
	for key in wrong:
		var h: Dictionary = tape.head.duplicate(true)
		h[key] = wrong[key]
		check("a head with a wrong %s is refused" % key, Recording.from_bytes(Recording.with_head(good, h)) == null)
		h.erase(key)
		check("...and one without", Recording.from_bytes(Recording.with_head(good, h)) == null)
	var odd: Dictionary = tape.head.duplicate(true)
	odd.rules.launch_rate = INF
	check("nothing endless either", Recording.from_bytes(Recording.with_head(good, odd)) == null)


func test_print() -> void:
	var one := GameData.print_of("airstrip", ["flak", "talon"])
	check("the same numbers have the same fingerprint", one == GameData.print_of("airstrip", ["flak", "talon"]))
	check("others have another one", one != GameData.print_of("airstrip", ["flak", "yuzu"]) and one != GameData.print_of("springs", ["flak", "talon"]))
	var known := {}
	check("also when the files are known already", GameData.print_of("airstrip", ["flak", "talon"], known) == one and GameData.print_of("airstrip", ["flak", "talon"], known) == one and known.size() == 10, known.size())
