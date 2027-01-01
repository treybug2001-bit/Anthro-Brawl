extends RefCounted
## One match, written down: how it began, and what everybody pressed on every frame. The simulation always makes the
## same match out of that, so nothing else is needed to see it again. It knows nothing of files, menus or pictures: those
## who write and read it are view/replays.gd and view/playback.gd.
##
## head says how it began and how it ended:
##   version, print                        the game it was made with, and a fingerprint of the numbers it was played with
##   when                                  the moment it began, in seconds since 1970
##   stage, rules, fighters, colors        as in view/main.gd
##   names                                 what everybody was called on screen
##   teams                                 which team everybody was on, or [] if there were none. Files from before 1.5 have none
##   habits                                each one's options that change what a press does
##   numbers                               shared numbers that were tried out in the value editor and are not in the files
##   me                                    online which side was ours, or -1
##   check_every                           how many frames lie between two fingerprints
##   frames                                how many there are
##   kos                                   [[frame, victim], ...]
##   played, winner                        frames of play, and who has won or -1 if it was never finished
##   kept                                  never to be cleared away by itself
##
## As bytes: MARK, the size of the head, the head, the size of the rest, its fingerprint, and the rest, packed. So the
## head can be read alone, for a list.

const Pad := preload("res://sim/pad.gd")

const MARK := "ABR1"
const MOST_HEAD := 1 << 20
const MOST_IN_LINE := 200
## An hour. Whatever comes after it is not written down.
const MOST_FRAMES := 60 * 60 * 60
const MOST_REST := MOST_FRAMES * 4 * 5 + (1 << 22)

var head := {}
## What happened to the match other than presses, each before this frame: [frame, "habits", {option: value}] when somebody
## changed the options in the middle of it, and [frame, "called"] when it was ended early.
var changes: Array = []
## The fingerprint of the match after every check_every frames. 0 is not known.
var checks: Array = []
## For each player five columns, a byte for each frame: stick x and y, right stick x and y, buttons. In columns it packs
## to a tenth of the size.
var _rows: Array = []

var frames: int:
	get:
		return _rows[0][0].size() if _rows else 0


func begin(how_many: int) -> void:
	for i in how_many:
		_rows.append(range(5).map(func(_k): return PackedByteArray()))


# --- Writing it down ---

## What everybody did on the next frame.
func add(pads: Array) -> void:
	if frames >= MOST_FRAMES:
		return
	for i in _rows.size():
		var p = pads[i]
		var r: Array = _rows[i]
		r[0].append(p.sx + 128)
		r[1].append(p.sy + 128)
		r[2].append(p.cx + 128)
		r[3].append(p.cy + 128)
		r[4].append(p.buttons & 255)


## The fingerprint after this frame. Those left out before it are not known.
func add_check(frame: int, print_: int) -> void:
	var at: int = frame / head.check_every - 1
	while checks.size() < at:
		checks.append(0)
	if checks.size() == at:
		checks.append(print_)


# --- Playing it again ---

func pads_at(frame: int) -> Array:
	return _rows.map(func(r):
		var p = Pad.new()
		if frame >= 1 and frame <= r[0].size():
			p.sx = clampi(r[0][frame - 1] - 128, -80, 80)
			p.sy = clampi(r[1][frame - 1] - 128, -80, 80)
			p.cx = clampi(r[2][frame - 1] - 128, -80, 80)
			p.cy = clampi(r[3][frame - 1] - 128, -80, 80)
			p.buttons = r[4][frame - 1]
		return p)


## What has to happen before this frame is played.
func prepare(world, frame: int) -> void:
	for c in changes:
		if c[0] == frame:
			if c[1] == "called":
				world.versus.called = true
			else:
				_change_habits(world, c[2])


## Everybody's options as they were after this frame, wherever the match has been before.
func set_habits(world, frame: int) -> void:
	for f in world.fighters:
		f.habits = head.habits[f.index].duplicate()
	for c in changes:
		if c[0] <= frame and c[1] == "habits":
			_change_habits(world, c[2])


## Options can only change in the middle of a match at one computer, and there they are the same for all.
func _change_habits(world, to: Dictionary) -> void:
	for f in world.fighters:
		f.habits = to.duplicate()


## Is this still the match that was written down?
func agrees(world) -> bool:
	if world.frame % int(head.check_every) != 0:
		return true
	var at: int = world.frame / head.check_every - 1
	return at < 0 or at >= checks.size() or checks[at] == 0 or checks[at] == world.state_hash()


# --- As bytes ---

func to_bytes() -> PackedByteArray:
	var presses := PackedByteArray()
	for r in _rows:
		for column in r:
			presses.append_array(column)
	var rest := var_to_bytes([changes, checks, presses])
	var packed := rest.compress(FileAccess.COMPRESSION_ZSTD)
	var out := _head_bytes(head)
	var sizes := PackedByteArray()
	sizes.resize(8)
	sizes.encode_u32(0, rest.size())
	sizes.encode_u32(4, hash(packed))
	out.append_array(sizes)
	out.append_array(packed)
	return out


static func _head_bytes(h: Dictionary) -> PackedByteArray:
	var b := var_to_bytes(h)
	var out := MARK.to_ascii_buffer()
	out.resize(8)
	out.encode_u32(4, b.size())
	out.append_array(b)
	return out


## How long the head is, seen from the first eight bytes, or -1 if this is no replay.
static func head_size(start: PackedByteArray) -> int:
	if start.size() < 8 or start.slice(0, 4).get_string_from_ascii() != MARK or start.decode_u32(4) > MOST_HEAD:
		return -1
	return start.decode_u32(4)


## The head from its bytes, or {} if it makes no sense. Such a file may come from anybody.
static func read_head(b: PackedByteArray) -> Dictionary:
	var h: Variant = bytes_to_var(b) if b.size() >= 8 and b.decode_u32(0) == TYPE_DICTIONARY else null
	return h if h is Dictionary and _is_fair(h) else {}


## The same replay under another head.
static func with_head(b: PackedByteArray, h: Dictionary) -> PackedByteArray:
	var out := _head_bytes(h)
	out.append_array(b.slice(8 + head_size(b)))
	return out


## The whole of it, or null if anything is wrong with it.
static func from_bytes(b: PackedByteArray):
	var size := head_size(b)
	if size < 0 or b.size() < size + 17:
		return null
	var out = new()
	out.head = read_head(b.slice(8, 8 + size))
	var packed := b.slice(size + 16)
	var whole := b.decode_u32(size + 8)
	if out.head.is_empty() or whole > MOST_REST or b.decode_u32(size + 12) != hash(packed):
		return null
	var unpacked := packed.decompress(whole, FileAccess.COMPRESSION_ZSTD)
	var rest: Variant = bytes_to_var(unpacked) if unpacked.size() == whole and whole >= 8 else null
	if not rest is Array or rest.size() != 3 or not rest[0] is Array or not rest[1] is Array or not rest[2] is PackedByteArray:
		return null
	var many: int = out.head.fighters.size()
	if rest[2].size() != many * 5 * out.head.frames or not rest[0].all(_is_change) or not rest[1].all(func(n): return n is int):
		return null
	out.changes = rest[0]
	out.checks = rest[1]
	for i in many:
		out._rows.append(range(5).map(func(k): return rest[2].slice((i * 5 + k) * out.head.frames, (i * 5 + k + 1) * out.head.frames)))
	return out


static func _is_change(c: Variant) -> bool:
	return c is Array and c.size() >= 2 and c[0] is int and (c[1] is String and c[1] == "called" or c.size() == 3 and c[1] is String and c[1] == "habits" and _are_habits(c[2]))


static func _are_habits(h: Variant) -> bool:
	return h is Dictionary and h.get("tap_jump") is bool and is_number(h.get("input_buffer_frames"))


static func is_number(v: Variant) -> bool:
	return v is int or v is float and is_finite(v)


## What one fighter has for himself in an uneven match.
static func _is_own(o: Variant) -> bool:
	return o is Dictionary and o.keys().all(func(key): return key in ["stocks", "percent", "launch", "health", "line"] and (_is_line(o[key]) if key == "line" else is_number(o[key]) and o[key] >= 0 and o[key] < 1000))


## Those who fill one place after the other.
static func _is_line(l: Variant) -> bool:
	return l is Array and l.size() >= 1 and l.size() <= MOST_IN_LINE and l.all(func(who): return who is Dictionary and who.get("id") is String and who.get("color") is int and who.get("level") is int \
		and who.keys().all(func(key): return key == "id" or key in ["color", "level", "percent", "launch", "health"] and is_number(who[key]) and who[key] >= 0 and who[key] < 1000))


## Everybody who fights in this match, each once: those who begin it, and those who come later.
static func everybody(fighters: Array, rules: Dictionary) -> Array:
	var out := fighters.duplicate()
	for o in rules.get("each", []):
		for who in o.get("line", []):
			if not who.id in out:
				out.append(who.id)
	return out


## Does everything in here have the shape it should have? Whether there is such a stage or fighter is up to others.
static func _is_fair(h: Dictionary) -> bool:
	for key in ["version", "stage"]:
		if not h.get(key) is String:
			return false
	for key in ["print", "when", "me", "check_every", "frames", "played", "winner"]:
		if not h.get(key) is int:
			return false
	for key in ["fighters", "colors", "names", "habits", "kos"]:
		if not h.get(key) is Array:
			return false
	var many: int = h.fighters.size()
	# Only whoever breaks targets is alone.
	if many < (1 if h.get("rules") is Dictionary and h.rules.get("targets") is bool and h.rules.targets else 2) or many > 4 or h.colors.size() != many or h.names.size() != many or h.habits.size() != many:
		return false
	if h.check_every < 1 or h.frames < 1 or h.frames > MOST_FRAMES or h.winner >= many or h.winner < -1 or h.me >= many:
		return false
	if not h.get("kept") is bool or not h.get("numbers") is Dictionary or not h.numbers.values().all(is_number):
		return false
	var r: Variant = h.get("rules")
	if not r is Dictionary or not r.get("tie") is String or not ["stocks", "minutes", "start_percent", "launch_rate"].all(func(key): return is_number(r.get(key)) and r[key] >= 0 and r[key] < 1000):
		return false
	for key in ["teams", "team_damage", "targets"]:
		if not r.get(key, false) is bool:
			return false
	if r.has("each") and not (r.each is Array and r.each.size() == many and r.each.all(_is_own)) or not r.get("against_clock", 0) is int or not r.get("against_tie", 0) is int or not r.get("count", 0) is int or r.get("count", 0) < 0 or r.get("count", 0) > 9:
		return false
	var teams: Variant = h.get("teams", [])
	if not teams is Array or not teams.all(func(t): return t is int and t >= 0 and t < many) or teams.size() != (many if r.get("teams", false) else 0) or teams and teams.min() == teams.max():
		return false
	return h.fighters.all(func(id): return id is String) and h.colors.all(func(n): return n is int) and h.names.all(func(n): return n is String and n.length() <= 24) \
		and h.habits.all(_are_habits) and h.kos.all(func(k): return k is Array and k.size() == 2 and k[0] is int and k[1] is int and k[1] >= 0 and k[1] < many)
