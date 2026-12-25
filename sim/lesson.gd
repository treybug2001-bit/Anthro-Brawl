extends RefCounted
## A lesson: one thing to do after the other, with a dummy to practise on. It puts both fighters on their marks, watches
## the player, counts what went right and says what went wrong. It can also play every step itself, to show how it goes.
##
## It holds pads and reads the world like a computer player does, so no rule of the game is different in here.
## Every word and number is in data/lessons.json:
##   steps    in order. A list, or one list for each fighter
##   say      what to do, with icons as in view/prompts.gd. say_keys is for the keyboard, if that is not the same
##   why      a line under it
##   start    where the player begins: {x, y, face}, "ledge", or "air" with so many "jumps" left. A list takes turns.
##            Without it, or with "carry", he goes on from where he is
##   dummy    where it stands and what it does. "does" are the options of the training panel
##   goal     what counts: "type" is one of the _watch functions below. times is how often
##   reset    both go back to their marks after each try
##   misses   what to say when something else happens, by its reason
##   show     how it is done: [[frames, what is held], ...], for all fighters or for each one
## A value that differs between fighters can be written as {"all": ..., "flak": ...}.

const Pad := preload("res://sim/pad.gd")
const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")

const WAYS := {"left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, 1), "down": Vector2(0, -1)}
const BUTTONS := {"attack": Pad.ATTACK, "special": Pad.SPECIAL, "jump": Pad.JUMP_X, "shield": Pad.SHIELD_L, "grab": Pad.GRAB}
const KINDS := {"jab": "jab", "ftilt": "tilt", "utilt": "tilt", "dtilt": "tilt", "fsmash": "smash", "usmash": "smash", "dsmash": "smash",
	"nair": "aerial", "fair": "aerial", "bair": "aerial", "uair": "aerial", "dair": "aerial", "dash_attack": "dash"}
## The dummy when nothing else is said.
const IDLE := {"percent": 0.0, "weight": 0.0, "reset": true, "reset_frames": 45, "meteor_cancel": false, "di": "none", "sdi": "none", "crouch": false,
	"attack": "none", "player_percent": 0.0, "shield": "none", "shield_hp": 60.0, "mash": false, "tech": "none", "getup": "stand", "place": "stage"}
## So close to a light counts as there, sideways and up.
const NEAR := Vector2(8.0, 9.0)
## The dummy walks back to its mark if it is further off than this. After so many frames on a ledge it is put back.
const ASTRAY := 5.0
const HANGS := 45
## Showing a step: how long the picture stands still first, and how long it goes on after the last press.
const SHOW_HOLD := 26
const SHOW_TAIL := 50
## After a blocked hit, a grab within so many frames came out of the shield.
const OUT_OF_SHIELD := 40

var world
var book: Dictionary
var id: String
var at := 0
## How often the step has been done.
var count := 0
## "try", "ready" (nothing moves until the player does), "again" (a moment before both go back to their marks),
## "well" (a moment before the next step), "show", or "over".
var phase := "try"
var age := 0
## The last thing said about how it went.
var note := ""
var note_is_good := false
var note_age := 999
## A step was left out, so the lesson does not count as learned.
var skipped := false

var _hold := 0
## Whatever was held when things stopped has been let go.
var _calm := false
var _count_before := 0
var _home := Vector2.ZERO
var _home_percent := 0.0
var _astray := 0
var _cpu = null
var _why := ""

# What the watchers remember since the marks were taken.
var _seen := 0
var _state := ""
var _move := ""
var _use := 0
var _used := -1
var _different: Array = []
var _was_falling := false
var _hopping := false
var _aerial := false
var _hop_done := false
var _told := false
var _since_block := 999
var _in_danger := false
var _chain: Array = []


func _init(w, everything: Dictionary, which: String) -> void:
	world = w
	book = everything
	id = which
	_begin_step()


# --- Reading the file ---

## A step that needs a move he does not have is left out: {"needs": "uspecial"}.
func steps() -> Array:
	var moves: Dictionary = world.fighters[0].character.moves
	return _mine(book.lessons[id].steps).filter(func(s): return not s.has("needs") or moves.has(s.needs))


func step() -> Dictionary:
	return steps()[at]


func times() -> int:
	return step().goal.spots.size() if step().goal.has("spots") else int(step().get("times", 1))


func has_partner() -> bool:
	return book.lessons[id].get("dummy", true)


## The stage a lesson takes place on.
static func stage_of(everything: Dictionary, which: String) -> String:
	return everything.lessons[which].get("stage", everything.stage)


## The value for this fighter, where they differ.
func _mine(v) -> Variant:
	var me: String = world.fighters[0].character.id
	if v is Dictionary and (v.has(me) or v.has("all")):
		return v.get(me, v.get("all"))
	return v


## Taken from an earlier step if this one just goes on from there.
func _mark(key: String) -> Dictionary:
	for i in range(at, -1, -1):
		if steps()[i].has(key):
			var m = _mine(steps()[i][key])
			return m if m is Dictionary else m[count % m.size()]
	return {}


# --- From step to step ---

func _begin_step() -> void:
	count = 0
	_set_up(false)


## Takes the marks. Without force, a step that goes on from the one before leaves everybody where he is.
func _set_up(force := true) -> void:
	phase = "try"
	age = 0
	_forget()
	var s := step()
	var moves_on: bool = not s.has("start") or s.get("carry", false)
	if has_partner() and not s.has("match"):
		var d := _mark("dummy")
		_home = Vector2(_mine(d.x), 0.0)
		_home_percent = float(_mine(d.get("percent", 0)))
		world.training = IDLE.duplicate()
		world.training.merge({"percent": _home_percent, "player_percent": float(_mine(_mark("start").get("percent", 0)))}, true)
		world.training.merge(d.get("does", {}), true)
	if s.has("match"):
		_set_up_match(s.match)
		return
	if moves_on and not force:
		return
	world.projectiles.list.clear()
	world.report = {}
	_place(world.fighters[0], _mark("start"))
	if has_partner():
		_send_home()
	if _mark("start").get("air", false):
		phase = "ready"
		_calm = false
	_forget()


func _set_up_match(how: Dictionary) -> void:
	world.training = {}
	world.projectiles.list.clear()
	world.report = {}
	var foe = world.fighters[1]
	Cpu.learn(world.data, foe.character)
	_cpu = Cpu.new(1, int(how.level), randi())
	world.versus = Versus.new(world, {"stocks": how.stocks, "minutes": 0, "tie": "percent", "start_percent": 0, "launch_rate": 1.0})


func _place(f, m: Dictionary) -> void:
	f.respawn()
	if m.has("ledge"):
		f.put_on_ledge(int(m.ledge))
	else:
		f.x = _mine(m.x)
		f.y = _mine(m.get("y", 0))
		f.facing = int(m.get("face", 1))
		if m.get("air", false):
			f.jumps_used = int(f.a.max_jumps) - int(m.get("jumps", 0))
		else:
			f._stand_on(maxi(world.surfaces.find_custom(func(s): return s.y == f.y and f.x >= s.left and f.x <= s.right), 0))
			f._set_state("wait", 0)
	f.prev_x = f.x
	f.prev_y = f.y
	f.percent = float(_mine(m.get("percent", 0)))
	f.update_shapes()
	world.events.append({"type": "vanish_in", "x": f.x, "y": f.y + f.a.ecb_height * 0.5})


func _send_home() -> void:
	var toward: int = 1 if world.fighters[0].x >= _home.x else -1
	_place(world.fighters[1], {"x": _home.x, "face": toward, "percent": _home_percent})
	_astray = 0


func _next() -> void:
	if at + 1 >= steps().size():
		phase = "over"
		age = 0
		return
	at += 1
	_begin_step()


## On to the next step without having done this one.
func skip() -> void:
	skipped = true
	note_age = 999
	_next()


## From the marks again. What has been counted stays.
func restart() -> void:
	note_age = 999
	_set_up()


func _say(text: String, good: bool) -> void:
	note = text
	note_is_good = good
	note_age = 0


# --- Every frame ---

## Does nothing move right now? Asked before each frame. In the air it waits for the player to be ready, and before
## something is shown there is a moment to look.
func is_waiting(pad) -> bool:
	if phase == "show" and _hold > 0:
		_hold -= 1
		return true
	if phase != "ready":
		return false
	if _is_quiet(pad):
		_calm = true
	elif _calm:
		phase = "try"
		return false
	return true


static func _is_quiet(pad) -> bool:
	return pad.buttons == 0 and maxi(absi(pad.sx), absi(pad.sy)) < 24 and maxi(absi(pad.cx), absi(pad.cy)) < 24


## Before anything moves: who holds what. The player's own pad comes in.
func begin_frame(pad) -> Array:
	if phase == "show":
		# Any press ends it.
		if _is_quiet(pad):
			_calm = true
		elif _calm:
			_end_show()
	var out := [_shown_pad() if phase == "show" else pad if phase != "over" else Pad.new()]
	if world.fighters.size() > 1:
		out.append(_cpu.think(world) if world.versus else _partner_pad())
	return out


## After everything has moved and hit.
func end_frame() -> void:
	age += 1
	note_age = mini(note_age + 1, 999)
	_take_notes()
	match phase:
		"try", "show":
			_judge()
		"again":
			if age >= int(book.again_frames):
				_set_up()
		"well":
			if age >= int(book.well_frames):
				_next()
	if phase == "show" and age >= _length() + SHOW_TAIL:
		_end_show()
	if world.versus == null and phase != "over":
		_look_after_partner()
		for e in world.events:
			if e.type == "ko" and e.victim == 0 and phase in ["try", "well", "again"]:
				_fallen()
				break


## The player is out. In a real match the match takes care of it.
func _fallen() -> void:
	if phase == "try":
		_say(_miss_text("fell"), false)
	elif phase == "well":
		# It was done already, and falling afterwards takes nothing back. The next step may have no marks of its own.
		_next()
		if phase == "over":
			return
	_set_up()


func _judge() -> void:
	_why = ""
	var g: Dictionary = step().goal
	var out: int = call("_watch_" + g.type, g)
	if out > 0:
		count = mini(count + 1, times())
		if phase == "show":
			return
		_say(book.praise[(at + count) % book.praise.size()], true)
		if count >= times():
			phase = "well"
			age = 0
		elif step().get("reset", false):
			phase = "again"
			age = 0
	elif _why != "" and phase == "try":
		var text := _miss_text(_why)
		if text != "":
			_say(text, false)
		if step().get("reset", false):
			phase = "again"
			age = 0


func _miss_text(why: String) -> String:
	return step().get("misses", {}).get(why, book.misses.get(why, ""))


## Not what was asked for. The reason picks the words.
func _miss(why: String) -> int:
	_why = why
	return 0


# --- The dummy ---

## Goes back to its mark and turns to the player, whenever its options leave it alone.
func _partner_pad():
	var d = world.fighters[1]
	if not d.grounded or not d.free:
		return Pad.new()
	if world.surfaces[d.surface].platform:
		return Pad.make(0, -1)
	var off: float = _home.x - d.x
	if absf(off) > ASTRAY or d.state == "walk" and absf(off) > 1.0:
		return Pad.make(0.55 * signf(off), 0)
	var toward: int = 1 if world.fighters[0].x >= d.x else -1
	if d.facing != toward and d.state in ["wait", "turn"] and absf(world.fighters[0].x - d.x) > 3.0:
		return Pad.make(0.4 * toward, 0)
	return Pad.new()


func _look_after_partner() -> void:
	if world.fighters.size() < 2:
		return
	_astray = _astray + 1 if world.fighters[1].ledge >= 0 else 0
	if _astray > HANGS or world.events.any(func(e): return e.type == "ko" and e.victim == 1):
		_send_home()


# --- Showing how it is done ---

func can_show() -> bool:
	return step().has("show")


func show() -> void:
	if not can_show() or phase in ["over", "show", "well"]:
		return
	_count_before = count
	# Always from the first mark, as that is where it was recorded.
	count = 0
	_set_up()
	phase = "show"
	_hold = SHOW_HOLD
	_calm = false
	note_age = 999


func _end_show() -> void:
	count = _count_before
	_set_up()
	_say(book.your_turn, true)


func _script() -> Array:
	return _mine(step().show)


func _length() -> int:
	var out := 0
	for part in _script():
		out += int(part[0])
	return out


## What is held on this frame while a step is shown: [names]. "gently" stands for half a push.
func held() -> Array:
	if phase != "show" or _hold > 0:
		return []
	var left := age
	for part in _script():
		left -= int(part[0])
		if left < 0:
			return part.slice(1)
	return []


func _shown_pad():
	var way := Vector2.ZERO
	var buttons := 0
	var now := held()
	for name in now:
		way += WAYS.get(name, Vector2.ZERO)
		buttons |= BUTTONS.get(name, 0)
	return Pad.make(way.x, way.y, buttons) if not "gently" in now else Pad.make(way.x * 0.55, way.y * 0.6, buttons)


# --- What counts ---

func _forget() -> void:
	var f = world.fighters[0]
	_seen = f.state_count
	_state = ""
	_move = ""
	_used = _use
	if count == 0:
		_different.clear()
	_was_falling = f.fast_falling
	_hopping = false
	_aerial = false
	_hop_done = false
	_told = false
	_since_block = 999
	_in_danger = false
	_chain.clear()


## What the player has just begun, for all watchers.
func _take_notes() -> void:
	var f = world.fighters[0]
	_state = ""
	_move = ""
	_since_block = mini(_since_block + 1, 999)
	if f.state_count != _seen:
		_seen = f.state_count
		_state = f.state
		if f.move_id != "":
			_move = f.move_id
			_use += 1
		if f.state == "jumpsquat":
			_hopping = true
			_hop_done = false
			_aerial = false
		elif f.state == "air_attack":
			_aerial = true
		elif f.grounded:
			_hopping = false


func _hits() -> Array:
	return world.events.filter(func(e): return e.type == "hit" and e.attacker == 0 and e.victim == 1)


## A new one each time, where that is asked for.
func _is_new(what: String, g: Dictionary) -> bool:
	if g.get("different", false):
		if what in _different:
			return false
		_different.append(what)
	return true


## Lights to go to, one after the other. With "run" only on the run.
func _watch_reach(g: Dictionary) -> int:
	var f = world.fighters[0]
	var spot: Array = g.spots[mini(count, g.spots.size() - 1)]
	if count >= g.spots.size() or not f.grounded or absf(f.x - spot[0]) > NEAR.x or absf(f.y - spot[1]) > NEAR.y:
		_told = false
		return 0
	if g.get("run", false) and not f.state in ["dash", "run", "skid", "skid_turn"]:
		if _told:
			return 0
		_told = true
		return _miss("walk")
	return 1


func _watch_enter(g: Dictionary) -> int:
	return int(_state in g.states and _is_new(_state, g))


func _watch_fast_fall(_g: Dictionary) -> int:
	var now: bool = world.fighters[0].fast_falling
	var fresh := now and not _was_falling
	_was_falling = now
	return int(fresh)


## A short hop is certain once the jump button is up in time. With "aerial" it also needs an attack on the way.
func _watch_hop(g: Dictionary) -> int:
	var f = world.fighters[0]
	if not _hopping or _hop_done or f.grounded or f.hop_undecided:
		return 0
	if not f.short_hop:
		_hop_done = true
		return _miss("full")
	if g.get("aerial", false) and not _aerial:
		return 0
	_hop_done = true
	return 1


## A hit with one of these. Each attack counts once, however often it hits. "hop": out of a short hop.
func _watch_hit(g: Dictionary) -> int:
	for e in _hits():
		if _used == _use:
			continue
		_used = _use
		if not e.move in g.moves:
			return _miss(KINDS.get(e.move, "other"))
		if g.get("hop", false) and not (_hopping and world.fighters[0].short_hop):
			return _miss("full")
		return int(_is_new(e.move, g))
	return 0


## One of these, whether it hits or not.
func _watch_use(g: Dictionary) -> int:
	return int(_move in g.moves and _is_new(_move, g))


func _watch_percent(g: Dictionary) -> int:
	return int(world.fighters[1].percent >= g.percent)


func _watch_ko(_g: Dictionary) -> int:
	return int(world.events.any(func(e): return e.type == "ko" and e.victim == 1))


## Back on the stage, or safe on its edge.
func _watch_back(_g: Dictionary) -> int:
	var f = world.fighters[0]
	return int(f.ledge >= 0 or f.grounded)


func _watch_block(_g: Dictionary) -> int:
	for e in world.events:
		if e.type == "shield" and e.victim == 0:
			return 1
		if e.type == "hit" and e.victim == 0:
			return _miss("hit")
	return 0


## "from_shield": the grab came right after a blocked hit.
func _watch_throw(g: Dictionary) -> int:
	for e in world.events:
		if e.type == "shield" and e.victim == 0:
			_since_block = 0
		elif e.type == "hit" and e.victim == 0:
			return _miss("hit")
		elif e.type == "shield" and e.victim == 1:
			return _miss("shield")
	if _state == "catch":
		if g.get("from_shield", false):
			return 1 if _since_block <= OUT_OF_SHIELD else _miss("early")
	if g.get("from_shield", false):
		return 0
	return int(_hits().any(func(e): return e.move.ends_with("throw")))


## Hit by something that would have been the end, and still there when the flight is over.
func _watch_survive(_g: Dictionary) -> int:
	var f = world.fighters[0]
	for e in world.events:
		if e.type == "ko" and e.victim == 0:
			# The hitstun is over then as well, but that is not what is meant.
			_in_danger = false
			return 0
		if e.type == "hit" and e.victim == 0:
			_in_danger = e.lethal
			return 0
	if not _in_danger and _state in ["jumpsquat", "dash"]:
		# Held too soon, the same keys jump or run.
		return _miss("early")
	return int(_in_danger and f.hitlag == 0 and f.hitstun == 0)


## Does this hit call for slow motion, so that there is time to do something about it?
func is_slow(e: Dictionary) -> bool:
	return step().goal.type == "survive" and e.victim == 0 and e.lethal


func _watch_tech(_g: Dictionary) -> int:
	if _state in ["tech", "tech_forward", "tech_back", "wall_tech", "wall_tech_jump", "ceiling_tech"]:
		return 1
	if _state == "knockdown":
		var before: int = world.fighters[0].tech_note.get("before", -1)
		return _miss("early" if before >= 0 or world.fighters[0].tech_note.get("locked", false) else "late")
	return 0


## These hits one after the other, each before the dummy can do anything about it.
func _watch_combo(g: Dictionary) -> int:
	for e in _hits():
		if _used == _use:
			continue
		_used = _use
		var linked: bool = _chain.is_empty() or world.report.get("combo", false)
		if e.move == g.moves[_chain.size()] and linked:
			_chain.append(e.move)
			if _chain.size() == g.moves.size():
				_chain.clear()
				return 1
			return 0
		var why := "late" if not linked else "order"
		_chain.clear()
		return _miss(why)
	if not _chain.is_empty() and world.fighters[1].frames_free > 12 and world.fighters[0].hitboxes.is_empty():
		_chain.clear()
		return _miss("late")
	return 0


func _watch_win(_g: Dictionary) -> int:
	if world.versus.phase != "over" or world.versus.age < int(book.well_frames):
		return 0
	return 1 if world.versus.winner == 0 else _miss("lost")
