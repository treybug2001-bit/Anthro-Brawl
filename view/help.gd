extends PanelContainer
## Controls panel, toggled with H.

const TEXT := """[color=#ffd159]MOVE[/color]
Left stick, or WASD / arrows. Shift: half tilt, and with down and a side: shallow wavedash
Jump: X or Y, or Space / K, or flick up. Short hop: let go within 8 frames
Reverse rush: run, flick back, then jump. Keyboard: keep D down, tap A, Space
Air dodge: LT, RT or LB, or J / L. It can grab the ledge

[color=#ffd159]ATTACK[/color]
Attack: A, or U. Alone: jab. With a half tilt: tilts
Up tilt with the stick up and behind (Shift + up + back): turns around first
Smash: flick and attack together, or right stick, or ; with a direction
Hold attack to charge a smash
In the air: attack with a direction, right stick, or ; with a direction
Jump and attack together: short hop aerial. Hitfall: hold down as an aerial hits

[color=#ffd159]SPECIAL: B, or I[/color]
Flak, alone: Tracer. Hold or keep tapping for more shots
Flak, side: Barrel Roll. Special again cuts it short
Flak, up: Afterburner. The stick picks the way just as he takes off
Flak, down: Shine. Jump cancels it, and it sends needles and shots back
Yuzu, alone: needles. Hold to gather six, let go to throw, shield to keep them
Yuzu, side: chain. Hold it, and swing it with the stick
Yuzu, up: Vanish. The stick picks the way just as he disappears
Yuzu, down: Bouncing Fish. Attack kicks sooner. After a hit, attack again
Halvard, alone: Gatebreaker. Hold to wind it up, let go to strike. Eats shields
Halvard, side: Pack Hunt. Again and again, up to four cuts. Up or down picks the next one
Halvard, up: Moonrise. Strongest as he takes off. The stick leans it, or turns him around first
Halvard, down: Bite Back. Hit him while he waits, and it comes back harder
Talon, alone: War Eagle. Slow and huge. Pull back early to turn it around
Talon, side: Shock Charge. Touching someone sets off an uppercut, or a hammer in the air
Talon, up: Airlift. Catches on the way up, shields or not. After a catch he can do it again
Talon, down: Dive Bomb. Slides on the ground, dives in the air and shakes the floor

[color=#ffd159]SHIELD AND GRAB[/color]
Shield: hold LT, RT or LB, or J / L. Tilt it with the stick. Jump or grab out of it at once
Grab: RB or O, or attack while shielding. Beats shields
Holding someone: attack pummels, a new push of the stick throws that way
Held or dizzy: press everything, fast

[color=#ffd159]WHEN HIT, DURING THE FREEZE[/color]
DI: hold across the launch to bend it, up to 18 degrees
SDI: tap the stick again and again. Each tap bends the launch up to 4 degrees more
Crouch as you are hit: a third less knockback. Keep holding down to stay grounded

[color=#ffd159]KNOCKED DOWN[/color]
Tech: tap shield up to 20 frames before the floor, a wall or a ceiling. A side rolls
Up while teching a wall leaps off. Lying down: a side rolls, up stands, attack kicks

[color=#ffd159]MATCH[/color]
Enter / Start pauses. The pause menu leads back to the fighters and the title

[color=#ffd159]TRAINING ONLY[/color]
P / Enter / Start  pause    N / Back  next frame    R  reset positions    H  this panel
1  boxes    2  state    3  input    4  value editor    0  last hit    T  training dummy
5  input buffer    6  tap jump    7  smooth drawing    8  second fighter    9  character"""

const ValueEditor := preload("res://view/value_editor.gd")

var main


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", ValueEditor.panel_style())
	mouse_filter = MOUSE_FILTER_IGNORE
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = TEXT
	label.add_theme_font_size_override("normal_font_size", 14)
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	offset_top = 12
	grow_horizontal = GROW_DIRECTION_BOTH
