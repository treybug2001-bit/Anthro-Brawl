extends RefCounted
## Loads the JSON data files. Every gameplay number in the project comes from here.

const FRAME_SUFFIXES := ["_frame", "_frames"]

var settings: Dictionary
var common_groups: Dictionary
var common: Dictionary = {}
var states: Dictionary
var stage: Dictionary
## Which animation clip shows each state. Only the views use it.
var animations: Dictionary
## The rules a match starts with, before the players change them. See sim/versus.gd.
var rules: Dictionary


static func load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	assert(parsed is Dictionary, "Bad or missing JSON: " + path)
	return parsed


static func save_json(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(_pretty(data, "") + "\n")
	return true


## Tabbed JSON that keeps lists of numbers, and records inside a list, on one line.
static func _pretty(v: Variant, indent: String) -> String:
	var deeper := indent + "\t"
	if v is Dictionary and not v.is_empty():
		var rows: Array = v.keys().map(func(k): return deeper + JSON.stringify(k) + ": " + _pretty(v[k], deeper))
		return "{\n" + ",\n".join(rows) + "\n" + indent + "}"
	if v is Array and not v.is_empty() and v[0] is Dictionary:
		var rows: Array = v.map(func(item): return deeper + JSON.stringify(item, "", false).replace(":", ": ").replace(",", ", "))
		return "[\n" + ",\n".join(rows) + "\n" + indent + "]"
	return JSON.stringify(v, "", false).replace(",", ", ") if v is Array else JSON.stringify(v)


## Keys ending in _frame / _frames, and max_jumps, are whole numbers.
static func is_integer_key(key: String) -> bool:
	return key.ends_with("_frame") or key.ends_with("_frames") or key == "max_jumps"


## Turns {group: {key: value}} into one flat {key: value} lookup.
static func flatten(groups: Dictionary) -> Dictionary:
	var out := {}
	for g in groups:
		for k in groups[g]:
			if is_integer_key(k):
				groups[g][k] = int(groups[g][k])
			out[k] = groups[g][k]
	return out


func load_all() -> void:
	settings = load_json("res://data/settings.json")
	load_play()
	use_stage(settings.stage)
	rules = load_json("res://data/rules.json")
	_check_states()


## What all fighters share, as it is in the files. Forgets what was tried out in the value editor.
func load_play() -> void:
	common_groups = load_json("res://data/common.json")
	common = flatten(common_groups)
	states = load_json("res://data/states.json")
	animations = load_json("res://data/animations.json")


## Fingerprints of every number and every line of code that a match depends on. Two games can only play each other online
## if theirs are the same. A finished build has no readable code: its "code" is 0, and only the numbers are compared.
static func fingerprints() -> Dictionary:
	var out := {"data": 0, "code": 0}
	for path in ["res://data/common.json", "res://data/states.json", "res://data/animations.json"]:
		out.data = hash([out.data, _text(path)])
	for folder in ["characters", "moves", "poses", "stages"]:
		var files := Array(DirAccess.get_files_at("res://data/" + folder)).filter(func(f): return f.ends_with(".json"))
		files.sort()
		for f in files:
			out.data = hash([out.data, f, _text("res://data/%s/%s" % [folder, f])])
	for f in ["combat", "fighter", "game_data", "keeper", "pad", "pad_reader", "pose", "projectiles", "specials", "targets", "versus", "world"]:
		if FileAccess.file_exists("res://sim/%s.gd" % f):
			out.code = hash([out.code, _text("res://sim/%s.gd" % f)])
	return out


## The same for the numbers one match depends on: what all share, its stage, and those who fight. known holds files that
## have been read already, for asking about many matches in a row.
static func print_of(stage_id: String, ids: Array, known := {}) -> int:
	var paths := ["res://data/common.json", "res://data/states.json", "res://data/animations.json", "res://data/stages/%s.json" % stage_id]
	for id in ids:
		for folder in ["characters", "moves", "poses"]:
			paths.append("res://data/%s/%s.json" % [folder, id])
	return hash(paths.map(func(path):
		if not known.has(path):
			known[path] = hash(_text(path))
		return known[path]))


static func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path).replace("\r", "")


## The stage that the next world is built from.
func use_stage(id: String) -> void:
	stage = load_stage(id)


static func load_stage(id: String) -> Dictionary:
	var s := load_json("res://data/stages/%s.json" % id)
	s["id"] = id
	return s


## Catches typos in states.json at startup rather than mid-game.
func _check_states() -> void:
	for s in states:
		var d: Dictionary = states[s]
		for t in d.to:
			assert(states.has(t), "State %s lists unknown target %s" % [s, t])
		if d.has("next"):
			assert(d.next in d.to, "State %s: next is not an allowed transition" % s)


## Body points per animation frame. Shared, since they never change while playing.
static var _poses := {}

const MOVE_WHOLE := ["frames", "iasa", "landing_lag", "charge_frame", "jump_cancel_frame", "stall_frames", "id", "group", "frame", "most", "links"]
const HITBOX_KEYS := ["id", "active", "pos", "radius", "damage", "angle", "bkb", "kbg", "shield_damage", "group"]
## What special moves do beyond hitting. See sim/specials.gd.
const SPECIAL_PARTS := ["stock", "needles", "chain", "vanish", "leap", "follow", "bounce", "shots", "rush", "reflect", "wind", "wound", "counter", "answer", "hop", "step", "strike", "snatch", "haul", "about", "plunge", "whirl", "mash", "angled", "slow"]
## What a thrown needle or a blast hits with.
const FAR_KEYS := ["id", "radius", "damage", "angle", "bkb", "kbg", "shield_damage"]


static func load_character(id: String) -> Dictionary:
	var c := load_json("res://data/characters/%s.json" % id)
	c["id"] = id
	c["flat"] = flatten(c.attributes)
	if not _poses.has(id):
		var p := load_json("res://data/poses/%s.json" % id)
		p["index"] = {}
		for i in p.points.size():
			p.index[p.points[i]] = i * 2
		_poses[id] = p
	c["poses"] = _poses[id]
	c["moves"] = load_moves(id, c.poses)
	return c


## A character with no moves file simply has no attacks yet.
static func load_moves(id: String, poses: Dictionary) -> Dictionary:
	var path := "res://data/moves/%s.json" % id
	if not FileAccess.file_exists(path):
		return {}
	var moves := load_json(path)
	for m in moves:
		var move: Dictionary = moves[m]
		_make_whole(move)
		for key in ["name", "frames", "iasa", "landing_lag", "autocancel", "hitboxes"]:
			assert(move.has(key), "Move %s has no %s" % [m, key])
		assert(poses.clips.has(move.get("clip", m)) and poses.clips.has(move.get("air_clip", move.get("clip", m))), "Move %s has no animation" % m)
		for part in ["throw", "pummel"]:
			if move.has(part):
				_make_whole(move[part])
		for part in SPECIAL_PARTS:
			if move.has(part):
				_check_special(m, move[part], moves, poses)
		assert(moves.has(move.get("stales", m)), "Move %s goes stale as an unknown move" % m)
		assert(not move.has("throw") or poses.index.has(move.throw.grip), "Move %s holds by an unknown body point" % m)
		assert(not move.has("air_move") or moves.has(move.air_move), "Move %s is an unknown move in the air" % m)
		for list in [move.hitboxes, move.get("hurtboxes", []), move.get("refresh", [])]:
			for box in list:
				_make_whole(box)
		for box in move.hitboxes:
			for key in HITBOX_KEYS:
				assert(box.has(key), "Move %s has a hitbox with no %s" % [m, key])
			assert(not box.has("at") or poses.index.has(box.at), "Move %s has a hitbox on an unknown body point" % m)
		# Contact is tested in this order, so the lowest ID wins.
		move.hitboxes.sort_custom(func(p, q): return p.id < q.id)
	return moves


static func _check_special(m: String, part: Dictionary, moves: Dictionary, poses: Dictionary) -> void:
	_make_whole(part)
	for key in ["move", "air_move", "land_move", "up", "down"]:
		assert(not part.has(key) or moves.has(part[key]), "Move %s goes on to an unknown move" % m)
	assert(not part.has("at") or poses.index.has(part.at), "Move %s uses an unknown body point" % m)
	for key in ["aim_clip", "air_aim_clip"]:
		assert(not part.has(key) or poses.clips.has(part[key]), "Move %s aims with an unknown animation" % m)
	for thrown in [part, part.get("blast", {})]:
		if thrown.has("box"):
			_make_whole(thrown)
			_make_whole(thrown.box)
			for key in FAR_KEYS:
				assert(thrown.box.has(key), "Move %s throws something with no %s" % [m, key])


static func _make_whole(d: Dictionary) -> void:
	for key in d:
		if key in MOVE_WHOLE or is_integer_key(key):
			d[key] = int(d[key])
	if d.has("active"):
		d.active = [int(d.active[0]), int(d.active[1])]
	if d.has("autocancel"):
		d.autocancel = d.autocancel.map(func(r): return [int(r[0]), int(r[1])])
