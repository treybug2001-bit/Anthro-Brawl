extends Control
## Every control and move, on pages. The menu opens it and turns the pages. The icons are the player's own keys
## and buttons, for the device in use.

const Style := preload("res://view/style.gd")
const Icons := preload("res://view/icons.gd")

## The first page: keyboard and controller side by side.
const BASICS := [["Move", "move", "{=ls_any}"], ["Attack", "attack+", ""], ["Special", "special+", ""], ["Jump", "jump+", ""], ["Shield, air dodge, tech", "shield+", ""],
	["Grab", "grab+", ""], ["Smash, with a direction", "smash+", "{=rs_any}"], ["Half tilt, held with a direction", "half+", "push the stick gently"], ["Pause", "pause+", ""]]

## The others: [what to press, name, what it does]. A row of four has its own first part for the keyboard, second.
const PAGES := [
	{"name": "BASICS"},
	{"name": "MOVING", "rows": [
		["Flick {side}", "{side}", "Dash and run", "Keep holding to run. Flick back and forth to dash dance"],
		["Push {side} gently", "{half} + {side}", "Walk", "Slow and careful, for small steps"],
		["{jump+}", "Jump", "Let go within 8 frames for a short hop. Once more in the air"],
		["Flick {down}", "{down}", "Fall faster", "On the way down. On a platform it drops you through"],
		["{shield} + {move} in the air", "Air dodge", "Any direction. It can grab the ledge"],
		["{jump}  then  {shield} + {down} and {side}", "{jump}  then  {half} + {down} + {side} + {shield}", "Wavedash", "An air dodge into the ground, right as you take off"],
		["Run, flick back, {jump}", "Run, tap the other way, {jump}", "Reverse rush", "Jump ahead facing backward, for a back air"],
		["{side}  {shield}  {jump}  {attack}  {down}", "On the ledge", "Climb, roll, jump, come up with an attack, or let go"],
	]},
	{"name": "ATTACKS", "rows": [
		["{attack}", "Jab", "In a run it is a dash attack"],
		["Push {move} gently + {attack}", "{half} + {move} + {attack}", "Tilts", "To the side, up and down. Up and behind turns around first"],
		["{rs}   or flick {move} + {attack}", "{smash} + {move}   or both at once with {attack}", "Smashes", "Hold {attack} to charge. They work out of a skid too"],
		["{attack} + {move}  or  {rs}", "{attack} + {move}  or  {smash} + {move}", "Aerials", "In the air: neutral, forward, back, up and down"],
		["{jump} + {attack}", "Short hop aerial", "Both at once, with a direction if you like"],
		["{down} as it hits", "Hitfall", "An aerial that lands goes straight into a fast fall"],
		["{special}", "Specials", "Alone, or with a side, up or down. Each fighter has a page here"],
	]},
	{"name": "DEFENSE", "rows": [
		["Hold {shield}", "Shield", "Tilt it with {move}. Jump, grab or roll out of it at once"],
		["{shield}, then flick {side}", "{shield}, then {side}", "Roll", "Past them or away. Nothing hits you on the way, but the end is open"],
		["{grab}   or {shield} + {attack}", "Grab", "Beats shields. With {side} behind you it turns around first. Then {attack} hits, and a push throws"],
		["Press everything", "Break free", "When you are held or dizzy. The faster, the sooner"],
		["Hold {move} as you are hit", "Bend the launch", "Across its path, up to 18 degrees. Taps bend it up to 4 more each"],
		["Hold {down} as you are hit", "Crouch cancel", "A third less knockback, and you stay on the ground"],
		["{shield} just before landing", "Tech", "Up to 20 frames before the floor, a wall or a ceiling. A side rolls"],
		["{up} during a wall tech", "Wall jump", "Leaps off the wall"],
		["{side}   {up}   {attack}", "Lying down", "Roll, stand up, or kick both ways"],
	]},
	{"name": "FLAK", "id": "flak", "rows": [
		["{special}", "Tracer", "Hold it or keep tapping for more shots"],
		["{side} + {special}", "Barrel Roll", "{special} again cuts it short"],
		["{up} + {special}", "Afterburner", "{move} picks the way just as he takes off"],
		["{down} + {special}", "Shine", "{jump} cancels it. It sends needles and shots back"],
	]},
	{"name": "HALVARD", "id": "halvard", "rows": [
		["Hold {special}", "Gatebreaker", "Hold to wind it up, let go to strike. Eats shields"],
		["{side} + {special}", "Pack Hunt", "Again and again, up to four cuts. {up} or {down} picks the next one"],
		["{up} + {special}", "Moonrise", "Strongest as he takes off. {side} leans it, or turns him first"],
		["{down} + {special}", "Bite Back", "Hit him while he waits, and it comes back harder"],
	]},
	{"name": "TALON", "id": "talon", "rows": [
		["{special}", "War Eagle", "Slow and huge. Pull back early to turn it around"],
		["{side} + {special}", "Shock Charge", "Touching someone sets off an uppercut, or a hammer in the air"],
		["{up} + {special}", "Airlift", "Catches on the way up, through shields. After a catch he can do it again"],
		["{down} + {special}", "Dive Bomb", "Slides on the ground, dives in the air and shakes the floor"],
	]},
	{"name": "YUZU", "id": "yuzu", "rows": [
		["Hold {special}", "Needles", "Gathers six. Let go to throw, {shield} to keep them"],
		["Hold {side} + {special}", "Chain", "Swing it with {move}"],
		["{up} + {special}", "Vanish", "{move} picks the way just as he disappears"],
		["{down} + {special}", "Bouncing Fish", "{attack} kicks sooner. After a hit, {attack} again"],
	]},
	{"name": "BRUNO", "id": "bruno", "rows": [
		["Hold {special}", "Haymaker", "Winds up a punch. Let go to throw it, {shield} to keep it for later. Full, it keeps itself"],
		["{side} + {special}", "Stampede", "Charges, grabs through shields and slams them. {move} steers the leap"],
		["{up} + {special}", "Twister", "Spins. Slides with {move} on the ground, rises in the air"],
		["{down} + {special}", "Top Rope", "Leaps, then drops elbow first and shakes the floor"],
		["{grab},   {side}", "Lift", "Forward lifts them over his head. Walk, jump and turn around with them"],
		["{move} + {attack}", "Throw from there", "The way you push. {attack} alone throws forward"],
		["{jump},   {down} + {attack}", "Boot slam", "Drives them down. So does the end of his chop, {side} + {attack} in the air"],
		["", "Armor", "His smashes and his dash attack go right through weaker hits"],
	]},
	{"name": "DR. TROTTER", "id": "trotter", "rows": [
		["{special}", "Megavitamins", "A capsule that hops along the floor and comes back from walls"],
		["{side} + {special}", "Super Sheet", "Turns them around and sends shots back. Holds him up once in the air"],
		["{up} + {special}", "Super Jump Punch", "Up through them, five hits. He cannot act again until he lands"],
		["{down} + {special}", "Tornado", "Pulls them in, seven hits. In the air, press {special} again and again to rise"],
		["", "Armor", "On the ground his tornado starts through hits of up to 10%"],
		["{side} + {attack}", "Aim", "Tilt {move} a little up or down for his forward tilt and forward smash"],
		["{down} + {attack}", "Stomp", "In the air. The soles of his shoes drive them straight down"],
		["{attack}", "Back on stage", "From the ledge. From 100% on he climbs up slowly and kicks harder"],
	]},
	{"name": "TRAINING", "wide": 330.0, "step": 31.0, "rows": [
		["{menu}", "{=Escape}", "Menu", "Pause, options, and back to the fighters"],
		["{pause+}", "Freeze", "Stops time"],
		["{step}", "Next frame", "One at a time. Hold it to keep going"],
		["{reset}", "Start positions", "Puts both fighters back"],
		["{dummy}", "Dummy", "Shows it and its settings, or puts it away"],
		["{character}", "Next fighter", ""],
		["{second}", "Second player", "Hanging on the ledge"],
		["{boxes}", "Boxes", "Where attacks hit and bodies get hit"],
		["{state}", "State", "What your fighter is doing"],
		["{input}", "Input", "Stick and buttons"],
		["{report}", "Last hit", "Damage, knockback, combo or not"],
		["{editor}", "Value editor", "Every number of the fighter and his moves"],
		["{buffer}", "Input buffer", "Off, 4, 6 or 9 frames"],
		["{tap_jump}", "Tap jump", "Flick up to jump"],
		["{smooth}", "Smooth drawing", "For screens faster than 60 Hz"],
		["{help}", "These pages", ""],
	]},
]

var main
var page := 0


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func turn(by: int) -> void:
	page = posmod(page + by, PAGES.size())


func _draw() -> void:
	Style.write(self, Vector2(70, 74), "CONTROLS", 46, Style.GOLD, 0.0, 8)
	_draw_tabs(self, PAGES.map(func(p): return p.name), page, 110.0, true)
	if page == 0:
		_draw_basics()
	else:
		_draw_moves(PAGES[page])


## Names in a line, with the open one lit. Shared with the menu that changes the controls.
static func _draw_tabs(on: Control, names: Array, open: int, y: float, chosen: bool) -> void:
	var places := tabs(names, y)
	for i in names.size():
		var r: Rect2 = places[i]
		Style.bar(on, r, Color(Style.GOLD, 0.95 if chosen else 0.55) if i == open else Color(0.10, 0.11, 0.19, 0.85), 9.0)
		Style.write(on, Vector2(r.get_center().x + 4, y + 23), names[i], 19, Color(0.07, 0.06, 0.10) if i == open else Style.DIM, 0.5)


## Where these names stand in their line, also for whoever wants to click on one.
static func tabs(names: Array, y: float) -> Array:
	var out := []
	var x := 70.0
	for name in names:
		var wide := Style.width(name, 19) + 30.0
		out.append(Rect2(x, y, wide, 32.0))
		x += wide + 10.0
	return out


func _draw_basics() -> void:
	var columns := [420.0, 800.0]
	var controller: int = main.prompts.some_controller()
	Style.write(self, Vector2(columns[0], 186), "KEYBOARD", 20, Style.DIM)
	Style.write(self, Vector2(columns[1], 186), "CONTROLLER", 20, Style.DIM)
	for i in BASICS.size():
		var row: Array = BASICS[i]
		var y := 206.0 + i * 47.0
		Style.bar(self, Rect2(70, y, size.x - 160, 41), Color(0.10, 0.11, 0.19, 0.82 if i % 2 == 0 else 0.55))
		var base := y + 27.0
		Style.write(self, Vector2(96, base), row[0], 20, Color.WHITE, 0.0, 0, Style.plain())
		main.prompts.write(self, Vector2(columns[0], base), "{%s}" % row[1], 19, Color.WHITE, 0.0, main.prompts.KEYS)
		var text: String = row[2]
		var action: String = row[1].trim_suffix("+")
		if text == "" or not main.controls.names(main.devices.set_of(controller), action).is_empty():
			text += ("   " if text != "" else "") + "{%s}" % row[1]
		main.prompts.write(self, Vector2(columns[1], base), text, 19, Color.WHITE if "{" in text else Style.DIM, 0.0, controller)


func _draw_moves(p: Dictionary) -> void:
	var step: float = p.get("step", 58.0)
	var letters := 15 if step < 40.0 else 18
	var names_at: float = 70.0 + p.get("wide", 470.0)
	var left := 0.0
	var top := 170.0
	if p.has("id"):
		# His face, and his moves beside it.
		left = 190.0
		names_at += 60.0
		Style.bar(self, Rect2(64, 190, 184, 226), Color(0.16, 0.17, 0.28, 0.9))
		draw_texture_rect(main.portraits.heads[p.id], Rect2(66, 192, 188, 188), false)
		Style.write(self, Vector2(160, 407), main.fighter_name(p.id).to_upper(), 22, Color.WHITE, 0.5, 6)
		top = 190.0
	for i in p.rows.size():
		var row: Array = p.rows[i]
		var keys: String = row[1] if row.size() == 4 and main.prompts.source() == main.prompts.KEYS else row[0]
		var y: float = top + i * step
		Style.bar(self, Rect2(70 + left, y, size.x - 160 - left, step - 6.0), Color(0.10, 0.11, 0.19, 0.82 if i % 2 == 0 else 0.55))
		var base: float = y + (step - 6.0) * 0.5 + letters * 0.36
		main.prompts.write(self, Vector2(98 + left, base), keys, letters)
		if step < 40.0:
			Style.write(self, Vector2(names_at, base), row[-2], letters, Style.GOLD, 0.0, 0, Style.plain())
			main.prompts.write(self, Vector2(names_at + 190, base), row[-1], letters - 1, Style.DIM)
		else:
			Style.write(self, Vector2(names_at, base - 11), row[-2].to_upper(), 20, Style.GOLD)
			main.prompts.write(self, Vector2(names_at, base + 13), row[-1], 15, Style.DIM)
