extends Node
## What the fighters shout, bark and yelp. It listens to the same frames as sounds.gd and belongs to it. Decoration only.
## When they do is in data/voices.json. The cries are in voices/, made by art/sound/voices/make_voices.py.
##
## Online some frames are played again. So whether he cries out, and what, follows from the frame and from what is in
## memory(), never from chance.

const Music := preload("res://view/music.gd")
const GameData := preload("res://sim/game_data.gd")
const BUS := "Voices"
const FOLDER := "res://voices/"
const THROATS := 4
## How much the pitch wanders, so that no two barks are the same.
const WANDER := 0.035
## A cry that is cut off is gone this quickly, in dB a second. At once would click.
const HUSH := 1400.0

var main
var how: Dictionary
## Everything said, for the tests: [name, loudness, pitch, whose]
var said: Array = []
## Makes every match different.
var salt := 0

## {fighter: {kind: [names]}}, and {name: {stream, frames}}
var _kinds := {}
var _cries := {}
## For each player the voice that speaks and the one that is being cut off.
var _throats: Array = []
## What is known about each player's voice. See _of().
var _minds := {}
var _world
var _notes: Array = []


func _ready() -> void:
	how = GameData.load_json("res://data/voices.json")
	Music.bus(BUS)
	var files := Array(ResourceLoader.list_directory(FOLDER)).filter(func(n): return n.get_extension() in ["wav", "ogg", "mp3"])
	files.sort()
	for file in files:
		_take(file)
	for i in THROATS:
		var pair := []
		for k in 2:
			var voice := AudioStreamPlayer.new()
			voice.bus = BUS
			add_child(voice)
			pair.append(voice)
		_throats.append(pair)
	set_volume(main.data.settings.voice_volume)


## flak_light_2.wav is one of the cries of the kind "light", flak_out.wav the only one of the kind "out".
func _take(file: String) -> void:
	var cry := file.get_basename()
	var who := cry.get_slice("_", 0)
	var kind := cry.get_slice("_", 1)
	if not _kinds.has(who):
		_kinds[who] = {}
	if not _kinds[who].has(kind):
		_kinds[who][kind] = []
	_kinds[who][kind].append(cry)
	var stream: AudioStream = load(FOLDER + file)
	_cries[cry] = {"stream": stream, "frames": ceili(stream.get_length() * 60.0)}


func _exit_tree() -> void:
	for pair in _throats:
		for voice in pair:
			voice.stop()
			voice.stream = null


func _process(delta: float) -> void:
	for pair in _throats:
		if pair[1].playing:
			pair[1].volume_db -= HUSH * delta
			if pair[1].volume_db < -60.0:
				pair[1].stop()


## 0 to 10, like the sounds.
func set_volume(v: float) -> void:
	var at := Music.bus(BUS)
	AudioServer.set_bus_mute(at, v <= 0.0)
	AudioServer.set_bus_volume_db(at, how.rules.level_db + linear_to_db(pow(v / 10.0, 1.6)) if v > 0.0 else -80.0)


## The cries of this kind he has, by name.
func cries(who: String, kind: String) -> Array:
	return _kinds.get(who, {}).get(kind, [])


# --- Listening ---

## One simulation frame has passed.
func tick() -> void:
	for note in listen():
		say(note)


## What the fighters have to say on this frame: [[name, loudness, pitch, whose], ...]. Plays nothing.
func listen() -> Array:
	_notes = []
	if main.world != _world:
		_world = main.world
		_minds.clear()
		salt = randi()
	for e in main.world.events:
		if e.type == "hit":
			_struck(e)
	for f in main.world.fighters:
		_begin_state(f)
		_exert(f)
		_perform(f)
	return _notes


## Somebody is out. If no blow did it, or it was long ago, nobody has heard from him yet.
func fallen(i: int) -> void:
	var m := _of(i)
	var age: int = main.world.frame - m.since
	if m.kind == "out" and age >= 0 and age < 150:
		return
	_notes = []
	_want(i, "out", how.rules.fallen_db)
	for note in _notes:
		say(note)


func memory() -> Dictionary:
	return _minds.duplicate(true)


func remember(kept: Dictionary) -> void:
	_minds = kept.duplicate(true)


## since, until, rank, kind: his last cry. turns: how often he could have made one of each kind. heard: the last of each kind.
func _of(i: int) -> Dictionary:
	if not _minds.has(i):
		_minds[i] = {"since": -9999, "until": -9999, "rank": 0, "kind": "", "turns": {}, "heard": {}, "state": -1, "move": [-1, -1], "clip": ["", 0.0]}
	return _minds[i]


func _struck(e: Dictionary) -> void:
	if e.doomed:
		_want(e.victim, "out")
	elif e.tumble:
		_want(e.victim, "hard")
	elif e.damage >= how.rules.hurt_damage:
		_want(e.victim, "hurt")


func _begin_state(f) -> void:
	var m := _of(f.index)
	if m.state != f.state_count:
		m.state = f.state_count
		if how.states.has(f.state):
			_want(f.index, how.states[f.state])


## An attack is shouted a moment before it can hit, like in sounds.gd.
func _exert(f) -> void:
	if f.move.is_empty() or f.hitlag > 0:
		return
	var m := _of(f.index)
	var all := shouts(f.character.id, f.move_id, f.move)
	for i in all.size():
		if f.state_frame == int(all[i][0]) and m.move != [f.state_count, i]:
			m.move = [f.state_count, i]
			_want(f.index, all[i][1])


## [[on this frame, kind], ...] for a move: from the file, or from what it does.
func shouts(who: String, id: String, move: Dictionary) -> Array:
	var own: Dictionary = how.fighters.get(who, {}).get("moves", {})
	if own.has(id):
		return own[id]
	var ahead := int(how.rules.ahead)
	if move.has("throw"):
		return [] if move.has("lift") else [[maxi(int(move.throw.frame) - ahead, 1), "light"]]
	var first := 9999
	var most := 0.0
	for h in move.get("hitboxes", []):
		if not h.get("grab", false) and not h.get("touch", false):
			first = mini(first, int(h.active[0]))
			most = maxf(most, float(h.get("damage", 0.0)))
	if first == 9999 or most < how.rules.light_damage:
		return []
	# He holds his breath for as long as he charges.
	var at := maxi(first - ahead, int(move.get("charge_frame", 0)) + 1)
	return [[at, "heavy" if move.has("charge_frame") or most >= how.rules.heavy_damage else "light"]]


## A gesture, or what he does when he has won.
func _perform(f) -> void:
	var m := _of(f.index)
	var before: float = m.clip[1] if m.clip[0] == f.pose.clip else -1.0
	for n in how.fighters.get(f.character.id, {}).get("clips", {}).get(f.pose.clip, []):
		if before < n[0] and f.pose.time >= n[0]:
			var counting: bool = main.world.versus != null and main.world.versus.phase == "count"
			_want(f.index, n[1], how.rules.count_db if counting else 0.0)
	m.clip = [f.pose.clip, f.pose.time]


# --- Crying out ---

func _kind(who: String, kind: String) -> Dictionary:
	var k: Dictionary = how.kinds[kind].duplicate()
	k.merge(how.fighters.get(who, {}).get("kinds", {}).get(kind, {}), true)
	return k


## He has a reason to. Whether he does depends on what he is shouting already, and on his nature.
func _want(i: int, kind: String, louder := 0.0) -> void:
	var who: String = main.world.fighters[i].character.id
	var all := cries(who, kind)
	if all.is_empty():
		return
	var m := _of(i)
	var k := _kind(who, kind)
	var frame: int = main.world.frame
	var turn: int = m.turns.get(kind, 0)
	m.turns[kind] = turn + 1
	# In a replay somebody can go back in time. Then what is still to come does not count.
	if frame >= m.since:
		if frame < m.until and k.rank < m.rank or frame - m.since < k.get("rest", 0) and k.rank <= m.rank:
			return
	# The hash alone would hardly change from one turn to the next.
	var dice: int = rand_from_seed(hash("%d %d %s %d" % [salt, i, kind, turn]))[0]
	if (dice >> 8 & 0xffff) / 65536.0 >= k.get("chance", 1.0):
		return
	var at: int = (dice & 0xff) % all.size()
	if all.size() > 1 and all[at] == m.heard.get(kind, ""):
		at = (at + 1) % all.size()
	m.heard[kind] = all[at]
	m.since = frame
	m.until = frame + _cries[all[at]].frames
	m.rank = k.rank
	m.kind = kind
	_notes.append([all[at], k.loud + louder, _pitch(i), i])


## Two of the same fighter do not have quite the same voice.
func _pitch(i: int) -> float:
	var before := 0
	for k in i:
		if main.world.fighters[k].character.id == main.world.fighters[i].character.id:
			before += 1
	return how.rules.twins[mini(before, how.rules.twins.size() - 1)]


## A cry outside of a match, on the fighter select or in the options.
func show_off(who: String, kind := "gesture", side := 0) -> void:
	var all := cries(who, kind)
	if not all.is_empty():
		say([all[randi() % all.size()], float(_kind(who, kind).loud), 1.0, side])


## Everybody has only one voice, so what he was saying is cut off.
func say(note: Array) -> void:
	said.append(note)
	if said.size() > 200:
		said.pop_front()
	var pair: Array = _throats[note[3] % THROATS]
	pair.reverse()
	pair[0].stream = _cries[note[0]].stream
	pair[0].volume_db = note[1]
	pair[0].pitch_scale = note[2] * randf_range(1.0 - WANDER, 1.0 + WANDER)
	if pair[0].is_inside_tree():
		pair[0].play()
