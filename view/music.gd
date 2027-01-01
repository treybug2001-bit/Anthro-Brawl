extends Node
## Plays the music. It looks at what is on screen and picks the song by itself, so nobody has to tell it. Decoration only.
## The songs are in music/: <id>.ogg or <id>.mp3, and <id>.json with the moment they go back to when they end ("loop_from", in seconds).
## Ours are made by art/sound/music/make_music.py. Which one plays where is in data/music.json and in each stage's "music".

const GameData := preload("res://sim/game_data.gd")
const BUS := "Music"
const SOUNDS_BUS := "Sounds"
## These screens lie over others, which keep their song.
const ON_TOP := ["rules", "options", "controls", "bind"]

var main
var how: Dictionary
## {id: {stream, title, level}}
var songs := {}
## The song that plays, or "".
var current := ""
## How far the music has stepped back for the pause menu, 0 to 1.
var soft := 0.0

var _voices: Array = []
## Which of the two voices has the song. The other one fades out.
var _at := 0
var _fades := [0.0, 0.0]
var _levels := [0.0, 0.0]
var _fade_time := 1.0
var _match
var _muffle := AudioEffectLowPassFilter.new()
var _volume := 0.0


## Sounds and music each have their own bus, made on first use.
static func bus(title: String) -> int:
	if AudioServer.get_bus_index(title) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, title)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	return AudioServer.get_bus_index(title)


func _ready() -> void:
	how = GameData.load_json("res://data/music.json")
	bus(SOUNDS_BUS)
	var mine := bus(BUS)
	while AudioServer.get_bus_effect_count(mine) > 0:
		AudioServer.remove_bus_effect(mine, 0)
	AudioServer.add_bus_effect(mine, _muffle)
	# Every hit pushes the music down for a moment, so it is always heard.
	var duck := AudioEffectCompressor.new()
	duck.sidechain = SOUNDS_BUS
	duck.threshold = how.duck.threshold_db
	duck.ratio = how.duck.ratio
	duck.attack_us = how.duck.attack_ms * 1000.0
	duck.release_ms = how.duck.release_ms
	AudioServer.add_bus_effect(mine, duck)
	if AudioServer.get_bus_effect_count(0) == 0:
		# Many hits and the music at once must not crackle.
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)
	for file in ResourceLoader.list_directory("res://music"):
		if file.get_extension() in ["ogg", "mp3"]:
			_load(file)
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.bus = BUS
		add_child(voice)
		_voices.append(voice)
	set_volume(main.data.settings.music_volume)


func _load(file: String) -> void:
	var id := file.get_basename()
	var stream: AudioStream = load("res://music/" + file)
	var notes := {}
	if FileAccess.file_exists("res://music/%s.json" % id):
		notes = GameData.load_json("res://music/%s.json" % id)
	stream.loop = true
	stream.loop_offset = notes.get("loop_from", 0.0)
	songs[id] = {"stream": stream, "title": notes.get("title", id.capitalize()), "level": notes.get("level_db", 0.0)}


## 0 to 10, like the sounds.
func set_volume(v: float) -> void:
	_volume = v
	_set_level()


func _set_level() -> void:
	var at := bus(BUS)
	AudioServer.set_bus_mute(at, _volume <= 0.0)
	AudioServer.set_bus_volume_db(at, how.level_db + how.pause.level_db * soft + (linear_to_db(pow(_volume / 10.0, 1.6)) if _volume > 0.0 else -80.0))
	AudioServer.set_bus_effect_enabled(at, 0, soft > 0.01)
	_muffle.cutoff_hz = 18000.0 * pow(how.pause.cutoff_hz / 18000.0, soft)


func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null


## The song for this moment.
func wanted() -> String:
	var screen: String = main.menus.screen
	if screen in ON_TOP and current != "":
		return current
	if screen in ["select", "stage", "results", "run", "scene", "tally", "finale", "round", "held", "course", "cleared"]:
		return how.select
	if main.mode == "title":
		return how.title
	if main.world.versus != null and main.world.versus.phase == "over":
		# The winner gets a moment of silence.
		return ""
	return main.data.stage.get("music", "")


func _process(delta: float) -> void:
	var next := wanted()
	# A new match begins with the beginning of its song.
	var again: bool = main.mode in ["versus", "replay"] and _match != main.world and next == main.data.stage.get("music", "")
	if again:
		# Whoever starts over on a course goes on with the same song.
		again = not (next == current and main.world.targets)
		_match = main.world
	if next != current or again:
		_turn_to(next)
	for i in 2:
		if i != _at and _voices[i].playing:
			_fades[i] -= delta / _fade_time
			_voices[i].volume_db = _levels[i] + linear_to_db(maxf(_fades[i], 0.0001))
			if _fades[i] <= 0.0:
				_voices[i].stop()
	# It steps back while somebody has something to say.
	var goal := 1.0 if main.paused and main.menus.is_open() and main.mode != "title" or main.menus.screen == "scene" else 0.0
	if soft != goal:
		soft = move_toward(soft, goal, delta / how.pause.seconds)
		_set_level()


func _turn_to(id: String) -> void:
	current = id
	_fade_time = how.over_fade_seconds if id == "" else how.fade_seconds
	_fades[_at] = 1.0
	_at = 1 - _at
	_voices[_at].stop()
	if songs.has(id):
		_levels[_at] = songs[id].level
		_voices[_at].stream = songs[id].stream
		_voices[_at].volume_db = _levels[_at]
		_voices[_at].play()
