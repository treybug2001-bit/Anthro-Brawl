extends Node
## Plays the sounds. It listens to the events of each simulation frame, and to what the fighters have started
## doing. Decoration only. The files are made by art/sound/make_sounds.gd.

const Music := preload("res://view/music.gd")
const Voices := preload("res://view/voices.gd")

const VOICES := 24
## Every sound wanders a little in pitch, so that ten jabs do not sound like one. The menus and the count stay true.
const WANDER := 0.06
const STEADY := ["count", "go", "game", "revive", "menu_move", "menu_ok", "menu_back", "menu_pick"]
const STEP_LENGTH := 19.0
const FEET := {"jump": "jump", "air_jump": "air_jump", "landing": "land", "landing_special": "land", "landing_attack": "land", "knockdown": "knockdown", "dash": "dash", "carry_jump": "jump", "carry_land": "land",
	"shield_on": "shield_on", "ledge_catch": "grab", "skid": "dash", "roll_forward": "dash", "roll_back": "dash"}

## A blow with one of these sounds like what it is.
const WEAPONS := {"bat": "hit_bat", "chair": "hit_chair", "hammer": "hit_hammer"}

var main
## What comes out of the fighters themselves.
var voices = Voices.new()
var _streams := {}
var _voices: Array = []
var _next := 0
## What each fighter was doing on the last frame.
var _seen := {}
var _walked := {}
## {sound: frame it was last played}, so the same one never doubles up on a frame.
var _last := {}
## Everything played, for the tests.
var played: Array = []


func _ready() -> void:
	Music.bus(Music.SOUNDS_BUS)
	for file in ResourceLoader.list_directory("res://sounds"):
		if file.ends_with(".wav"):
			_streams[file.get_basename()] = load("res://sounds/" + file)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = Music.SOUNDS_BUS
		add_child(voice)
		_voices.append(voice)
	set_volume(main.data.settings.volume)
	voices.main = main
	add_child(voices)


## 0 to 10. Each step sounds about as big as the one before it.
func set_volume(v: float) -> void:
	var at := Music.bus(Music.SOUNDS_BUS)
	AudioServer.set_bus_mute(at, v <= 0.0)
	AudioServer.set_bus_volume_db(at, linear_to_db(pow(v / 10.0, 1.6)) if v > 0.0 else -80.0)


func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null


func has(sound: String) -> bool:
	return _streams.has(sound)


func play(sound: String, loud := 0.0, pitch := 1.0) -> void:
	played.append(sound)
	if played.size() > 200:
		played.pop_front()
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[sound]
	voice.volume_db = loud
	voice.pitch_scale = pitch * (1.0 if sound in STEADY else randf_range(1.0 - WANDER, 1.0 + WANDER))
	voice.play()


## Once per simulation frame at most.
func _hear(sound: String, loud := 0.0, pitch := 1.0) -> void:
	if _notes != null:
		_notes.append([sound, loud, pitch])
	elif _last.get(sound, -1) != main.world.frame:
		_last[sound] = main.world.frame
		play(sound, loud, pitch)


## One simulation frame has passed.
func tick() -> void:
	hear_events()
	for f in main.world.fighters:
		_listen_to(f)
	voices.tick()


func hear_events() -> void:
	for e in main.world.events:
		_hear_event(e)
		if e.type == "ko":
			voices.fallen(e.victim, e.by)


# --- For matches online, where frames are played again ---

var _notes = null


## What the fighters can be heard doing on this frame: [[name, loudness, pitch]], and whose voice it is if it is one. Plays nothing.
func overhear() -> Array:
	_notes = []
	for f in main.world.fighters:
		_listen_to(f)
	var out: Array = _notes
	_notes = null
	return out + voices.listen()


## Plays one of those.
func play_note(note: Array) -> void:
	if note.size() > 3:
		voices.say(note)
	else:
		play(note[0], note[1], note[2])


## What it knows about the frames before, to be able to go back to them.
func memory() -> Array:
	return [_seen.duplicate(), _walked.duplicate(), voices.memory()]


func remember(kept: Array) -> void:
	_seen = kept[0].duplicate()
	_walked = kept[1].duplicate()
	voices.remember(kept[2])


func _hear_event(e: Dictionary) -> void:
	match e.type:
		"hit":
			_hear_hit(e)
		"shield":
			_hear("shield_hit", clampf(e.damage * 0.4 - 5.0, -5.0, 1.0), 1.15 - e.damage * 0.012)
		"pummel":
			_hear("hit_light")
		"blocked", "clash":
			_hear("tick" if e.get("small", false) else "clash", -3.0)
		"wound":
			if main.world.fighters[e.fighter].character.has("blade"):
				_hear("wound_full" if e.full else "wound", 0.0, 1.0 if e.full else 0.9 + 0.09 * e.level)
			else:
				_hear("whistle" if e.full else "pump", 0.0, 1.0 if e.full else 0.85 + 0.06 * e.level)
		"needle_ready":
			_hear("needle_ready", 0.0, 1.3 if e.full else 1.0)
		"armor":
			# A dull thud: nothing gives.
			_hear("shield_hit", clampf(e.damage * 0.3 - 4.0, -4.0, 0.0), 0.72)
			_hear("hit_light", -3.0, 0.8)
		"needle_stuck", "bullet_stuck":
			_hear("tick", -6.0)
		"pill_bounce":
			_hear("pill_bounce", -2.0, 1.0 + 0.05 * (int(absf(e.x)) % 4))
		"pill_gone":
			_hear("pill_gone")
		"mash_lift":
			_hear("air_jump", -2.0, 1.25)
		"graze":
			_hear("hit_light", -7.0, 1.3)
		"rush":
			_hear("burst" if main.world.fighters[e.fighter].move.get("rush", {}).has("aim_clip") else "gale")
		"leap":
			_hear({"eagle": "wing", "steam": "jump", "fist": "air_jump"}.get(main.world.fighters[e.fighter].move.get("effect", ""), "leap"))
		"vanish_out", "quit":
			_hear("vanish")
		"vanish_in":
			_hear("appear")
		"bounce":
			_hear("knockdown", -2.0, 1.2)
		"grab", "escape", "tech", "shield_break", "counter", "shot", "reflect", "quake", "ko", "count", "go", "game", "revive":
			_hear(e.type)


func _hear_hit(e: Dictionary) -> void:
	var by = main.world.fighters[e.attacker] if e.attacker < main.world.fighters.size() else null
	var sword: bool = by != null and by.character.has("blade") and not e.move.ends_with("throw")
	if e.electric:
		_hear("hit_electric")
	var weapon: Dictionary = by.character.moves.get(e.move, {}).get("weapon", {}) if by != null else {}
	if not weapon.is_empty():
		# Where the thing itself did not meet them, it was still as heavy.
		_hear(WEAPONS[weapon.is], clampf(e.damage * 0.3 - 5.0, -4.0, 1.0))
	elif sword:
		_hear("hit_tip" if e.sweet else "hit_slash", clampf(e.damage * 0.35 - 4.0, -4.0, 1.5))
	else:
		_hear("hit_light" if e.damage < 7.0 else "hit_medium" if e.damage < 13.0 else "hit_heavy", 0.0, 1.12 - minf(e.damage, 24.0) * 0.008)
	if e.doomed:
		_hear("hit_final")


func _listen_to(f) -> void:
	var fresh: bool = _seen.get(f.index, -1) != f.state_count
	_seen[f.index] = f.state_count
	if fresh:
		_walked[f.index] = 0.0
		if FEET.has(f.state):
			var sound: String = FEET[f.state]
			_hear("land_heavy" if sound == "land" and f.weight() > 100.0 else sound)
	if f.state in ["run", "carry_walk"] and f.grounded:
		_walked[f.index] = _walked.get(f.index, 0.0) + absf(f.vx)
		if _walked[f.index] >= STEP_LENGTH:
			_walked[f.index] -= STEP_LENGTH
			_hear("step", 2.0 if f.weight() > 100.0 else 0.0, 0.85 if f.weight() > 100.0 else 1.0)
	if f.charge == 1:
		_hear("charge")
	if not f.move.is_empty() and f.hitlag == 0:
		_hear_swing(f, fresh)


## An attack is heard a moment before it can hit. Its data can name the sounds itself: "sounds": [[frame, name, how much louder], ...]
func _hear_swing(f, fresh: bool) -> void:
	if f.move.has("sounds"):
		for s in f.move.sounds:
			if f.state_frame == s[0]:
				_hear(s[1], s[2] if s.size() > 2 else 0.0)
		return
	if f.move_id == "shine" and fresh:
		_hear("shine")
		return
	if f.move.has("needles") and f.special.to_throw() > 0 and f.state_frame >= f.move.needles.throw_frame and (f.state_frame - f.move.needles.throw_frame) % f.move.needles.every_frames == 0:
		_hear("needle")
	if f.move.has("chain") and f.state_frame % 26 == 9:
		_hear("chain")
	if f.move.has("rush") and f.state_frame == 6:
		_hear("wind_up")
	var before := -99
	for box in f.move.get("hitboxes", []):
		var at: int = maxi(box.active[0] - 2, 1)
		if at == f.state_frame and at - before > 3 and not box.has("link") and not f.move.has("rush"):
			var heavy: bool = f.move.has("charge_frame") or box.damage >= 14.0
			_hear("swing_sword" if f.character.has("blade") else "swing_heavy" if heavy else "swing_light", 0.0, 0.88 if heavy else 1.0)
			break
	if f.move.has("throw") and f.state_frame == maxi(f.move.throw.frame - 5, 1):
		_hear("swing_heavy")
