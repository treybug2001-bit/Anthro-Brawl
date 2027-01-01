extends Node
## Plays the sounds. It listens to the events of each simulation frame, and to what the fighters have started
## doing. Decoration only. The files are made by art/sound/make_sounds.gd, those of unarmed blows by art/sound/make_hits.py, and
## those of knockouts by art/sound/make_kos.py, the people round a ring by art/sound/make_crowd.py,
## and a lion and his whip by art/sound/make_beast.py.

const Music := preload("res://view/music.gd")
const Voices := preload("res://view/voices.gd")
const Knockout := preload("res://view/knockout.gd")

const VOICES := 24
## Every sound wanders a little in pitch, so that ten jabs do not sound like one. The menus and the count stay true, and so
## does the bell of a last stock, as it is in tune with the end of a match.
const WANDER := 0.06
## Some have several takes, as in hit_light_1.wav and hit_light_2.wav. The same one never comes twice in a row, and as
## no two are alike, they wander less.
const WANDER_TAKES := 0.03
## Swings stay behind the blows. In decibels.
const LOUDER := {"swing_light": -5.0, "swing_heavy": -4.5, "swing_sword": -3.0}
## The ring of a sweetspot, on top of the blow.
const RING := -6.0
## The boom when somebody is sent flying: this loud for the weakest launch, louder with every point of knockback, up to the most.
const BOOM := [-9.0, 0.055, -4.0]
const STEADY := ["target_bell", "count", "go", "game", "revive", "ko_last", "menu_move", "menu_ok", "menu_back", "menu_pick", "ring_bell"]
## The bells of the targets, in semitones over the first.
const SCALE := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
const STEP_LENGTH := 19.0
const FEET := {"jump": "jump", "air_jump": "air_jump", "landing": "land", "landing_special": "land", "landing_attack": "land", "knockdown": "knockdown", "dash": "dash", "carry_jump": "jump", "carry_land": "land",
	"shield_on": "shield_on", "ledge_catch": "grab", "skid": "dash", "roll_forward": "dash", "roll_back": "dash"}

## A blow with one of these sounds like what it is.
const WEAPONS := {"bat": "hit_bat", "chair": "hit_chair", "hammer": "hit_hammer"}

## By size, as in knockout.gd.
const KNOCKOUTS := ["ko", "ko_hard", "ko_last"]
## Where people watch, they gasp at a launch that could be the end. Not again for this many frames.
const GASP_REST := 150

var main
## What comes out of the fighters themselves.
var voices = Voices.new()
## {sound: all its takes}
var _streams := {}
var _last_take := {}
var _voices: Array = []
var _next := 0
## What each fighter was doing on the last frame.
var _seen := {}
var _walked := {}
## Who is about to be sent flying once the freeze ends, and how loud that will be: {fighter: decibels}
var _takeoffs := {}
## {sound: frame it was last played}, so the same one never doubles up on a frame.
var _last := {}
## Everything played, for the tests.
var played: Array = []


func _ready() -> void:
	Music.bus(Music.SOUNDS_BUS)
	for file in ResourceLoader.list_directory("res://sounds"):
		if file.ends_with(".wav"):
			var parts: PackedStringArray = file.get_basename().rsplit("_", true, 1)
			var sound: String = parts[0] if parts.size() == 2 and parts[1].is_valid_int() else file.get_basename()
			_streams.get_or_add(sound, []).append(load("res://sounds/" + file))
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
	var takes: Array = _streams[sound]
	if takes.size() > 1:
		_last_take[sound] = (_last_take.get(sound, 0) + randi_range(1, takes.size() - 1)) % takes.size()
	voice.stream = takes[_last_take.get(sound, 0)]
	voice.volume_db = loud + LOUDER.get(sound, 0.0)
	var wander := 0.0 if sound in STEADY else WANDER_TAKES if takes.size() > 1 else WANDER
	voice.pitch_scale = pitch * randf_range(1.0 - wander, 1.0 + wander)
	voice.play()


## Once per simulation frame at most.
func _hear(sound: String, loud := 0.0, pitch := 1.0) -> void:
	if _notes != null:
		if not _notes.any(func(n): return n[0] == sound):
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
	return [_seen.duplicate(), _walked.duplicate(), voices.memory(), _takeoffs.duplicate()]


func remember(kept: Array) -> void:
	_seen = kept[0].duplicate()
	_walked = kept[1].duplicate()
	voices.remember(kept[2])
	_takeoffs = kept[3].duplicate()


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
		"armor" when e.has("way"):
			_hear("hit_light" if e.damage < 7.0 else "hit_medium" if e.damage < 13.0 else "hit_heavy")
			if e.sweet:
				_hear("hit_sweet", RING)
		"staggered":
			_hear("shield_break")
			_hear("lion_growl", 2.0)
		"rage":
			_hear("lion_growl", 3.0, 0.9)
		"armor":
			# A dull thud: nothing gives.
			_hear("shield_hit", clampf(e.damage * 0.3 - 4.0, -4.0, 0.0), 0.72)
			_hear("hit_light", -7.0, 0.75)
		"needle_stuck", "bullet_stuck":
			_hear("tick", -6.0)
		"pill_bounce":
			_hear("pill_bounce", -2.0, 1.0 + 0.05 * (int(absf(e.x)) % 4))
		"pill_gone":
			_hear("pill_gone")
		"mash_lift":
			_hear("air_jump", -2.0, 1.25)
		"graze":
			_hear("hit_light", -10.0, 1.2)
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
		"grab", "escape", "tech", "shield_break", "counter", "shot", "reflect", "quake", "count", "go", "game", "revive":
			_hear(e.type)
		"target":
			_hear("target_break")
			# Every one a step higher than the one before.
			_hear("target_bell", -3.0, pow(2.0, SCALE[clampi(main.world.targets.broken.size() - e.left - 1, 0, SCALE.size() - 1)] / 12.0))
		"ko":
			_hear(KNOCKOUTS[Knockout.size_of(e, main.world.blast)])
	if main.world.data.stage.get("look", {}).has("audience"):
		_hear_people(e)


## The hall takes part: a bell where the fight begins and ends, a roar for a knockout.
func _hear_people(e: Dictionary) -> void:
	if main.world.targets:
		# Nobody is beaten on a course. They hold their breath when he falls.
		if e.type in ["ko", "game"]:
			_hear("crowd_gasp" if e.type == "ko" else "crowd_cheer")
	elif e.type in ["go", "game"]:
		_hear("ring_bell", -2.0)
	elif e.type in ["ko", "staggered"]:
		_hear("crowd_cheer")
	elif e.type == "hit" and e.tumble and e.lethal and absi(main.world.frame - _last.get("crowd_gasp", -GASP_REST)) >= GASP_REST:
		_hear("crowd_gasp")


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
		_hear("hit_light" if e.damage < 7.0 else "hit_medium" if e.damage < 13.0 else "hit_heavy")
		if e.sweet:
			_hear("hit_sweet", RING)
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
	_hear_takeoff(f, fresh)
	if f.state in ["run", "carry_walk"] and f.grounded:
		_walked[f.index] = _walked.get(f.index, 0.0) + absf(f.vx)
		if _walked[f.index] >= STEP_LENGTH:
			_walked[f.index] -= STEP_LENGTH
			_hear("step", 2.0 if f.weight() > 100.0 else 0.0, 0.85 if f.weight() > 100.0 else 1.0)
	if f.charge == 1:
		_hear("charge")
	if not f.move.is_empty() and f.hitlag == 0:
		_hear_swing(f, fresh)


## The blow itself is heard on contact. When the freeze ends and he flies off, it booms, whatever it was that hit him.
## Where there is no saving him, the last hit booms enough by itself.
func _hear_takeoff(f, fresh: bool) -> void:
	if fresh or f.state != "launched":
		_takeoffs.erase(f.index)
	if f.state != "launched":
		return
	if fresh and not f.pending_launch.is_empty() and not f.is_doomed():
		_takeoffs[f.index] = minf(BOOM[0] + (f.pending_launch.knockback - f.c.tumble_knockback) * BOOM[1], BOOM[2])
	elif f.pending_launch.is_empty() and _takeoffs.has(f.index):
		_hear("hit_launch", _takeoffs[f.index])
		_takeoffs.erase(f.index)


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
