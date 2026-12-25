extends RefCounted
## What the fighters can wear, from data/colors.json. Number 0 of each is his own skin, the others are painted by
## art/blender/colors.py. Only looks: nothing in the simulation knows of it.

const GameData := preload("res://sim/game_data.gd")
const Face := preload("res://view/face.gd")

static var _book := {}


## All sets of a fighter.
static func of(id: String) -> Array:
	if _book.is_empty():
		_book = GameData.load_json("res://data/colors.json")
	return _book[id]


static func count(id: String) -> int:
	return of(id).size()


## A number that this fighter really has.
static func clean(id: String, color: int) -> int:
	return color if color >= 0 and color < count(id) else 0


static func skin(id: String, color: int) -> String:
	return "res://models/%s_skin.png" % id if color == 0 else "res://models/%s_%s.webp" % [id, of(id)[color].id]


## What his eyes look like in this set.
static func eyes(id: String, color: int) -> Dictionary:
	return Face.eyes_of(id).merged(of(id)[color].get("eyes", {}), true)


## The next set, or the one before with by = -1. It skips those that somebody else has on.
static func next(id: String, color: int, by: int, taken := []) -> int:
	var to := posmod(color + by, count(id))
	for i in count(id):
		if not to in taken:
			break
		to = posmod(to + by, count(id))
	return to


## What everyone wears, given what they want: {id, color, ready}. Two of a kind never look the same. Whoever has not
## settled yet gives way, or else the later one. Both games online come to the same answer.
static func apart(all: Array) -> Array:
	var out := all.map(func(p): return clean(p.id, p.get("color", 0)))
	var settled := range(all.size()).filter(func(i): return all[i].get("ready", false))
	var done := []
	for i in settled + range(all.size()).filter(func(k): return not k in settled):
		var taken := done.filter(func(k): return all[k].id == all[i].id).map(func(k): return out[k])
		if out[i] in taken:
			out[i] = next(all[i].id, out[i], 1, taken)
		done.append(i)
	return out
