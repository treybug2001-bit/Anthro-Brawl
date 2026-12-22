extends "res://tests/base.gd"
## Helpers shared by the tests with two fighters.

const Combat := preload("res://sim/combat.gd")
const A := Pad.ATTACK
const B := Pad.SPECIAL

## The other fighter: the one being hit.
var g


## A fighter at 0 and a target ahead of it, both standing on the stage.
func versus(gap := 6.0, id := "flak") -> void:
	fresh()
	g = w.add_fighter(GameData.load_character(id))
	g.x = gap
	g.facing = -1
	g._stand_on(0)
	g._set_state("wait", 0)


## Replaces jab with a plain test move whose first hitbox covers the target.
func test_move(changes := {}, box_changes := {}) -> Dictionary:
	var box := {"id": 0, "active": [2, 3], "pos": [6.0, 6.0], "radius": 4.0, "damage": 10.0, "angle": 45.0,
		"bkb": 20.0, "kbg": 100.0, "shield_damage": 0, "group": 0}
	box.merge(box_changes, true)
	var m := {"name": "Test", "clip": "idle", "frames": 30, "iasa": 20, "landing_lag": 0, "autocancel": [], "hitboxes": [box]}
	m.merge(changes, true)
	f.character.moves.jab = m
	return m


## Low gravity, for watching a whole launch without the floor getting in the way.
func float_target() -> void:
	g.a = g.a.duplicate()
	g.a.gravity = 0.02


func both(p = null, q = null, frames := 1) -> void:
	for i in frames:
		w.step([p if p else Pad.new(), q if q else Pad.new()])


## Presses attack and runs until something is hit. Returns the frames it took.
func swing(p = null) -> int:
	both(p if p else Pad.make(0, 0, A))
	for i in 60:
		if not w.events.is_empty():
			return i + 1
		both()
	return -1


## Hits a target from the front while it mashes the stick, x being away from the attacker.
## Returns how far in front of him it was when hitstun ended, or NAN without such a hit.
func _front_gap(id: String, input, gap: float, pc: float, stick: Vector2) -> float:
	versus(gap, "halvard")
	g.percent = pc
	if id == "dash_attack":
		f.x = gap - 40.0
		both(Pad.make(1, 0), null, 9)
		both(Pad.make(1, 0, A))
	elif input is Vector2:
		both(Pad.make(0, 0, Pad.JUMP_X), null, 2)
		while f.grounded:
			both()
		var p = Pad.make(0, 0, A if input == Vector2.ZERO else 0)
		p.cx = int(input.x * 80)
		p.cy = int(input.y * 80)
		both(p)
	else:
		both(input)
	var side := 0
	for i in 150:
		for e in w.events:
			if e.type == "hit":
				side = e.side
				if f.move_id != id:
					return NAN
		if side == 0 and i < 50:
			both()
			continue
		if side == 0 or (g.hitlag == 0 and not g.state in ["hurt_air", "hurt_ground", "launched"]):
			break
		both(null, Pad.make(stick.x * side, stick.y) if g.hitlag % 2 == 1 else null)
	return g.x - f.x if side == 1 else NAN
