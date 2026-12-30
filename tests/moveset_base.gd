extends "res://tests/combat_base.gd"
## What every full moveset must pass, whoever it belongs to, and helpers for testing one.

const CAST := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]
const G := Pad.GRAB
const AERIALS := ["nair", "fair", "bair", "uair", "dair"]
const THROWS := [["fthrow", 1, 0], ["bthrow", -1, 0], ["uthrow", 0, 1], ["dthrow", 0, -1]]
var GROUND := {"jab": Pad.make(0, 0, A), "ftilt": Pad.make(0.5, 0, A), "utilt": Pad.make(0, 0.5, A), "dtilt": Pad.make(0, -0.5, A),
	"fsmash": Pad.make(1, 0, A), "usmash": Pad.make(0, 1, A), "dsmash": Pad.make(0, -1, A)}
## Moves of his own on top of the set everyone has, and the moves those lead into.
var specials: Array = []
## How far past the head and body the edge of every hitbox must reach.
var clear_by := 6.5
## The most landing lag any of his aerials may have.
var most_lag := 11


## What a short target lacks to the others. From below his head has to be as near as theirs would be, from beside him his middle.
func short_by(id: String) -> float:
	return maxf(0.0, 15.0 - GameData.load_character(id).flat.ecb_height)


## Hanging still in the air with a target floating around him at this offset.
func hover(id: String, move: String, at: Vector2, percent := 0.0) -> void:
	versus(at.x, id)
	for q in [f, g]:
		q._leave_ground()
		q._set_state("fall", 0)
		q.a = q.a.duplicate()
		q.a.gravity = 0.0
		q.vy = 0.0
	f.y = 90.0
	g.y = 90.0 + at.y + short_by(id) * (1.0 if at.y < 0.0 else 0.5 if at.y == 0.0 else 0.0)
	g.percent = percent
	f._chosen_move = move
	f._chosen_facing = 1
	f.change_state("air_attack")
	f.update_shapes()
	g.update_shapes()


func until_hit(limit := 60) -> bool:
	for i in limit:
		if not w.report.is_empty():
			return true
		both()
	return not w.report.is_empty()


func hold(id := "flak", percent := 0.0, side := 1) -> void:
	versus(8.0 * side, id)
	f.facing = side
	g.facing = -side
	g.percent = percent
	both(Pad.make(0, 0, G))
	for i in 30:
		if f.state == "hold":
			return
		both()


## Where a body point is on one frame of an animation: forward, up.
func pose_at(clip: String, frame: int, point: String) -> Vector2:
	var c: Dictionary = f.character.poses.clips[clip]
	var i: int = f.character.poses.index[point]
	var key: Array = c.keys[int(frame / c.step)]
	return Vector2(key[i], key[i + 1])


var _told := {}
## A check made many times over, reported once.
func check_quiet(what: String, ok: bool, got) -> void:
	if not ok or not _told.has(what):
		_told[what] = true
		check(what, ok, got)


# --- The set ---

func test_whole_set() -> void:
	var flak: Array = GameData.load_character("flak").moves.keys()
	for id in ["shine", "nspecial", "sspecial", "uspecial"]:
		flak.erase(id)
	var mine: Array = f.character.moves.keys().filter(func(id): return not id in specials)
	flak.sort()
	mine.sort()
	check("he has every kind of move Flak has, but for the specials", mine == flak, mine)
	check("...and the specials that are his own", specials.all(func(id): return f.character.moves.has(id)))
	for id in f.character.moves:
		var m: Dictionary = f.character.moves[id]
		var clip: String = m.get("clip", id)
		for shown in [clip, m.get("air_clip", clip)]:
			check(id + " is as long as its animation", int(f.character.poses.clips[shown].frames) == m.frames, [m.frames, f.character.poses.clips[shown].frames])
		var last := 0
		for h in m.hitboxes:
			last = maxi(last, h.active[1])
		check("...and hits before he is free", last < m.iasa and m.iasa <= m.frames, [last, m.iasa, m.frames])
	if specials.is_empty():
		for way in [Vector2(0, -1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]:
			fresh()
			go(way.x, way.y, B)
			check("special does nothing yet", f.move.is_empty(), f.label())


func test_inputs() -> void:
	for id in GROUND:
		versus(80.0)
		both(GROUND[id])
		check("input for " + id, f.state == "attack" and f.move_id == id, f.label())
	versus(80.0)
	f.x = -60.0
	both(Pad.make(1, 0), null, 14)
	both(Pad.make(1, 0, A))
	check("input for dash attack", f.move_id == "dash_attack", f.label())
	for q in [["nair", 0, 0], ["fair", 1, 0], ["bair", -1, 0], ["uair", 0, 1], ["dair", 0, -1]]:
		fresh()
		air(0, 60)
		f.facing = 1
		go(q[1], q[2], A)
		check("input for " + q[0], f.state == "air_attack" and f.move_id == q[0], f.label())


func test_back_up_tilt() -> void:
	versus(-14.0)
	both(Pad.make(-0.4, 0.6, A))
	check("up and behind turns the up tilt around", f.move_id == "utilt" and f.facing == -1, [f.label(), f.facing])
	check("...and it hits there", until_hit() and w.report.victim == 1, w.report)


## No attack may leave the body where the hit is: on every active frame some of it is well away from head and body.
func test_hits_clear_the_body() -> void:
	for id in f.character.moves:
		# A plunge breaks off without somebody in his hands. What it hits is the floor around it.
		if f.character.moves[id].hitboxes.is_empty() or f.character.moves[id].has("plunge"):
			continue
		versus(80.0)
		f._leave_ground()
		f._set_state("fall", 0)
		f.a = f.a.duplicate()
		f.a.gravity = 0.0
		f.y = 60.0
		f._chosen_move = id
		f._chosen_facing = 1
		f.change_state("air_attack")
		f.update_shapes()
		var least := INF
		for i in int(f.move.frames) - 1:
			var out := -INF
			for h in f.hitboxes:
				var gap := INF
				for b in f.hurtboxes.slice(0, 2):
					gap = minf(gap, h.to.distance_to(Geometry2D.get_closest_point_to_segment(h.to, b.from, b.to)) - b.radius)
				out = maxf(out, gap + h.box.radius)
			# A chain starts at the hand, so it is measured once it is all the way out.
			if not f.hitboxes.is_empty() and (not f.move.has("chain") or f.special.chain_out >= 1.0):
				least = minf(least, out)
			both()
		check(id + " hits well clear of the head and body", least >= clear_by and least < INF, least)


func test_landing_lag() -> void:
	for id in AERIALS:
		var m: Dictionary = f.character.moves[id]
		check("%s: short landing lag" % id, m.landing_lag >= 5 and m.landing_lag <= most_lag, m.landing_lag)
		for r in m.autocancel:
			for h in m.hitboxes:
				check("...no auto-cancel while it hits", r[1] < h.active[0] or r[0] > h.active[1], [r, h.active])


# --- Grab and throws ---

func test_grab() -> void:
	for target in CAST:
		hold(target)
		check("he catches %s" % target, f.state == "hold" and g.held_by == 0, f.state)
		var least := INF
		for i in 20:
			both()
			least = minf(least, g.y + g.pose.lowest())
			check_quiet("%s hangs from his left hand" % target, f.grip().distance_to(g.collar()) < 6.0, f.grip().distance_to(g.collar()))
		check("...above the floor", least > 0.5, least)
		var blow: Dictionary = f.character.moves.pummel.pummel
		both(Pad.make(0, 0, A))
		both(null, null, int(blow.frame) - 2)
		var before: float = g.percent
		both()
		check("...and the pummel hurts on its frame", before == 0.0 and near(g.percent, blow.damage) and g.state == "held_hit", [before, g.percent, g.state])
	versus(8.0)
	g._set_state("shield", 0)
	g.shield_lasts = true
	both(Pad.make(0, 0, G), Pad.make(0, 0, S), 16)
	check("his grab beats shields", g.held_by == 0, g.state)


func test_throws() -> void:
	for side in [1, -1]:
		for t in THROWS:
			if f.character.moves[t[0]].has("lift"):
				# Nobody is thrown by this one: they are carried.
				continue
			for target in CAST:
				hold(target, 0.0, side)
				both(Pad.make(t[1] * side, t[2]))
				var rule: Dictionary = f.character.moves[t[0]].throw
				check("%s of %s facing %d" % [t[0], target, side], f.state == "throw" and f.move_id == t[0] and g.state == "thrown", [f.state, g.state])
				var low := INF
				var n := 1
				while w.report.get("kind", "") != "hit" and n < 60:
					low = minf(low, g.y + g.pose.lowest())
					both()
					n += 1
				check("...lets go on its frame with its damage", n == int(rule.frame) and near(g.percent, rule.damage), [n, g.percent])
				var way: int = -side if rule.back else side
				check("...the right way", signf(g.launch_velocity().x) == way or t[0] == "uthrow", g.launch_velocity())
				check("...never through the floor", low > 0.5 and g.y >= 0.0, [low, g.y])
				both(null, null, 60)
				if t[0] in ["fthrow", "bthrow"]:
					check("...and that is where the victim goes", (g.x - f.x) * way > 15.0, g.x - f.x)
				check("...and he is free again", f.state == "wait", f.state)


# --- DI ---

func test_no_steering_behind() -> void:
	var inputs: Dictionary = GROUND.duplicate()
	inputs.merge({"dash_attack": null, "nair": Vector2(0, 0), "fair": Vector2(1, 0), "dair": Vector2(0, -1)})
	for id in inputs:
		var in_front := 0
		var behind := []
		for gap in [6.0, 14.0]:
			for pc in [0.0, 60.0, 130.0]:
				var plain := _front_gap(id, inputs[id], gap, pc, Vector2.ZERO)
				if is_nan(plain) or plain < 0.0:
					continue
				in_front += 1
				for stick in [Vector2(-1, 0), Vector2(-0.707, 0.707), Vector2(-0.707, -0.707)]:
					var steered := _front_gap(id, inputs[id], gap, pc, stick)
					if steered < 0.0:
						behind.append([gap, pc, stick, plain, steered])
		check("%s from the front: steering never puts the target behind" % id, in_front > 0 and behind.is_empty(), [in_front, behind.slice(0, 4)])
