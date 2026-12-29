extends RefCounted
## Finds true combos of two moves by trying them out: it plays the opener against a target, then every way of following it up
## that could reach, for a target that steers its launch away, in, or not at all.

const GameData := preload("res://sim/game_data.gd")
const World := preload("res://sim/world.gd")
const Pad := preload("res://sim/pad.gd")
const Keeper := preload("res://sim/keeper.gd")
const Cpu := preload("res://sim/cpu.gd")
const A := Pad.ATTACK; const J := Pad.JUMP_X; const G := Pad.GRAB; const B := Pad.SPECIAL
const TILTS := {"jab": [0.0, 0.0, 0, 0, A], "ftilt": [0.55, 0.0, 0, 0, A], "utilt": [0.0, 0.58, 0, 0, A], "dtilt": [0.0, -0.58, 0, 0, A], "usmash": [0.0, 0.0, 0, 1, 0], "dsmash": [0.0, 0.0, 0, -1, 0], "fsmash": [0.0, 0.0, 1, 0, 0]}
const THROWS := {"uthrow": [0, 1], "dthrow": [0, -1], "fthrow": [1, 0], "bthrow": [-1, 0], "cuthrow": [0, 1], "cdthrow": [0, -1], "cfthrow": [1, 0], "cbthrow": [-1, 0]}
const AERIALS := {"nair": [0.0, 0.0, 0, 0, A], "fair": [0.0, 0.0, 1, 0, 0], "bair": [0.0, 0.0, -1, 0, 0], "uair": [0.0, 0.0, 0, 1, 0], "dair": [0.0, 0.0, 0, -1, 0]}
const SPECIALS := {"flak": ["shine", "sspecial"], "halvard": ["sspecial"], "talon": ["sspecial", "dspecial"], "yuzu": ["sspecial", "dspecial"], "trotter": ["sspecial", "dspecial"]}  # Bruno has none yet
const AIR_B := {"nspecial": [0.0, 0.0, 0, 0, B], "sspecial": [1.0, 0.0, 0, 0, B], "dspecial": [0.0, -1.0, 0, 0, B], "uspecial": [0.0, 1.0, 0, 0, B]}
const PLANS := ["stay", "dash", "walk", "short", "late_short", "full", "turn_short", "double"]

var d
var chars := {}
var who := ""
var foe := ""
var ground := {}
var air := {}
var w
var f
var g
var kept


func _init(attacker: String, victim: String) -> void:
	who = attacker
	foe = victim
	d = GameData.new()
	d.load_all()
	d.settings.input_buffer_frames = 4
	d.use_stage("springs")
	for id in d.settings.roster:
		chars[id] = GameData.load_character(id)
	learn()


## Every follow-up of this opener at this percent: {name of the move: [without steering, steering in, steering away]}.
func from(opener: String, percent: float) -> Dictionary:
	var got := {}
	for spot in setups(opener):
		for di in 3:
			var found := follow_ups(opener, spot, percent, [0, -1, 1][di])
			for id in found:
				if not got.has(id):
					got[id] = [false, false, false]
				got[id][di] = true
	return got


func learn() -> void:
	var c: Dictionary = chars[who]
	for id in Cpu.GROUND:
		Cpu._try_out(d, c, id, Cpu.GROUND[id], ground, false)
	Cpu._try_out(d, c, "uspecial", AIR_B.uspecial, ground, false)
	for id in Cpu.AIR:
		Cpu._try_out(d, c, id, Cpu.AIR[id], air, true)
	for id in AIR_B:
		Cpu._try_out(d, c, id, AIR_B[id], air, true)
	for id in ground.keys():
		if ground[id].first > 40: ground.erase(id)
	for id in air.keys():
		if air[id].first > 40: air.erase(id)


var base: Array = []
func fresh(gap: float, pc: float) -> void:
	if not base.is_empty():
		kept.restore(base)
		g.x = f.x + gap; g.percent = pc; g.prev_x = g.x
		g.update_shapes()
		return
	w = World.new(d)
	f = w.add_fighter(chars[who])
	g = w.add_fighter(chars[foe])
	for q in [f, g]:
		q._stand_on(0)
		q._set_state("wait", 0)
	f.x = -20.0; g.x = f.x + gap
	f.facing = 1; g.facing = -1
	g.percent = pc
	f.prev_x = f.x; g.prev_x = g.x
	f.update_shapes(); g.update_shapes()
	kept = Keeper.new(w)
	base = kept.save()


func float_up(q, y: float, vy: float) -> void:
	q._leave_ground()
	q._set_state("fall", 0)
	q.y = y; q.prev_y = y
	q.vy = vy
	q.jumps_used = 1


# Where to start each opener from, so that it hits. A few that differ.
func setups(s: String) -> Array:
	var out := []
	var more := []
	var seen := {}
	var boxes := {}
	var spots := []
	if s in THROWS: spots = [[8.0, 0.0]]
	elif s == "dash_attack": spots = [[30.0, 8.0], [36.0, 10.0], [42.0, 12.0], [50.0, 14.0]]
	elif s == "uair":
		for up in [30.0, 24.0, 36.0, 18.0]: spots.append([2.0, up])
	elif s in AERIALS:
		for gap in [6.0, 12.0]:
			for h in [6.0, 10.0, 14.0, 18.0, 24.0, 30.0, 38.0, 46.0]: spots.append([gap, h])
	elif s == "dspecial" and who == "yuzu": spots = [[40.0, 0.0], [46.0, 0.0], [34.0, 0.0], [52.0, 0.0]]
	elif s == "sspecial": spots = [[14.0, 0.0], [28.0, 0.0]]
	elif s == "dspecial": spots = [[16.0, 0.0], [34.0, 0.0]]
	else: spots = [[7.0, 0.0], [12.0, 0.0], [17.0, 0.0], [22.0, 0.0]]
	for spot in spots:
		var r := open(s, spot, 40.0, 0)
		if r.has("missed"): continue
		if r.is_empty(): r = _last_hit
		# Aerials: one that lands soon after, and one early
		var key := "%d/%s" % [r.box, r.at] if not s in AERIALS else "%d" % clampi(int(r.y / 7.0), 0, 2)
		if seen.has(key) or out.size() == 2:
			# Two will do, and one more that hits with another part of the move
			if not boxes.has(r.box): more.append(spot)
			boxes[r.box] = true
			continue
		seen[key] = true
		boxes[r.box] = true
		out.append(spot)
	return out + more.slice(0, 1)


# Plays the opener. Leaves the world one frame before he is free, or returns {} when it did not hit.
var _last_hit := {}
func open(s: String, spot: Array, pc: float, di: int) -> Dictionary:
	fresh(spot[0], pc)
	var press = Pad.new()
	var lead := 0
	var start := 0
	if s in TILTS: press = Cpu.press(TILTS[s], 1)
	elif s in AERIALS:
		if s == "uair":
			float_up(f, 4.0, f.a.short_hop_speed)
			float_up(g, 4.0 + spot[1], 0.0)
			g.jumps_used = 2
		else: float_up(f, spot[1], -0.05)
		if s == "bair": f.facing = -1
		press = Cpu.press(AERIALS[s], f.facing)
		f.update_shapes(); g.update_shapes()
	elif s == "dash_attack": lead = int(spot[1])
	elif s in THROWS: press = Pad.make(0, 0, G)
	elif s == "shine" or s == "dspecial": press = Pad.make(0, -1, B)
	elif s == "sspecial": press = Pad.make(1, 0, B)
	var hit := {}
	var before: Array = []
	for t in 200:
		var p = Pad.new()
		if s == "dash_attack": p = Pad.make(1, 0, A if t == lead else 0) if t <= lead else Pad.new()
		elif t == 0: p = press
		elif s in AERIALS and s != "uair" and t > 1: p = Pad.make(0, -1)
		elif s in THROWS and f.state == "hold" and f.state_frame > 2: p = Pad.make(1, 0) if s.begins_with("c") else Pad.make(THROWS[s][0], THROWS[s][1])
		elif s in THROWS and f.state == "carry" and f.state_frame > 5: p = Pad.make(THROWS[s][0], THROWS[s][1], A)
		elif s == "sspecial" and who == "yuzu" and f.move_id == "sspecial": p = Pad.make(0, 0, B)
		var q = Pad.make(di, 0) if g.hitlag == 1 and di != 0 else Pad.new()
		if not hit.is_empty(): before = kept.save()
		w.step([p, q])
		for e in w.events:
			if e.type == "hit" and e.attacker == 0:
				if hit.is_empty(): hit = {"box": w.report.box, "at": w.report.get("at", ""), "y": f.y, "move": e.move, "frame": t}
				hit.last = e.move
				_last_hit = hit
		if hit.is_empty():
			if t > 70: return {"missed": true}
			continue
		if g.state in ["gone"] or f.state == "gone": return {}
		if not in_combo(): return {}
		if f.hitlag > 0 or g.hitlag > 0: continue
		var cancel: int = f.move.get("jump_cancel_frame", 0)
		if f.free or (cancel > 0 and f.state_frame >= cancel):
			hit.cancel = not f.free
			kept.restore(before)
			return hit
	return {}


# Still cannot act.
func in_combo() -> bool:
	return g.open_frames == 0


func follow_ups(s: String, spot: Array, pc: float, di: int) -> Dictionary:
	var out := {}
	var hit := open(s, spot, pc, di)
	if hit.is_empty() or hit.has("missed"): return out
	var start: Array = kept.save()
	# Where the victim goes, if nothing more happens
	var path := []
	for t in 90:
		w.step([Pad.new(), Pad.new()])
		if not in_combo(): break
		path.append(Vector2(g.x, g.y))
	if path.size() < 2: return out
	for plan in PLANS:
		if hit.get("cancel", false) and not plan in ["short", "full"]: continue
		kept.restore(start)
		if not f.grounded and plan in ["dash", "walk", "short", "late_short", "full", "turn_short"]: continue
		if f.grounded and plan == "double" and not s in AERIALS: continue
		var away := 0
		for k in path.size() - 1:
			var can: bool = f.free or k == 0 or f.state in ["jump", "fall", "air_jump"]
			var squat: bool = hit.get("cancel", false) and f.state == "jumpsquat" and k < 3
			if squat or can and k % 3 == 0 and not (hit.get("cancel", false) and f.grounded):
				var here: Array = kept.save()
				var tries := reachable(path, k)
				if squat: tries = tries.filter(func(id): return id in ["usmash", "grab", "uspecial", "sspecial"])
				for id in tries:
					# The same follow-up three times over from one plan is enough
					if out.has(id) and out[id][2].get(plan, 0) >= 3: continue
					# On the ground the better side first, then the one he is facing: that needs no turn.
					for facing in ([0] if not f.grounded else [_side_for[id]] if _side_for[id] == f.facing else [_side_for[id], f.facing]):
						kept.restore(here)
						var r := branch(id, facing)
						if r.is_empty(): continue
						var name: String = r.move
						if not out.has(name): out[name] = [0, 0, {}]
						out[name][0] += 1
						out[name][1] = maxi(out[name][1], r.lethal)
						out[name][2][plan] = out[name][2].get(plan, 0) + 1
						break
				kept.restore(here)
			w.step([plan_pad(plan, k), Pad.new()])
			if f.state == "gone": break
	return out


func toward() -> float:
	return clampf((g.x - f.x) / 4.0, -1.0, 1.0)


func plan_pad(plan: String, k: int):
	var x := toward()
	if not f.grounded:
		if plan == "double": return Pad.make(x, 0, J if k < 8 and k > 0 else 0)
		return Pad.make(x if plan != "stay" else 0.0, 0, J if plan == "full" and k < 9 else 0)
	match plan:
		"dash": return Pad.make(signf(x), 0) if absf(g.x - f.x) > 3.0 else Pad.new()
		"walk": return Pad.make(0.5 * signf(x), 0) if absf(g.x - f.x) > 3.0 else Pad.new()
		"short": return Pad.make(x, 0, J if k < 2 else 0)
		# A frame later, which is often what it takes for a target that is still close
		"late_short": return Pad.new() if k == 0 else Pad.make(x, 0, J if k < 3 else 0)
		"full": return Pad.make(x, 0, J if k < 9 else 0)
		"turn_short":
			if k == 0: return Pad.make(-0.45 * signf(x) if f.facing * x > 0.0 else 0.0, 0)
			return Pad.make(x, 0, J if k < 3 else 0)
	return Pad.new()


var _side_for := {}
# Which attacks could reach him from here, judging by their reach.
func reachable(path: Array, k: int) -> Array:
	var out := []
	var on: bool = f.grounded
	var known: Dictionary = ground if on else air
	if on and f.state in ["dash", "run"]:
		known = {"dash_attack": {"first": 5, "last": 12, "reach": Rect2(-5, -2, 40, 30)}, "usmash": ground.usmash, "fsmash": ground.fsmash, "grab": ground.grab, "sspecial": ground.get("sspecial", {}), "uspecial": ground.get("uspecial", ground.get("sspecial", {}))}
		for id in ["sspecial", "uspecial"]:
			if not chars[who].moves.has(id): known.erase(id)
		if ground.has("dspecial"): known.dspecial = ground.dspecial
	for id in known:
		var m: Dictionary = known[id]
		if id == "grab" and path[mini(k + m.first, path.size() - 1)].y > 3.0: continue
		var ok := false
		var best := INF
		for t in range(m.first, m.last + 1, 2):
			if k + t >= path.size() + 1: break
			var at := Vector2(f.x, f.y)
			if not on:
				at.x += f.vx * t
				var fall: float = f.vy * t - 0.5 * f.a.gravity * t * t
				at.y = maxf(at.y + maxf(fall, -f.a.fall_speed * t), 0.0)
			else: at.x += f.vx * t * 0.6
			var v: Vector2 = path[mini(k + t, path.size() - 1)]
			var body := Rect2(v.x - at.x - 5.0, v.y - at.y - 2.0, 10.0, 20.0)
			for side in ([1, -1] if on else [f.facing]):
				var r: Rect2 = m.reach
				if side < 0: r.position.x = -r.end.x
				var off: float = absf(r.get_center().x - body.get_center().x) - (0.1 if side == f.facing else 0.0)
				if r.grow(4.0).intersects(body) and off < best:
					ok = true
					best = off
					_side_for[id] = side
			if ok: break
		if ok: out.append(id)
	return out


func branch(id: String, facing: int) -> Dictionary:
	var on: bool = f.grounded
	var side: int = facing if facing != 0 else f.facing
	var how: Array = []
	if id == "dash_attack": how = [1.0, 0.0, 0, 0, A]; side = signi(int(signf(g.x - f.x))) if g.x != f.x else 1
	elif on: how = AIR_B.uspecial if id == "uspecial" else Cpu.GROUND[id]
	else: how = AIR_B[id] if AIR_B.has(id) else Cpu.AIR[id]
	if on and side != f.facing and not id in ["ftilt", "utilt", "fsmash", "sspecial", "dash_attack"]:
		if f.state in ["dash", "run"]: return {}
		w.step([Pad.make(0.45 * side, 0), Pad.new()])
	var m: Dictionary = (ground if on else air).get(id, {"last": 14})
	for t in int(m.last) + 8:
		var p = Cpu.press(how, side) if t == 0 else Pad.make(toward() if not on else 0.0, 0)
		if id == "sspecial" and who == "yuzu" and t > 0: p = Pad.make(side, 0, B)
		w.step([p, Pad.new()])
		for e in w.events:
			if e.type == "hit" and e.attacker == 0:
				return {"move": e.move, "lethal": int(e.lethal)} if w.report.combo else {}
			if e.type == "grab": return {"move": "grab", "lethal": 0} if w.report.combo else {}

		if not in_combo() or f.state == "gone": return {}
	return {}

