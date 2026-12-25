extends RefCounted
## One frame of controller input. Stick axes are whole numbers from -80 to 80,
## so a recorded input list replays exactly.

const JUMP_X := 1
const JUMP_Y := 2
const SHIELD_L := 4
const SHIELD_R := 8
const ATTACK := 16
const SPECIAL := 32
const GRAB := 64
## No button: whoever played this fighter online has gone for good. See sim/versus.gd.
const GONE := 128
const JUMP_MASK := JUMP_X | JUMP_Y
const SHIELD_MASK := SHIELD_L | SHIELD_R

var sx := 0
var sy := 0
var cx := 0
var cy := 0
var buttons := 0


static func make(x := 0.0, y := 0.0, held := 0):
	var p = new()
	p.set_stick(x, y)
	p.buttons = held
	return p


## Clamps to the unit circle, then quantizes, like a gated analog stick.
func set_stick(x: float, y: float) -> void:
	var l := sqrt(x * x + y * y)
	if l > 1.0:
		x /= l
		y /= l
	sx = roundi(x * 80.0)
	sy = roundi(y * 80.0)
