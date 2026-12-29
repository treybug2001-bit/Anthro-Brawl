extends "res://tests/combat_base.gd"
## Rolls and grabs out of the shield, grabs that turn around, attacks from the ledge, and turning round. Run:
##   Godot --headless --path . --script res://tests/run_escape_tests.gd

const Cpu := preload("res://sim/cpu.gd")
const Versus := preload("res://sim/versus.gd")
const G := Pad.GRAB
const ALL := ["flak", "halvard", "talon", "yuzu", "bruno", "trotter"]


func as_(id: String) -> void:
	who = id
	fresh()


## He holds his shield, and what comes next comes out of it.
func behind_shield(id := "flak", look := 1) -> void:
	as_(id)
	f.facing = look
	go(0, 0, S, 14)


func right_stick(x: int, held := 0):
	var p = Pad.make(0, 0, held)
	p.cx = x * 80
	return p


# --- Rolls out of the shield ---

func test_rolls() -> void:
	for id in ALL:
		for look in [1, -1]:
			for way in [1, -1]:
				behind_shield(id, look)
				go(way, 0, S)
				var want: String = "roll_forward" if way == look else "roll_back"
				check("%s facing %d flicks %d: %s" % [id, look, way, want], f.state == want, f.state)
				var safe: Array = []
				var frames := 0
				while f.state == want and frames < 99:
					frames += 1
					if f.is_intangible():
						safe.append(f.state_frame)
					go()
				check("...goes that way", near(f.x, way * a.roll_x, 0.6), f.x)
				check("...for %d frames" % a.roll_frames, frames == int(a.roll_frames), frames)
				check("...untouchable in the middle, open at the end", safe[0] == int(c.roll_safe_from) and safe[-1] == int(a.roll_safe_to) and safe.size() == safe[-1] - safe[0] + 1, safe)
				check("...and looks back where he came from", f.facing == -way, f.facing)
				check("...free to act", f.state == "wait", f.state)
	who = "flak"


func test_what_makes_him_roll() -> void:
	behind_shield()
	for v in [0.2, 0.35, 0.5, 0.6, 0.7, 0.85, 1.0]:
		go(v, 0, S, 2)
	go(1, 0, S, 10)
	check("a slow push only tilts the shield", f.state == "shield" and f.shield_tilt.x > 0.0, [f.state, f.shield_tilt])
	behind_shield()
	go(0, 1, S)
	check("up does not roll", not f.state.begins_with("roll"), f.state)
	for x in [1, -1]:
		behind_shield()
		w.step([right_stick(x, S)])
		check("the right stick rolls too", f.state == ("roll_forward" if x > 0 else "roll_back"), f.state)
	fresh()
	go(1, 0, 0, 30)
	go(1, 0, S, 20)
	check("a run into the shield does not roll by itself", f.state == "shield", f.state)
	go(0, 0, S, 2)
	go(1, 0, S)
	check("a fresh flick does", f.state == "roll_forward", f.state)
	fresh()
	go(1, 0, S)
	go(1, 0, S)
	check("both at once is a roll and no dash", f.state == "roll_forward", f.state)


func test_rolls_stop_at_the_edge() -> void:
	for side in [1, -1]:
		fresh(62.0 * side)
		go(0, 0, S, 14)
		go(side, 0, S)
		go(0, 0, 0, 45)
		check("he stays on the stage on side %d" % side, f.grounded and absf(f.x) <= 70.0 and absf(f.x) > 69.0, [f.x, f.state])


func test_a_roll_passes_through() -> void:
	versus(8.0)
	both(null, Pad.make(0, 0, S), 14)
	both(null, Pad.make(-1, 0, S))
	both(null, null, 2)
	both(Pad.make(0, 0, A))
	for i in 20:
		both()
	check("behind the attacker, unhurt", g.x < f.x and g.percent == 0.0, [g.x, f.x, g.percent])
	# The end of it is there to be punished.
	versus(20.0)
	both(null, Pad.make(0, 0, S), 14)
	both(null, Pad.make(-1, 0, S))
	while g.is_intangible() or g.state_frame < 6:
		both()
	var left: int = int(g.a.roll_frames) - g.state_frame
	check("open for %d frames at the end" % left, left >= 10, left)


# --- While a blocked hit still holds him ---

func _blocked(damage := 14.0) -> void:
	versus(8.0)
	test_move({}, {"damage": damage, "bkb": 0.0, "kbg": 0.0})
	both(null, Pad.make(0, 0, S), 14)
	both(Pad.make(0, 0, A), Pad.make(0, 0, S))
	for i in 20:
		if g.state == "shield_stun":
			return
		both(null, Pad.make(0, 0, S))


func test_what_is_pressed_in_shieldstun_counts() -> void:
	var asks := {"grab": [Pad.make(0, 0, S | G), "attack"], "attack": [Pad.make(0, 0, S | A), "attack"], "jump": [Pad.make(0, 0, S | J), "jumpsquat"],
		"back": [Pad.make(1, 0, S), "roll_back"], "forward": [Pad.make(-1, 0, S), "roll_forward"]}
	# One shoulder button holds the shield, the other could not jump: use the same as everywhere else.
	for name in asks:
		for wait in [0, 3]:
			_blocked()
			both(null, Pad.make(0, 0, S), wait)
			check("still held by the hit", g.state == "shield_stun", g.state)
			both(null, asks[name][0])
			var n := 0
			while g.state == "shield_stun" and n < 60:
				both(null, Pad.make(0, 0, S))
				n += 1
			check("%s pressed %d frames in: the first thing he does" % [name, wait], g.state == asks[name][1] or g.state == "shield", g.state)
			if g.state == "shield":
				both(null, Pad.make(0, 0, S))
				check("...one frame later", g.state == asks[name][1], g.state)
			if name in ["grab", "attack"]:
				check("...and it is a grab", g.move_id == "grab", g.move_id)
	_blocked()
	both(null, Pad.make(1, 0, S))
	both(null, Pad.make(0, 0, S))
	both(null, Pad.make(0, 0, S | G))
	while g.state in ["shield_stun", "shield"]:
		both(null, Pad.make(0, 0, S))
	check("the last one counts", g.move_id == "grab", [g.state, g.move_id])
	_blocked()
	both(null, Pad.make(1, 0, S))
	while g.state in ["shield_stun", "shield"]:
		both(null, Pad.make(0, 0, S))
	both(null, null, 60)
	both(null, Pad.make(0, 0, S), 30)
	check("and only once", g.state == "shield", g.state)
	_blocked()
	both(null, Pad.make(0, 0, S), 60)
	check("without anything he goes on shielding", g.state == "shield", g.state)


# --- Grabs ---

func test_grab_out_of_the_shield() -> void:
	for id in ALL:
		for press in [G, A]:
			behind_shield(id)
			go(0, 0, S | press)
			check("%s grabs out of his shield" % id, f.move_id == "grab" and f.facing == 1, [f.state, f.move_id])
	# Stick first, button a moment later: still a grab, and not a roll.
	for late in [1, 2]:
		behind_shield()
		go(1, 0, S, late)
		go(1, 0, S | A)
		check("a grab %d frames after the flick takes the place of the roll" % late, f.move_id == "grab" and f.facing == 1, [f.state, f.move_id])
	behind_shield()
	go(1, 0, S, 8)
	go(1, 0, S | A)
	check("later it is too late", f.state == "roll_forward", f.state)
	who = "flak"


func test_grabs_turn_around() -> void:
	var from := {
		"standing": func(): pass, "walking": func(): go(0.4, 0, 0, 10), "crouching": func(): go(0, -1, 0, 20), "a dash": func(): go(1, 0, 0, 6),
		"a run": func(): go(1, 0, 0, 30), "a skid": func(): go(1, 0, 0, 30); go(0, 0, 0, 4), "a jump squat": func(): go(0, 0, J), "the shield": func(): go(0, 0, S, 14),
	}
	for name in from:
		for far in [-0.4, -1.0]:
			fresh(-20)
			from[name].call()
			go(far, 0, G)
			check("from %s, stick %.1f: grabs behind him" % [name, far], f.move_id == "grab" and f.facing == -1 and f.state_frame == 1, [f.state, f.move_id, f.facing])
		fresh(-20)
		from[name].call()
		go(0.4, 0, G)
		check("...and ahead with the stick ahead", f.move_id == "grab" and f.facing == 1, [f.move_id, f.facing])
	for id in ALL:
		as_(id)
		versus(-8.0)
		g.facing = 1
		both(Pad.make(-0.5, 0, G))
		both(null, null, 20)
		check("%s catches somebody behind him" % id, f.state in ["catch", "hold"] and g.held_by == f.index and f.facing == -1, [f.state, f.facing])
	who = "flak"


# --- The ledge ---

func hang(side := 1) -> void:
	air(74.0 * side, 0.0)
	f.facing = -side
	until("ledge_catch")
	until("ledge_hang")


func test_ledge_attack() -> void:
	for id in ALL:
		who = id
		for side in [1, -1]:
			hang(side)
			go(0, 0, A)
			check("%s attacks from ledge %d" % [id, side], f.state == "ledge_attack" and f.move_id == "ledge_attack", [f.state, f.move_id])
			var hits: Array = []
			var open: Array = []
			var stood := 0
			var n := 1
			while f.state.begins_with("ledge") and n < 99:
				if not f.hitboxes.is_empty():
					hits.append(f.state_frame)
				if not f.is_intangible():
					open.append(f.state_frame)
				if f.state == "ledge_strike" and stood == 0:
					stood = f.state_frame
					check("...he stands on the stage and has let go", f.grounded and near(f.y, 0.0) and f.ledge < 0 and w.ledges[0].occupant == -1 and w.ledges[1].occupant == -1, [f.y, f.ledge])
				go()
				n += 1
			var m: Dictionary = f.character.moves.ledge_attack
			check("...up before he strikes", stood > 0 and stood < hits[0], [stood, hits])
			check("...nothing touches him until it is out", open[0] >= hits[0], [open[0], hits[0]])
			check("...%d frames in all" % m.frames, n - 1 == int(m.frames) and f.state == "wait", [n, f.state])
			check("...and he stands a little way in", absf(f.x) < 70.0 - m.climb.x + 0.5 and absf(f.x) > 45.0 and signf(f.x) == side, f.x)
	who = "flak"


func test_ledge_attack_hits() -> void:
	for id in ALL:
		for gap in [10.0, 20.0]:
			who = id
			hang()
			g = w.add_fighter(GameData.load_character("flak"))
			g.x = 70.0 - gap
			g._stand_on(0)
			g._set_state("wait", 0)
			g.facing = 1
			both(Pad.make(0, 0, A))
			for i in 40:
				if g.percent > 0.0:
					break
				both()
			check("%s reaches somebody %d in from the edge" % [id, gap], g.percent >= 7.0, g.percent)
			both(null, null, 12)
			check("...and sends him in, off his feet", g.x < 70.0 - gap - 3.0 and f.percent == 0.0, [g.x, g.state])
		# He holds a shield: it stops the attack like any other.
		who = id
		hang()
		g = w.add_fighter(GameData.load_character("flak"))
		g.x = 56.0
		g._stand_on(0)
		g._set_state("wait", 0)
		both(null, Pad.make(0, 0, S), 14)
		both(Pad.make(0, 0, A), Pad.make(0, 0, S))
		both(null, Pad.make(0, 0, S), 24)
		check("a shield stops it", g.percent == 0.0 and g.shield_hp < 58.0, [g.percent, g.shield_hp])
	who = "flak"


func test_other_ways_up_still_work() -> void:
	for q in [[Pad.make(-1, 0), "ledge_climb"], [Pad.make(0, 0, S), "ledge_roll"], [Pad.make(0, 0, J), "ledge_jump"], [Pad.make(0, -1), "fall"]]:
		hang()
		w.step([q[0]])
		check(q[1], f.state == q[1], f.state)
	hang()
	w.step([right_stick(-1)])
	check("the right stick attacks too", f.state == "ledge_attack", f.state)


# --- Turning round and stopping ---

func test_turning() -> void:
	for id in ALL:
		as_(id)
		go(-0.4)
		check("%s looks the other way at once" % id, f.state == "turn" and f.facing == -1, [f.state, f.facing])
		go(-0.4, 0, 0, int(a.turn_walk_frame) - 1)
		check("...and walks before he has turned all the way", f.state == "walk" and f.vx <= 0.0, [f.state, f.vx])
		# Run one way, then the other.
		as_(id)
		f.x = -50.0
		go(1, 0, 0, 40)
		var fast: float = f.vx
		go(-1)
		check("%s: running and pulling back skids round" % id, f.state == "skid_turn", f.state)
		var n := 1
		var turned := 0
		while f.vx > 0.0 and n < 60:
			go(-1)
			n += 1
			if f.facing == -1 and turned == 0:
				turned = n
		check("...he faces the other way after %d frames" % turned, turned > 0 and turned <= 7, turned)
		check("...and is on his way back after %d" % n, n <= 11, n)
		while f.state == "skid_turn" and n < 60:
			go(-1)
			n += 1
		check("...running again after %d" % n, f.state == "run" and n <= 20 and absf(f.vx) > fast * 0.5, [f.state, n, f.vx])
	who = "flak"


func _skid(frames: int) -> void:
	fresh(-60)
	go(1, 0, 0, 30)
	go(0, 0, 0, frames)


func test_a_skid_holds_nobody() -> void:
	for id in ALL:
		who = id
		_skid(1)
		check("%s skids when he lets go" % id, f.state == "skid", f.state)
		go(1)
		check("...and runs on when he pushes again", f.state == "run", f.state)
		_skid(7)
		go(1)
		check("...or dashes, once he is slower", f.state in ["dash", "run"] and f.facing == 1, f.state)
		for frames in [2, 8]:
			_skid(frames)
			go(-1)
			check("...turns round after %d frames" % frames, f.state in ["skid_turn", "dash"], f.state)
			_skid(frames)
			go(0, 0, S)
			check("...shields", f.state == "shield_on", f.state)
			_skid(frames)
			go(0, -1)
			check("...crouches", f.state == "squat", f.state)
			_skid(frames)
			go(0, 0, B)
			check("...uses a special", f.move_id != "", f.state)
		_skid(int(c.skid_walk_frame))
		go(0.4)
		check("...walks", f.state == "walk", f.state)
		_skid(int(c.skid_walk_frame))
		go(-0.4)
		check("...or walks back", f.state == "turn" and f.facing == -1, f.state)
	who = "flak"


func test_a_dash_can_end_early() -> void:
	for id in ALL:
		as_(id)
		go(1, 0, 0, 5)
		go(0, 0, 0, int(c.dash_stop_frame) + 1 - 5)
		check("%s lets go of a dash and stops" % id, f.state == "skid", f.state)
		as_(id)
		go(1, 0, 0, 5)
		go(-1)
		check("...a dash still turns into one the other way at once", f.state == "dash" and f.facing == -1, [f.state, f.facing])
	who = "flak"


# --- The computers do all of it too ---

func test_computers_use_it() -> void:
	var seen := {}
	for pair in [["flak", "bruno"], ["halvard", "yuzu"], ["talon", "flak"]]:
		fresh()
		var d = GameData.new()
		d.load_all()
		w = World.new(d)
		var two := [w.add_fighter(GameData.load_character(pair[0])), w.add_fighter(GameData.load_character(pair[1]))]
		f = two[0]
		w.versus = Versus.new(w, d.rules)
		var minds := [Cpu.new(0, 9, 5), Cpu.new(1, 7, 9)]
		var before := ["", ""]
		for i in 60 * 75:
			w.step([minds[0].think(w), minds[1].think(w)])
			for k in 2:
				var now: String = two[k].state
				if now != before[k]:
					var name: String = now
					if now == "attack" and two[k].move_id == "grab":
						name = "grab out of " + before[k]
					seen[name] = seen.get(name, 0) + 1
				before[k] = now
		check("%s against %s breaks no rule" % pair, two[0].errors.is_empty() and two[1].errors.is_empty(), two[0].errors + two[1].errors)
	check("they roll", seen.get("roll_back", 0) + seen.get("roll_forward", 0) >= 3, seen)
	check("they block", seen.get("shield_stun", 0) >= 5, seen)
	check("they grab out of the shield", seen.get("grab out of shield", 0) >= 1, seen)


func test_computers_get_up_in_every_way() -> void:
	var ways := {}
	for n in 40:
		hang(1 if n % 2 else -1)
		g = w.add_fighter(GameData.load_character("flak"))
		g.x = 52.0 * signf(f.x)
		g._stand_on(0)
		g._set_state("wait", 0)
		var mind = Cpu.new(0, 7, n)
		for i in 90:
			w.step([mind.think(w), Pad.new()])
			if f.state != "ledge_hang":
				break
		ways[f.state] = ways.get(f.state, 0) + 1
	check("a computer on the ledge attacks, rolls, jumps and climbs", ways.size() >= 4 and ways.get("ledge_attack", 0) >= 6, ways)
