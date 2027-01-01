extends SceneTree
## Finds a fast way through the courses of Break the Targets, by trying. It proves that everybody can break every target,
## and the medals in data/targets.json go by the times it finds. Run it when a course or somebody's movement changes.
##   Godot --headless --path . --script res://tools/target_times.gd -- camp flak 10,9,8,7,6,5,4,3,2,1 [width]
## The numbers say in which order, counted from 1. It prints the time in frames, and what was pressed if "tape" follows.
##
## From where he stands it tries a handful of things to do for a moment, keeps the most promising of all the places that
## leads to, and goes on from there until the next target breaks. It sees no more than the simulation itself.

const GameData := preload("res://sim/game_data.gd")
const World := preload("res://sim/world.gd")
const Versus := preload("res://sim/versus.gd")
const Keeper := preload("res://sim/keeper.gd")
const Pad := preload("res://sim/pad.gd")

## One thing is done for so many frames.
const STEP := 8
## A leg that takes longer than this is not found.
const MOST := 60 * 9
## The map for the way round walls, in squares of this size.
const CELL := 8.0
## As many different ends of one leg are tried as beginnings of the next one.
const ENDS := 14

var w
var f
var keeper
var stage: Dictionary
var steps := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var data = GameData.new()
	data.load_all()
	data.use_stage(args[0])
	stage = data.stage
	w = World.new(data)
	f = w.add_fighter(GameData.load_character(args[1]))
	w.versus = Versus.new(w, {"stocks": 0, "minutes": 0, "start_percent": 0.0, "launch_rate": 1.0, "tie": "percent", "targets": true, "count": 0})
	w.step([Pad.new()])
	keeper = Keeper.new(w)
	var order: Array = Array(args[2].split(",")).map(func(n): return int(n) - 1)
	var width := int(args[3]) if args.size() > 3 else 70
	var began := Time.get_ticks_msec()
	var ends := [{"pic": keeper.save(), "frame": w.frame, "tape": []}]
	var when := []
	for i in order:
		var already := ends.filter(func(e): return e.pic[-1][i] >= 0)
		if already:
			when.append("(%d)" % (i + 1))
			ends = already
			continue
		ends = _leg(ends, i, width)
		if ends.is_empty():
			print("RESULT %s %s FAILED at target %d after %s" % [args[0], args[1], i + 1, " ".join(when)])
			quit()
			return
		when.append("%d@%d" % [i + 1, ends[0].frame])
	print("RESULT %s %s %d frames %.2f s   %s   (%d steps in %d s)" % [args[0], args[1], ends[0].frame, ends[0].frame / 60.0, " ".join(when), steps, (Time.get_ticks_msec() - began) / 1000])
	if "tape" in args:
		print("TAPE ", JSON.stringify(ends[0].tape))
	quit()


## From any of these beginnings to the moment this target breaks. The fastest ends come first.
func _leg(begins: Array, target: int, width: int) -> Array:
	var away := _ways_to(w.targets.at(target, begins[0].frame))
	var layers := {}
	var first: int = begins[0].frame / STEP
	for b in begins:
		layers.get_or_add(b.frame / STEP, []).append(b.merged({"far": 0.0}))
	var ends := []
	var seen := {}
	for n in range(first, first + MOST / STEP):
		if not layers.has(n):
			continue
		if ends and n * STEP > ends.map(func(e): return e.frame + e.risk).min() + 4 * STEP:
			break
		var best := {}
		for node in layers[n]:
			# One for every place and way of being there is enough.
			var key: String = node.get("key", str(node.frame))
			if not best.has(key) or node.far < best[key].far:
				best[key] = node
		layers.erase(n)
		var some := best.values().filter(func(q): return seen.get(q.get("key", ""), 99999) > n - 6)
		some.sort_custom(func(a, b): return a.far < b.far)
		for node in some.slice(0, width):
			if node.has("key") and not seen.has(node.key):
				seen[node.key] = n
			keeper.restore(node.pic)
			for what in _ideas(target):
				if w.frame != node.frame:
					keeper.restore(node.pic)
				var hit := _try(what, target)
				if f.state in ["gone", "revive"]:
					continue
				var after := {"pic": keeper.save(), "frame": w.frame, "tape": node.tape + [[what, w.frame - node.frame]]}
				if hit:
					after.risk = _risk()
					after.place = "%d %d %d" % [floori(f.x / 12.0), floori(f.y / 12.0), f.jumps_used]
					ends.append(after)
				else:
					var at := Vector2(f.x, f.y + 8.0)
					after.far = _far(away, at) + (0.0 if f.grounded else 6.0 if f.jumps_used < 2 else 14.0) + (40.0 if f.state.contains("special") or f.state == "helpless" else 0.0)
					after.key = "%d %d %s %d %d %d" % [floori(f.x / 9.0), floori(f.y / 9.0), f.state, f.jumps_used, signf(roundf(f.vx)), signf(roundf(f.vy))]
					layers.get_or_add(w.frame / STEP, []).append(after)
	ends.sort_custom(func(a, b): return a.frame + a.risk < b.frame + b.risk)
	var out := []
	for e in ends:
		if out.size() < ENDS and not out.any(func(o): return o.place == e.place):
			out.append(e)
	out.sort_custom(func(a, b): return a.frame < b.frame)
	return out


## Whoever breaks a target in a pit and cannot get out of it any more has won nothing. In frames.
func _risk() -> int:
	if f.grounded or w.floor_under(f.x, f.y) > -INF:
		return 0
	return (30 if f.jumps_used >= f.a.max_jumps else 0) + (90 if f.state == "helpless" or f.move.get("helpless", false) else 0) + int(maxf(-f.y, 0.0))


## Does it for a moment. True as soon as the target breaks.
func _try(what: String, target: int) -> bool:
	for n in STEP:
		w.step([_pad(what, n)])
		steps += 1
		if w.targets.broken[target] >= 0:
			return true
		if f.state == "gone":
			return false
	return false


static func _pad(what: String, n: int):
	var way: float = {"<": -1.0, ">": 1.0}.get(what[0], 0.0)
	var p = Pad.make(way)
	match what.substr(1):
		"jump":
			p.buttons = Pad.JUMP_X
		"down":
			p.set_stick(way * 0.3, -1.0)
		"hold":
			p.set_stick(way, 1.0)
		"rise":
			p.set_stick(way * 0.6, 1.0)
			p.buttons = Pad.SPECIAL if n == 0 else 0
		"tilt":
			p.set_stick(way * 0.2, 0.45)
			p.buttons = Pad.ATTACK if n == 0 else 0
		"hit":
			p.set_stick(way * 0.45, 0.0)
			p.buttons = Pad.ATTACK if n == 0 else 0
		"c up":
			p.cy = 80 if n == 0 else 0
		"c down":
			p.cy = -80 if n == 0 else 0
		"c left":
			p.cx = -80 if n == 0 else 0
		"c right":
			p.cx = 80 if n == 0 else 0
	return p


## What is worth trying from here.
func _ideas(target: int) -> Array:
	if f.hitlag > 0 or not f.free and not f.state in ["jumpsquat", "jump", "fall", "air_jump"]:
		# The way up is aimed while he is on it.
		return ["0", "<", ">", "0hold", "<hold", ">hold"]
	var out := ["0", "<", ">", "0jump", "<jump", ">jump", "0down"]
	if not f.grounded:
		out.append_array(["<rise", ">rise", "0rise"])
	var to: Vector2 = w.targets.at(target, w.frame + 8) - Vector2(f.x, f.y + 9.0)
	if absf(to.x) < 42.0 and absf(to.y) < 42.0:
		if f.grounded:
			out.append_array(["<tilt", ">tilt", "<hit", ">hit"])
		else:
			var side := "<" if to.x < 0.0 else ">"
			out.append_array([side + "c up", side + "c down", side + "c left", side + "c right", side + "hit", "0c up"])
	return out


# --- The way round walls ---

## For every square how far it is to there.
func _ways_to(there: Vector2) -> Dictionary:
	var b: Dictionary = stage.blast
	var start := Vector2i(floori(there.x / CELL), floori(there.y / CELL))
	var out := {start: 0.0}
	var open := [start]
	while open:
		var next := []
		for at in open:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var to: Vector2i = at + d
				var spot := (Vector2(to) + Vector2(0.5, 0.5)) * CELL
				if spot.x < b.left or spot.x > b.right or spot.y < b.bottom or spot.y > b.top or _is_solid(spot):
					continue
				var far: float = out[at] + Vector2(d).length() * CELL
				if far < out.get(to, INF) - 0.01:
					out[to] = far
					if not to in next:
						next.append(to)
		open = next
	return out


func _is_solid(at: Vector2) -> bool:
	return stage.solids.any(func(s): return at.x > s.left - 2.0 and at.x < s.right + 2.0 and at.y > s.bottom - 6.0 and at.y < s.top + 2.0)


static func _far(away: Dictionary, at: Vector2) -> float:
	var here := Vector2i(floori(at.x / CELL), floori(at.y / CELL))
	var best := INF
	for dx in [0, -1, 1]:
		for dy in [0, 1, -1]:
			best = minf(best, away.get(here + Vector2i(dx, dy), INF) + (4.0 if dx or dy else 0.0))
	return best if best < INF else 9999.0
