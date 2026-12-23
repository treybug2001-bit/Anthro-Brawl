extends SceneTree
## The music in the real game: every song is there and goes round without a seam, and the right one plays at the right time.
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_music_tests.gd

const KEYS := -1
const RATE := 44100

var main
var m
var music
var passed := 0
var failed := 0


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " + what if ok else "  FAIL  %s   got: %s" % [what, got])


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await frames(3)
	m = main.menus
	music = main.music
	_songs()
	await _which_one_plays()
	await _volumes()
	main.queue_free()
	await frames(20)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


## A piece of a song as the game would play it, from this second on. In a mix of both sides.
func _piece(stream: AudioStream, from: float, seconds: float) -> PackedVector2Array:
	var play := stream.instantiate_playback()
	play.start(from)
	var out := PackedVector2Array()
	while out.size() < seconds * RATE:
		out.append_array(play.mix_audio(1.0, 4096))
	return out


static func _power(a: PackedVector2Array, from: int, n: int) -> float:
	var sum := 0.0
	for i in n:
		sum += a[from + i].length_squared()
	return sum / n


func _songs() -> void:
	var needed := [music.how.title, music.how.select]
	for id in main.data.settings.stages:
		var song: String = main.data.load_stage(id).get("music", "")
		check("%s has its own song" % id, song != "" and not song in needed, song)
		needed.append(song)
	for id in needed:
		check("%s is there" % id, music.songs.has(id), music.songs.keys())
		if not music.songs.has(id):
			continue
		var stream: AudioStream = music.songs[id].stream
		var long := stream.get_length()
		var back: float = stream.loop_offset
		check("%s: long enough, with a short beginning that is heard once" % id, stream.loop and long - back > 60.0 and back < 30.0, [long, back])
		# Across the end: what comes after it is what stands at the loop point, to the sample.
		var over := _piece(stream, long - 0.5, 1.5)
		var there := _piece(stream, back, 1.0)
		var end := int(round(0.5 * RATE))
		var best := 1e9
		var at := 0
		for shift in range(-64, 65):
			var off := 0.0
			for i in range(0, 6000, 5):
				off += (over[end + shift + 200 + i] - there[200 + i]).length_squared()
			if off < best:
				best = off
				at = shift
		var size := _power(there, 200, 6000) * 1200.0
		check("...and it goes on exactly where it should", best < size * 0.02, [best / size, at])
		# No click: the step from one sample to the next is no bigger at the seam than when the same beat came for the first time.
		var first := _piece(stream, back - 0.1, 0.2)
		var usual := 0.0
		var here := 0.0
		for i in range(-100, 100):
			here = maxf(here, (over[end + i + 1] - over[end + i]).length())
			usual = maxf(usual, (first[int(0.1 * RATE) + i + 1] - first[int(0.1 * RATE) + i]).length())
		check("...without a click", here <= usual * 1.15 + 0.01, [here, usual])
		var loud := 10.0 * log(_power(over, 0, over.size() - 1) * 0.5) / log(10.0)
		check("...and without a hole in the sound", loud > -24.0 and loud < -8.0, loud)


func _which_one_plays() -> void:
	main.to_title()
	await frames(3)
	check("the title has the menu song", music.current == "menu", music.current)
	m.go_to("options")
	await frames(3)
	check("...and so have the options", music.current == "menu", music.current)
	m.act(KEYS, "back")
	m.pick_fighters("versus")
	await frames(3)
	check("picking fighters has its own", music.current == "select", music.current)
	check("...the old one fades out under it", music._voices[1 - music._at].playing and music._voices[music._at].playing)
	m.go_to("rules")
	await frames(3)
	check("looking at the rules does not change it", music.current == "select", music.current)
	m.act(KEYS, "back")
	await frames(60)
	check("then only one is left", not music._voices[1 - music._at].playing and music._voices[music._at].playing)
	m._from.stage = "select"
	m.open("stage")
	for i in 4:
		m.act(KEYS, "right")
		await frames(2)
		check("no jumping about while looking at stages", music.current == "select", music.current)
	for id in main.data.settings.stages:
		main.stage_choice = id
		main.begin_versus(m.picks)
		m.close()
		await frames(2)
		check("a match on %s has the song of that stage" % id, music.current == main.data.stage.music and music._voices[music._at].stream == music.songs[main.data.stage.music].stream, music.current)
	var voice: int = music._at
	main.rematch()
	await frames(2)
	check("a rematch starts it again", music._at != voice and music.current == main.data.stage.music)
	voice = music._at
	main._open_pause()
	await frames(40)
	check("the pause menu pushes it back", music.soft == 1.0 and AudioServer.is_bus_effect_enabled(music.bus(music.BUS), 0) and music._muffle.cutoff_hz < 700.0, [music.soft, music._muffle.cutoff_hz])
	m.go_to("options")
	await frames(2)
	check("...also in the options, and it goes on", music.current == main.data.stage.music and music._at == voice)
	m.act(KEYS, "back")
	m.resume()
	await frames(40)
	check("and after it, it is back in full", music.soft == 0.0 and not AudioServer.is_bus_effect_enabled(music.bus(music.BUS), 0) and music._at == voice, music.soft)
	main.world.versus.phase = "over"
	main.world.versus.winner = 0
	main.world.versus.ended_by = "stocks"
	await frames(2)
	check("when the match is over it fades away", music.current == "" and music._voices[voice].playing, music.current)
	m.open("results")
	await frames(2)
	check("the results have the song of the fighter select", music.current == "select", music.current)
	main.stage_choice = "rooftop"
	main.begin_training("yuzu", "flak")
	await frames(2)
	check("training has the song of the stage", music.current == "rooftop", music.current)
	main.to_title()
	await frames(2)
	check("and the title its own again", music.current == "menu", music.current)


func _volumes() -> void:
	var on: int = music.bus(music.BUS)
	var sounds: int = music.bus(music.SOUNDS_BUS)
	check("sounds and music go separate ways", on != sounds and main.sounds._voices.all(func(v): return v.bus == music.SOUNDS_BUS) and music._voices.all(func(v): return v.bus == music.BUS))
	check("every hit pushes the music down", AudioServer.get_bus_effect(on, 1).sidechain == music.SOUNDS_BUS and AudioServer.get_bus_effect_count(on) == 2)
	m.go_to("options")
	var rows: Array = m.rows()
	var row: int = rows.find_custom(func(r): return r.text == "MUSIC")
	check("music has its own row in the options", row >= 0)
	m._row.options = row
	for i in 10:
		m.act(KEYS, "left")
	check("down to 0 it is off", AudioServer.is_bus_mute(on) and not AudioServer.is_bus_mute(sounds) and m.rows()[row].value == "Off", m.rows()[row].value)
	m.act(KEYS, "right")
	var quiet := AudioServer.get_bus_volume_db(on)
	m.act(KEYS, "right")
	check("and up again", not AudioServer.is_bus_mute(on) and AudioServer.get_bus_volume_db(on) > quiet + 3.0)
	check("it is one of the options the game remembers", "music_volume" in main.KEPT_OPTIONS)
	var before: int = music._at
	main.sounds.set_volume(0)
	check("the sounds can be off by themselves", AudioServer.is_bus_mute(sounds) and not AudioServer.is_bus_mute(on))
	main.sounds.set_volume(main.data.settings.volume)
	await frames(2)
	check("and none of that restarts the song", music._at == before)
