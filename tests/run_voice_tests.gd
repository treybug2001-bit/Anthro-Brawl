extends "res://tests/combat_base.gd"
## The voices of the fighters: that all lines are there and clean, and that everybody says the right thing at the right moment. Run:
##   Godot --headless --path . --script res://tests/run_voice_tests.gd

const Versus := preload("res://sim/versus.gd")
const Voices := preload("res://view/voices.gd")
const Face := preload("res://view/face.gd")
const Keeper := preload("res://sim/keeper.gd")
const Cpu := preload("res://sim/cpu.gd")
const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
## Who is never picked and has only one life does not need words for that, but for losing his temper.
const BOSSES := ["magnus"]
const NOT_A_BOSS := ["pick", "back"]
const KINDS := {"light": 3, "heavy": 5, "hurt": 3, "hard": 3, "protest": 1, "out": 2, "dizzy": 1, "pick": 2, "gesture": 3, "ko": 3, "back": 3, "win": 3}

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
		stage.world = w
		v = Voices.new()
		v.main = stage
		root.add_child(v)
		if v.how.is_empty():
			v._ready()
	# A match puts them on its marks. They are wanted where they were.
	var stood: Array = [f, g].map(func(q): return [q.x, q.y, q.facing])
	w.versus = Versus.new(w, w.data.rules.duplicate())
	w.versus.phase = "play"
	for i in 2:
		var q = [f, g][i]
		q.x = stood[i][0]
		q.y = stood[i][1]
		q.prev_x = q.x
		q.prev_y = q.y
		q.facing = stood[i][2]
	stage.world = w
	hush()
	v.said.clear()
	v.listen()
	v.salt = 1


## Everybody has finished what he was saying.
func hush() -> void:
	for pair in v._throats:
		for player in pair:
			player.stop()


## So that nobody holds his tongue by chance.
func talkative() -> void:
	for k in v.how.kinds.values():
		k.chance = 1.0
	for one in v.how.fighters.values():
		for k in one.get("kinds", {}).values():
			k.erase("chance")


## Is this somebody's kind of thing to say? The words for one special move are not among the kinds.
func can_say(id: String, kind: String) -> bool:
	return KINDS.has(kind) or not v.cries(id, kind).is_empty()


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
	for id in BOSSES:
		check("%s has every kind of cry, and some for his temper" % id, v.cries(id, "rage").size() >= 2 and KINDS.keys().all(func(k): return v.cries(id, k).size() >= KINDS[k] or k in NOT_A_BOSS), KINDS.keys().map(func(k): return [k, v.cries(id, k)]))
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
		check("%s is clean: not too loud, not too long, no click at either end" % cry, most > 5000 and most < 32000 and ends < 200 and long > 0.05 and long < (6.5 if "_scene_" in cry else 4.2), [most, ends, long])
		var shape: String = v._mouths.get(cry, "")
		check("...and his mouth knows how to move to it", absf(shape.length() - long * 60.0) < 2.0 and "9" in shape, [shape.length(), long * 60.0])


## How high he speaks, in Hz: how soon the wave looks like itself again, in the middle of all moments with a tone in them.
func height(names: Array) -> float:
	var found := []
	for cry in names:
		var wav := AudioStreamWAV.load_from_file("res://voices/%s.wav" % cry)
		var x := PackedFloat32Array()
		# 4000 a second are enough for this, each the average of six.
		for i in range(0, wav.data.size() / 2 - 6, 6):
			var sum := 0.0
			for k in 6:
				sum += wav.data.decode_s16((i + k) * 2)
			x.append(sum / 196608.0)
		for at in range(0, x.size() - 260, 500):
			var best := 0.0
			var lag := 0
			for shift in range(11, 90):
				var ab := 0.0
				var aa := 0.0001
				var bb := 0.0001
				for i in range(at, at + 160, 2):
					ab += x[i] * x[i + shift]
					aa += x[i] * x[i]
					bb += x[i + shift] * x[i + shift]
				# Twice as long fits as well, so the shortest that is nearly as good counts.
				if aa > 0.2 and ab / sqrt(aa * bb) > best + 0.04:
					best = ab / sqrt(aa * bb)
					lag = shift
			if best > 0.7:
				found.append(4000.0 / lag)
	found.sort()
	return found[found.size() / 2] if found.size() > 5 else 0.0


func test_bruno_is_the_biggest() -> void:
	begin()
	var how_high := {}
	for id in CAST:
		how_high[id] = height(["pick", "gesture", "back", "win"].reduce(func(all, k): return all + v.cries(id, k), []))
	check("Bruno has the deepest voice of all", CAST.all(func(id): return id == "bruno" or how_high.bruno < how_high[id]) and how_high.bruno > 40.0, how_high)


func test_the_script() -> void:
	begin()
	var book: Dictionary = GameData.load_json("res://art/sound/voices/lines.json").fighters
	var written := []
	for id in CAST + BOSSES:
		for name in book[id].lines:
			written.append("%s_%s" % [id, name])
			check("%s_%s says how it is meant" % [id, name], book[id].lines[name].say != "" and book[id].lines[name].how != "" and book[id].lines[name].mood in ["talk", "shout", "pain"])
	# What they say in the scenes of the Arcade is in a file of its own, as the game shows it as well. tests/run_scene_tests.gd
	var scenes: Dictionary = GameData.load_json("res://data/scenes.json")
	for kind in ["rival", "boss", "ending"]:
		for hero in scenes[kind]:
			var lines: Array = scenes[kind][hero].reduce(func(all, s): return all + s.lines, []) if kind == "ending" else scenes[kind][hero]
			lines = lines.filter(func(l): return l.has("say"))
			for i in lines.size():
				written.append("%s_scene_%s_%s_%d" % [lines[i].who, hero, kind, i + 1])
	check("every line that is written is spoken", written.all(func(n): return v._cries.has(n)), written.filter(func(n): return not v._cries.has(n)))
	check("...and nobody says anything else", v._cries.keys().all(func(n): return n in written), v._cries.keys().filter(func(n): return not n in written))
	for id in CAST + BOSSES:
		var used: Array = KINDS.keys() + ["scene"] + (["rage"] if id in BOSSES else [])
		for all in v.how.fighters[id].moves.values():
			used += all.map(func(n): return n[1])
		check("%s has a use for all of his" % id, v._kinds[id].keys().all(func(k): return k in used), v._kinds[id].keys().filter(func(k): return not k in used))


func test_the_file_fits_the_game() -> void:
	begin()
	var faces := Face.book()
	check("who shouts is who makes the face for it", int(v.how.rules.heavy_damage) == int(faces.rules.roar_damage))
	for id in CAST + BOSSES:
		var own: Dictionary = v.how.fighters[id]
		var all: Dictionary = GameData.load_character(id).moves
		var wrong := []
		for move in own.moves:
			if not all.has(move):
				wrong.append(move)
				continue
			for n in own.moves[move]:
				if not can_say(id, n[1]) or n[0] < 1 or n[0] >= all[move].frames:
					wrong.append([move, n])
		for clip in own.clips:
			var frames: int = GameData.load_character(id).poses.clips[clip].frames
			for n in own.clips[clip]:
				if not KINDS.has(n[1]) or n[0] >= frames - 10:
					wrong.append([clip, n])
		check("%s: every move and clip in the file exists" % id, wrong.is_empty(), wrong)
		for kind in own.get("kinds", {}):
			check("...and so does the kind %s" % kind, can_say(id, kind), kind)


# --- When ---

func test_attacks() -> void:
	begin()
	talkative()
	check("a jab is not worth a word", kinds(hear(20, Pad.make(0, 0, A)), 0) == [], v._notes)
	for id in CAST + BOSSES:
		var all: Dictionary = GameData.load_character(id).moves
		for smash in ["fsmash", "usmash", "dsmash"]:
			var s: Array = v.shouts(id, smash, all[smash])
			var first: int = all[smash].hitboxes.map(func(h): return int(h.active[0])).min()
			check("%s shouts on %s, after he has charged and before it hits" % [id, smash], s.size() == 1 and s[0][1] == "heavy" and s[0][0] > all[smash].get("charge_frame", 0) and s[0][0] < first + 2, [s, first])
		check("%s has words for a special move of his" % id, v.how.fighters[id].moves.values().any(func(s): return s.any(func(n): return not KINDS.has(n[1]))))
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
	check("...and the other one is heard too", kinds(heard, 1).size() == 1 and kinds(heard, 1)[0] in ["hurt", "hard", "protest", "out"], heard)


func test_being_hit() -> void:
	begin()
	talkative()
	for q in [[{"damage": 2.0}, []], [{}, ["hurt"]], [{"tumble": true}, ["hard"]], [{"tumble": true, "doomed": true}, ["out"]]]:
		begin()
		w.events.assign([hit(q[0])])
		var got: Array = v.listen().map(func(n): return n[0].get_slice("_", 1))
		check("hit with %s he says %s" % [q[0], q[1]], got == q[1] or got == ["protest"] and q[1] == ["hard"], got)
	begin()
	var words := 0
	for i in 40:
		w.frame += 60
		w.events.assign([hit({"tumble": true})])
		words += int("protest" in v.listen()[0][0])
	check("he has words for it now and then, and mostly none", words in [1, 2], words)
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
	check("without a shield his head spins", v.listen().map(func(n): return n[0]) == ["%s_dizzy_1" % g.character.id], v._notes)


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
	check("...but the last cry goes before everything", v._notes.size() == 2 and "flak_out" in v._notes[1][0], v._notes)
	var last: String = v._notes[1][0]
	for note in v._notes:
		v.say(note)
	check("one throat, one voice: the first is cut off", v._throats[0][0].stream == v._cries[last].stream and v._throats[0][1].stream == v._cries[v._notes[0][0]].stream)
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


func test_no_parrots() -> void:
	begin()
	talkative()
	check("a special move has its word", v._want(0, "roll"))
	w.frame += 100
	check("...but not again right away", not v._want(0, "roll"))
	w.frame += 600
	check("...only when it has been a while", v._want(0, "roll"))
	begin("talon", "flak")
	check("War Eagle always has it", v._want(0, "eagle"))
	w.frame += 100
	check("...every time", v._want(0, "eagle"))
	begin("flak", "talon", 40.0)
	talkative()
	var heard := []
	for i in 3:
		both(Pad.make(1, 0, B))
		heard += hear(100)
	check("what he shouts instead is an ordinary shout", kinds(heard, 0).count("roll") == 1 and "heavy" in kinds(heard, 0), heard)


func test_falling() -> void:
	begin()
	v.fallen(1)
	check("whoever falls without a blow is heard, further off", v.said.size() == 1 and "talon_out" in v.said[0][0] and v.said[0][1] < 0.0, v.said)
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
	begin("flak", "talon", 40.0)
	w.versus = null
	check("whoever trains is not talked at", hear(700) == [], v._notes)
	begin("flak", "talon", 40.0)
	check("in a match somebody says something when it is quiet", kinds(hear(500)) == ["gesture", "gesture"])
	check("...but not all the time", kinds(hear(500)) == [])


## Remarks after a knockout. They wait for nothing in the simulation, so only their own clock counts.
func test_remarks() -> void:
	begin()
	talkative()
	v.fallen(1, 0)
	v.converse(v.how.rules.ko_after - 5)
	check("after a knockout there is a moment of silence", v.said.size() == 1, v.said)
	hush()
	v.converse(10)
	check("...then the one who did it has something to say", v.said.size() == 2 and "flak_ko" in v.said[1][0], v.said)
	hush()
	v.converse(400)
	check("...once", v.said.size() == 2, v.said)
	g._set_state("revive", 0)
	v.converse(1)
	v.converse(v.how.rules.back_after + 1)
	check("and whoever comes back has an answer", v.said.size() == 3 and "talon_back" in v.said[2][0], v.said)
	begin()
	v.fallen(1)
	hush()
	v.converse(300)
	check("nobody boasts about somebody who just fell off", v.said.size() == 1, v.said)
	begin()
	w.versus.phase = "over"
	v.fallen(1, 0)
	hush()
	v.converse(300)
	check("the last knockout is left to his victory", v.said.size() == 1, v.said)
	begin()
	v.fallen(1, 0)
	v.main.world = World.new(w.data)
	v.converse(300)
	check("a new match does not hear remarks about the last one", v.said.size() == 1, v.said)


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
	check("a closed mouth when he says nothing", v.mouth(0) == -1.0, v.mouth(0))
	check("voices go their own way to the speaker", at > 0 and v._throats.all(func(p): return p.all(func(x): return x.bus == Voices.BUS)))
	v.set_volume(0)
	check("volume 0 is silence", AudioServer.is_bus_mute(at))
	v.set_volume(3)
	var quiet := AudioServer.get_bus_volume_db(at)
	v.set_volume(9)
	check("and up again", not AudioServer.is_bus_mute(at) and AudioServer.get_bus_volume_db(at) > quiet + 6.0)
