extends Node
## What the fighters say, shout and groan. It listens to the same frames as sounds.gd and belongs to it. Decoration only.
## When they do is in data/voices.json. What they say is in art/sound/voices/lines.json, and the recordings are in voices/.
##
## Online some frames are played again. So whether he cries out, and what, follows from the frame and from what is in
## memory(), never from chance. Remarks after a knockout are different: that is only told once it is certain.

const Music := preload("res://view/music.gd")
const GameData := preload("res://sim/game_data.gd")
const BUS := "Voices"
const FOLDER := "res://voices/"
## How wide his mouth is on each frame, one digit each, for the recordings that come with the game.
const MOUTHS := "res://voices/mouths.json"
const THROATS := 4
## How much the pitch wanders, so that no two shouts are the same. Words less.
const WANDER := 0.035
const WANDER_WORDS := 0.01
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
var _mouths := {}
## For each player the voice that speaks and the one that is being cut off.
var _throats: Array = []
## What is known about each player's voice. See _of().
var _minds := {}
var _world
var _notes: Array = []

## Frames as they pass for the ears, also in the menus. Stands still during a pause.
var _clock := 0.0
## What waits until somebody else has finished his sentence: [[note, until], ...]
var _queue: Array = []
## Remarks to be made: [[whose, kind, when], ...], who was knocked out and has a word to say when he is back, and the last of each.
var _remarks: Array = []
var _gone := {}
var _last_remark := {}


func _ready() -> void:
	how = GameData.load_json("res://data/voices.json")
	if FileAccess.file_exists(MOUTHS):
		_mouths = GameData.load_json(MOUTHS)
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
	_cries[cry] = {"stream": stream, "frames": ceili(stream.get_length() * 60.0), "who": who, "kind": kind}


func _exit_tree() -> void:
	hush()
	for pair in _throats:
		for voice in pair:
			voice.stream = null


## Not another word from anybody.
func hush() -> void:
	_queue.clear()
	_remarks.clear()
	_gone.clear()
	for pair in _throats:
		for voice in pair:
			voice.stop()


func _process(delta: float) -> void:
	for pair in _throats:
		if pair[1].playing:
			pair[1].volume_db -= HUSH * delta
			if pair[1].volume_db < -60.0:
				pair[1].stop()
	if not main.get("paused") and not main.get("still"):
		converse(delta * 60.0)


## So much time has passed, in frames. Whoever has been waiting for his turn to speak may have it now.
func converse(frames: float) -> void:
	_clock += frames
	_meet()
	for i in _gone.keys():
		if main.world.fighters[i].state == "revive":
			_gone.erase(i)
			# Somebody new has not been here before.
			_remarks.append([i, "gesture" if main.world.versus and main.world.versus.line_of(i) else "back", _clock + how.rules.back_after])
	for r in _remarks.duplicate():
		if _clock >= r[2]:
			_remarks.erase(r)
			_remark(r[0], r[1])
	while not _queue.is_empty():
		var next: Array = _queue[0]
		if _clock < next[1] and _is_speaking(next[0][3]):
			break
		_queue.pop_front()
		if _clock < next[1]:
			say(next[0])


## A remark that has nothing to do with the frame it is made on.
func _remark(i: int, kind: String) -> void:
	var f = main.world.fighters[i]
	var all := cries(f.character.id, kind).filter(func(n): return n != _last_remark.get([i, kind], ""))
	if all.is_empty() or f.state == "gone" or randf() >= _kind(f.character.id, kind).get("chance", 1.0):
		return
	var name_: String = all[randi() % all.size()]
	_last_remark[[i, kind]] = name_
	say([name_, _kind(f.character.id, kind).loud, _pitch(i), i])


## A new match: nobody remembers the last one.
func _meet() -> void:
	if main.world != _world:
		_world = main.world
		_minds.clear()
		_queue.clear()
		_remarks.clear()
		_gone.clear()
		salt = randi()


## Is somebody other than this one in the middle of a sentence?
func _is_speaking(but: int) -> bool:
	for i in _throats.size():
		var player: AudioStreamPlayer = _throats[i][0]
		if i != but % THROATS and player.playing and _kind(player.get_meta("who"), player.get_meta("kind")).has("waits"):
			return true
	return false


## 0 to 10, like the sounds.
func set_volume(v: float) -> void:
	var at := Music.bus(BUS)
	AudioServer.set_bus_mute(at, v <= 0.0)
	AudioServer.set_bus_volume_db(at, how.rules.level_db + linear_to_db(pow(v / 10.0, 1.6)) if v > 0.0 else -80.0)


## How far his mouth is open for what he is saying right now, 0 to 1, or -1 if he says nothing.
func mouth(i: int) -> float:
	var player: AudioStreamPlayer = _throats[i % THROATS][0]
	if not player.playing:
		return -1.0
	var at := int(player.get_playback_position() * 60.0)
	var shape: String = _mouths.get(player.get_meta("name"), "")
	if shape == "":
		# Somebody else's recording. Nobody has looked at it, so he just moves his lips.
		return absf(sin(at * 0.35)) * 0.8
	return int(shape[at]) / 9.0 if at < shape.length() else 0.0


## The same for a portrait: whoever of these fighters is speaking.
func mouth_of(who: String) -> float:
	for i in _throats.size():
		if _throats[i][0].playing and _throats[i][0].get_meta("who") == who:
			return mouth(i)
	return -1.0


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
	_meet()
	for e in main.world.events:
		if e.type == "hit":
			_struck(e)
		elif e.type == "armor" and e.has("way") and e.damage >= how.rules.hurt_damage:
			_want(e.victim, "hurt")
		elif e.type == "rage":
			_want(e.fighter, "rage")
	for f in main.world.fighters:
		_begin_state(f)
		_exert(f)
		_perform(f)
	return _notes


## Somebody is out, and this one did it (or nobody, -1). If no blow did it, or it was long ago, nobody has heard from him yet.
func fallen(i: int, by := -1) -> void:
	_meet()
	if main.world.versus != null and main.world.versus.phase != "over":
		_gone[i] = true
		# Nobody boasts of having got rid of his own mate.
		if by >= 0 and by != i and not main.world.versus.are_mates(by, i):
			_remarks.append([by, "ko", _clock + how.rules.ko_after])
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


## since, until, rank, kind: his last cry. turns: how often he could have made one of each kind. heard, at: the last of each kind, and when.
func _of(i: int) -> Dictionary:
	if not _minds.has(i):
		_minds[i] = {"since": -9999, "until": -9999, "rank": 0, "kind": "", "turns": {}, "heard": {}, "at": {}, "state": -1, "move": [-1, -1], "clip": ["", 0.0]}
	return _minds[i]


func _struck(e: Dictionary) -> void:
	if e.doomed:
		_want(e.victim, "out")
	elif e.tumble:
		if not _want(e.victim, "protest"):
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
			if not _want(f.index, all[i][1]) and _kind(f.character.id, all[i][1]).has("otherwise"):
				_want(f.index, _kind(f.character.id, all[i][1]).otherwise)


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


## A gesture, or what he does when he has won. Whoever trains wants his quiet.
func _perform(f) -> void:
	if main.world.versus == null:
		return
	var m := _of(f.index)
	var before: float = m.clip[1] if m.clip[0] == f.pose.clip else -1.0
	for n in how.fighters.get(f.character.id, {}).get("clips", {}).get(f.pose.clip, []):
		if before < n[0] and f.pose.time >= n[0]:
			_want(f.index, n[1])
	m.clip = [f.pose.clip, f.pose.time]


# --- Crying out ---

## A word that belongs to one move is not among the kinds. All of those are calls.
func _kind(who: String, kind: String) -> Dictionary:
	var k: Dictionary = how.kinds.get(kind, how.kinds.call).duplicate()
	k.merge(how.fighters.get(who, {}).get("kinds", {}).get(kind, {}), true)
	return k


## He has a reason to. Whether he does depends on what he is shouting already, and on his nature.
func _want(i: int, kind: String, louder := 0.0) -> bool:
	var who: String = main.world.fighters[i].character.id
	var all := cries(who, kind)
	if all.is_empty():
		return false
	var m := _of(i)
	var k := _kind(who, kind)
	var frame: int = main.world.frame
	var turn: int = m.turns.get(kind, 0)
	m.turns[kind] = turn + 1
	# In a replay somebody can go back in time. Then what is still to come does not count.
	if frame >= m.since:
		if frame < m.until and k.rank < m.rank or frame - m.since < k.get("rest", 0) and k.rank <= m.rank:
			return false
		if m.at.has(kind) and frame - m.at[kind] < k.get("every", 0):
			return false
	# The hash alone would hardly change from one turn to the next.
	var dice: int = rand_from_seed(hash("%d %d %s %d" % [salt, i, kind, turn]))[0]
	if (dice >> 8 & 0xffff) / 65536.0 >= k.get("chance", 1.0):
		return false
	var at: int = (dice & 0xff) % all.size()
	if all.size() > 1 and all[at] == m.heard.get(kind, ""):
		at = (at + 1) % all.size()
	m.heard[kind] = all[at]
	m.at[kind] = frame
	m.since = frame
	m.until = frame + _cries[all[at]].frames
	m.rank = k.rank
	m.kind = kind
	_notes.append([all[at], k.loud + louder, _pitch(i), i])
	return true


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
		say([all[randi() % all.size()], float(_kind(who, kind).loud), 1.0, side], true)


## A sentence of a scene, by its name. Returns how long it takes, in seconds, or 0 if nobody has recorded it.
func recite(cry: String, side: int) -> float:
	if not _cries.has(cry):
		return 0.0
	say([cry, float(_kind(_cries[cry].who, _cries[cry].kind).loud), 1.0, side], true)
	return _cries[cry].frames / 60.0


## Everybody has only one voice, so what he was saying is cut off, unless it mattered more. Two do not talk at the same time:
## a sentence waits until the other one has finished his, but not for long. Something can be meant to be heard in any case.
func say(note: Array, always := false) -> void:
	var cry: Dictionary = _cries[note[0]]
	var k := _kind(cry.who, cry.kind)
	var pair: Array = _throats[note[3] % THROATS]
	if not always and pair[0].playing and _kind(pair[0].get_meta("who"), pair[0].get_meta("kind")).rank > k.rank:
		return
	if k.has("waits") and _is_speaking(note[3]):
		_queue.append([note, _clock + k.waits])
		return
	said.append(note)
	if said.size() > 200:
		said.pop_front()
	pair.reverse()
	pair[0].set_meta("name", note[0])
	pair[0].set_meta("who", cry.who)
	pair[0].set_meta("kind", cry.kind)
	pair[0].stream = _cries[note[0]].stream
	pair[0].volume_db = note[1]
	var wander := WANDER_WORDS if k.has("waits") else WANDER
	pair[0].pitch_scale = note[2] * randf_range(1.0 - wander, 1.0 + wander)
	if pair[0].is_inside_tree():
		pair[0].play()
