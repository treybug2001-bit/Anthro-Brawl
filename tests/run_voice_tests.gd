extends "res://tests/combat_base.gd"
## The voices of the fighters: that all cries are there and clean, and that everybody opens his mouth at the right moment. Run:
##   Godot --headless --path . --script res://tests/run_voice_tests.gd

const Versus := preload("res://sim/versus.gd")
const Voices := preload("res://view/voices.gd")
const Face := preload("res://view/face.gd")
const Keeper := preload("res://sim/keeper.gd")
const Cpu := preload("res://sim/cpu.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno"]
const KINDS := {"light": 3, "heavy": 2, "hurt": 2, "hard": 2, "out": 1, "dizzy": 1, "gesture": 1, "win": 1}
const OPEN := ["strike", "roar", "grin", "leap", "grip", "strain"]

var v
var stage


class Stage:
	var world
	var data


## Two fighters and an ear.
func begin(one := "flak", two := "talon", gap := 8.0) -> void:
	who = one
	versus(gap, two)
	if v == null:
		stage = Stage.new()
		stage.data = w.data
		v = Voices.new()
		v.main = stage
		root.add_child(v)
		if v.how.is_empty():
			v._ready()
	stage.world = w
	v.said.clear()
	v.listen()
	v.salt = 1


## So that nobody holds his tongue by chance.
func talkative() -> void:
	for k in v.how.kinds.values():
		k.chance = 1.0
	for one in v.how.fighters.values():
		for k in one.get("kinds", {}).values():
			k.erase("chance")


## What is said in so many frames: [[frame, name, whose], ...]
func hear(frames: int, p = null, q = null) -> Array:
	var out := []
	for i in frames:
		both(p, q)
		for note in v.listen():
			out.append([i, note[0], note[3]])
	return out


func kinds(heard: Array, whose := -1) -> Array:
	return heard.filter(func(n): return whose < 0 or n[2] == whose).map(func(n): return n[1].get_slice("_", 1))


func hit(more := {}) -> Dictionary:
	return {"type": "hit", "victim": 1, "attacker": 0, "damage": 10.0, "tumble": false, "doomed": false, "lethal": false}.merged(more, true)


# --- The cries ---

func test_all_are_there() -> void:
	begin()
	for id in CAST:
		check("%s has every kind of cry" % id, KINDS.keys().all(func(k): return v.cries(id, k).size() >= KINDS[k]), KINDS.keys().map(func(k): return [k, v.cries(id, k)]))
	for cry in v._cries:
		var wav := AudioStreamWAV.load_from_file("res://voices/%s.wav" % cry)
		if wav == null:
			continue
		var bytes := wav.data
		var n := bytes.size() / 2
		var most := 0
		for i in range(0, n, 3):
			most = maxi(most, absi(bytes.decode_s16(i * 2)))
		var ends := maxi(absi(bytes.decode_s16(0)), absi(bytes.decode_s16((n - 1) * 2)))
		var long := float(n) / wav.mix_rate
		check("%s is clean: not too loud, not too long, no click at either end" % cry, most > 6000 and most < 32000 and ends < 200 and long > 0.05 and long < 2.0, [most, ends, long])


func test_the_file_fits_the_game() -> void:
	begin()
	var faces := Face.book()
	check("who shouts is who makes the face for it", int(v.how.rules.heavy_damage) == int(faces.rules.roar_damage))
	for id in CAST:
		var own: Dictionary = v.how.fighters[id]
		var all: Dictionary = GameData.load_character(id).moves
		var wrong := []
		for move in own.moves:
			if not all.has(move):
				wrong.append(move)
				continue
			for n in own.moves[move]:
				if not KINDS.has(n[1]) or n[0] < 1 or n[0] >= all[move].frames:
					wrong.append([move, n])
				var faced: Array = faces.fighters[id].get("moves", {}).get(move, [])
				var open: bool = faced.is_empty() or range(int(n[0]), int(n[0]) + 9).any(func(t): return faced.filter(func(x): return x[0] <= t)[-1][1] in OPEN if faced[0][0] <= t else false)
				if not open:
					wrong.append([move, n, "with his mouth shut"])
		for clip in own.clips:
			var frames: int = GameData.load_character(id).poses.clips[clip].frames
			for n in own.clips[clip]:
				var faced: Array = faces.fighters[id].clips[clip]
				if not KINDS.has(n[1]) or n[0] >= frames - 10:
					wrong.append([clip, n])
				if not range(int(n[0]), int(n[0]) + 30).any(func(t): return faced.filter(func(x): return x[0] <= t)[-1][1] in OPEN + ["out", "guard"]):
					wrong.append([clip, n, "with his mouth shut"])
		check("%s: every move and clip in the file exists, and his mouth is open for it" % id, wrong.is_empty(), wrong)
		for kind in own.get("kinds", {}):
			check("...and so does the kind %s" % kind, v.how.kinds.has(kind), kind)


# --- When ---

func test_attacks() -> void:
	begin()
	talkative()
	check("a jab is not worth a word", kinds(hear(20, Pad.make(0, 0, A)), 0) == [], v._notes)
	for id in CAST:
		var all: Dictionary = GameData.load_character(id).moves
		for smash in ["fsmash", "usmash", "dsmash"]:
			var s: Array = v.shouts(id, smash, all[smash])
			var first: int = all[smash].hitboxes.map(func(h): return int(h.active[0])).min()
			check("%s shouts on %s, after he has charged and before it hits" % [id, smash], s.size() == 1 and s[0][1] == "heavy" and s[0][0] > all[smash].charge_frame and s[0][0] < first + 2, [s, first])
		for move in all:
			var s: Array = v.shouts(id, move, all[move])
			if not s.all(func(n): return n[0] >= 1 and n[0] < all[move].frames):
				check("%s %s: within the move" % [id, move], false, s)
	begin("bruno", "talon", 60.0)
	talkative()
	var heard := hear(30, Pad.make(1, 0, A))
	check("while he charges he holds his breath", kinds(heard, 0) == [], heard)
	heard = hear(40)
	check("...and lets go of it with the blow", kinds(heard, 0) == ["heavy"], heard)


func test_once_for_a_blow() -> void:
	begin("flak", "talon", 7.0)
	talkative()
	var heard := []
	both(Pad.make(1, 0, A))
	for i in 60:
		both()
		for note in v.listen():
			heard.append([i, note[0], note[3]])
	check("a smash that lands is shouted once, however long the hit freezes him", kinds(heard, 0).count("heavy") == 1, heard)
	check("...and the other one is heard too", kinds(heard, 1).size() == 1 and kinds(heard, 1)[0] in ["hurt", "hard", "out"], heard)


func test_being_hit() -> void:
	begin()
	talkative()
	for q in [[{"damage": 2.0}, []], [{}, ["hurt"]], [{"tumble": true}, ["hard"]], [{"tumble": true, "doomed": true}, ["out"]]]:
		begin()
		w.events.assign([hit(q[0])])
		var got: Array = v.listen().map(func(n): return n[0].get_slice("_", 1))
		check("hit with %s he says %s" % [q[0], q[1]], got == q[1], got)
	begin()
	w.events.assign([hit()])
	v.listen()
	w.frame += 5
	w.events.assign([hit()])
	check("five hits in a row are not five yelps", v.listen().is_empty(), v._notes)
	w.events.assign([hit({"tumble": true})])
	check("...but the one that sends him off is heard over them", v.listen().size() == 1, v._notes)
	g._set_state("dizzy", 0)
	w.frame += 200
	w.events.clear()
	check("without a shield his head spins", v.listen().map(func(n): return n[0]) == ["%s_dizzy" % g.character.id], v._notes)


func test_one_thing_at_a_time() -> void:
	begin()
	talkative()
	v._notes = []
	v._want(0, "hard")
	w.frame += 4
	v._want(0, "light")
	v._want(0, "heavy")
	check("whoever cries with pain does not shout at the same time", v._notes.size() == 1, v._notes)
	v._want(0, "out")
	check("...but the last cry goes before everything", v._notes.size() == 2 and v._notes[1][0] == "flak_out", v._notes)
	for note in v._notes:
		v.say(note)
	check("one throat, one voice: the first is cut off", v._throats[0][0].stream == v._cries.flak_out.stream and v._throats[0][1].stream == v._cries[v._notes[0][0]].stream)
	w.frame = 0
	v._want(0, "light")
	check("going back in a replay does not leave him speechless", v._notes.size() == 3, v._notes)
	var names := []
	for i in 12:
		w.frame += 300
		v._notes = []
		v._want(0, "light")
		names.append(v._notes[0][0])
	check("he never says the same thing twice in a row", range(1, 12).all(func(i): return names[i] != names[i - 1]) and names.count(names[0]) < 9, names)


func test_falling() -> void:
	begin()
	v.fallen(1)
	check("whoever falls without a blow is heard, further off", v.said.size() == 1 and v.said[0][0] == "talon_out" and v.said[0][1] < 0.0, v.said)
	begin()
	w.events.assign([hit({"tumble": true, "doomed": true})])
	v.tick()
	w.frame += 70
	v.fallen(1)
	check("whoever has screamed on the way out does not scream again", v.said.size() == 1, v.said)


func test_shows() -> void:
	for id in CAST:
		begin(id, id, 40.0)
		w.versus = Versus.new(w, w.data.rules.duplicate())
		var heard := hear(c.match_count_frames * 3 + 1)
		check("%s: both make themselves heard while it counts down" % id, kinds(heard) == ["gesture", "gesture"], heard)
		check("...with voices of their own", v._pitch(0) != v._pitch(1))
		w.versus.stocks[1] = 1
		g.x = 400.0
		g._leave_ground()
		heard = hear(150)
		check("...and the winner lets everybody know", "win" in kinds(heard, 0), heard)


# --- Online and in replays ---

## Rollback goes back a few frames and plays them again, over and over.
func test_the_same_again() -> void:
	begin("bruno", "flak", 30.0)
	var keeper := Keeper.new(w)
	var cpus := [Cpu.new(0, 8, 5), Cpu.new(1, 8, 6)]
	var pads: Array = [[]]
	var pictures := {}
	var heard := {}
	var knew := {}
	var other := []
	var all := 0
	for t in 1500:
		pads.append([cpus[0].think(w), cpus[1].think(w)])
		w.step(pads[-1])
		heard[w.frame] = v.listen().duplicate(true)
		all += heard[w.frame].size()
		pictures[w.frame] = keeper.save()
		knew[w.frame] = v.memory()
		if t % 25 == 24:
			var back: int = w.frame - 9
			keeper.restore(pictures[back])
			v.remember(knew[back])
			for i in 9:
				w.step(pads[back + i + 1])
				var again: Array = v.listen().duplicate(true)
				if again != heard[w.frame]:
					other.append([w.frame, heard[w.frame], again])
	check("frames that are played again sound the same", other.is_empty(), other.slice(0, 3))
	check("...in a match with something to hear", all > 6, all)


func test_a_new_match() -> void:
	begin()
	w.frame = 5000
	v._want(0, "win")
	v.listen()
	var before: int = v.salt
	begin("flak", "talon")
	check("nothing is left over from the last match", v._minds.values().all(func(m): return m.kind == ""), v._minds)
	v.salt = before
	v.main.world = World.new(w.data)
	v.listen()
	check("...and it will sound different", v.salt != before, v.salt)


func test_how_loud() -> void:
	begin()
	var at := AudioServer.get_bus_index(Voices.BUS)
	check("voices go their own way to the speaker", at > 0 and v._throats.all(func(p): return p.all(func(x): return x.bus == Voices.BUS)))
	v.set_volume(0)
	check("volume 0 is silence", AudioServer.is_bus_mute(at))
	v.set_volume(3)
	var quiet := AudioServer.get_bus_volume_db(at)
	v.set_volume(9)
	check("and up again", not AudioServer.is_bus_mute(at) and AudioServer.get_bus_volume_db(at) > quiet + 6.0)
