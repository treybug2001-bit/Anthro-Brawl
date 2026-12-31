extends SceneTree
## Knockouts as they are shown: three sizes, the blast, the push to the picture, the stock that breaks, and the sound.
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_knockout_tests.gd

const Pad := preload("res://sim/pad.gd")
const Knockout := preload("res://view/knockout.gd")
const FirePlume := preload("res://view/fire_plume.gd")
const CameraRig := preload("res://view/camera_rig.gd")
const Style := preload("res://view/style.gd")
const BLAST := {"left": -190.0, "right": 190.0, "top": 170.0, "bottom": -110.0}
const EDGES := {"right": Vector2(190, 40), "left": Vector2(-190, 40), "top": Vector2(10, 170), "bottom": Vector2(-70, -110)}
const WIDE := 16.0 / 9.0

var main
var passed := 0
var failed := 0


class Puppet:
	func think(_w):
		return Pad.new()


func check(what: String, ok: bool, got = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  ok    " if ok else "  FAIL  ", what, "" if ok else "   got: %s" % [got])


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	main.replays.folder = ""
	await frames(3)
	_warm_start()
	await frames(5)
	_sizes()
	_colors()
	_push()
	_push_and_bodies()
	_sounds()
	await _in_a_match()
	await _last_stock()
	await _online_wait()
	await _many_stocks()
	main.queue_free()
	await frames(5)
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func ko(edge: String, speed := 0.0, last := false, victim := 1) -> Dictionary:
	return {"type": "ko", "x": EDGES[edge].x, "y": EDGES[edge].y, "victim": victim, "by": 0, "speed": speed, "last": last}


func _warm_start() -> void:
	var tiny: Array = main.effects._plumes.filter(func(p): return p.how == FirePlume.SIZES[Knockout.LAST])
	check("one tiny blast burns at the start, so that the first real one does not make the picture stand still", tiny.size() == 1 and tiny[0]._lamp.omni_range < 0.1, tiny.size())


func _sizes() -> void:
	for q in [["right", Vector2(-1, 0)], ["left", Vector2(1, 0)], ["top", Vector2(0, -1)], ["bottom", Vector2(0, 1)]]:
		check("the blast at the %s goes into the picture" % q[0], Knockout.inward(EDGES[q[0]], BLAST) == q[1], Knockout.inward(EDGES[q[0]], BLAST))
	for edge in EDGES:
		var need: float = Knockout.HARD_SPEED["side" if edge in ["left", "right"] else edge]
		check("%s: a fall is a normal knockout" % edge, Knockout.size_of(ko(edge), BLAST) == Knockout.NORMAL)
		check("...a launch a little too slow as well", Knockout.size_of(ko(edge, need - 0.05), BLAST) == Knockout.NORMAL)
		check("...a fast one is hard", Knockout.size_of(ko(edge, need), BLAST) == Knockout.HARD)
		check("...and the last stock is the biggest, however it is lost", Knockout.size_of(ko(edge, 0.0, true), BLAST) == Knockout.LAST and Knockout.size_of(ko(edge, 9.0, true), BLAST) == Knockout.LAST)
	check("a knockout that does not say how fast is a normal one", Knockout.size_of({"x": 190.0, "y": 0.0}, BLAST) == Knockout.NORMAL)
	var s: Dictionary = FirePlume.SIZES
	for pair in [[Knockout.NORMAL, Knockout.HARD], [Knockout.HARD, Knockout.LAST]]:
		var a: Dictionary = s[pair[0]]
		var b: Dictionary = s[pair[1]]
		check("each size is larger, longer and brighter than the one before", b.fire > a.fire and b.life > a.life and b.light > a.light and b.spikes.size() > a.spikes.size() and b.spikes[0][1] > a.spikes[0][1])
		check("...and pushes the picture further", CameraRig.KICKS[pair[1]][0] > CameraRig.KICKS[pair[0]][0] and CameraRig.KICKS[pair[1]][2] > CameraRig.KICKS[pair[0]][2])


## The flames of all players have to be told apart, and their hottest part has to be a colour of the same fire.
func _colors() -> void:
	for col in Style.PLAYER + Style.TEAM:
		var hot := FirePlume.hot_of(col)
		var turn := absf(fposmod(hot.h - col.h + 0.5, 1.0) - 0.5)
		check("the hot part of a %s flame is brighter, paler and not far from it" % col.to_html(false), hot.v >= col.v and hot.s < col.s and turn < 0.09, [hot, turn])


## The picture jumps, comes back to rest, and never shows anything past the blast lines.
func _push() -> void:
	for edge in EDGES:
		var far := []
		for size in 3:
			var rig = CameraRig.new(main.data.common, BLAST)
			var people := [_somebody(Vector2(-30, 0)), _somebody(Vector2(30, 0))]
			rig.tick([ko(edge, 9.0 if size == 1 else 0.0, size == 2)])
			var most := 0.0
			var past := 0.0
			var closest := 1.0
			var left := 0
			for i in 60:
				rig.update(1.0 / 60.0, people, null, WIDE)
				var at: Vector3 = rig.shown(WIDE)
				var tall := Vector2(at.z * WIDE, at.z)
				past = maxf(past, maxf(maxf(BLAST.left - (at.x - tall.x * 0.5), at.x + tall.x * 0.5 - BLAST.right), maxf(BLAST.bottom - (at.y - tall.y * 0.5), at.y + tall.y * 0.5 - BLAST.top)))
				most = maxf(most, Vector2(at.x - rig.center.x, at.y - rig.center.y).length())
				closest = minf(closest, at.z / rig.height)
				if most > 0.0 and Vector2(at.x, at.y) != rig.center:
					left = i
				rig.tick([])
			far.append(most)
			check("%s, size %d: nothing past the blast lines shows" % [edge, size], past < 0.01, past)
			check("...the picture comes a little closer, but not much", closest < 0.99 and closest > 0.94, closest)
			check("...and is at rest again within half a second", left < 31 and rig.shown(WIDE) == Vector3(rig.center.x, rig.center.y, rig.height), left)
		check("%s: it can be seen, and more so for the bigger ones" % edge, far[0] > 0.8 and far[1] > far[0] and far[2] > far[1] and far[2] < 7.0, far)


func _somebody(at: Vector2) -> Dictionary:
	return {"at": at, "speed": Vector2.ZERO, "flying": false, "launched": false}


## Whoever is still in the picture stays in it.
func _push_and_bodies() -> void:
	var worst := 0.0
	for edge in EDGES:
		for spread in [60.0, 120.0, 180.0]:
			var rig = CameraRig.new(main.data.common, BLAST)
			var spots := [Vector2(-spread, 0.0), Vector2(spread, 60.0)]
			for i in 120:
				rig.update(1.0 / 60.0, spots.map(_somebody), null, WIDE)
			rig.tick([ko(edge, 0.0, true)])
			for i in 30:
				rig.update(1.0 / 60.0, spots.map(_somebody), null, WIDE)
				var at: Vector3 = rig.shown(WIDE)
				for s in spots:
					worst = maxf(worst, absf(s.x - at.x) - at.z * WIDE * 0.5)
					worst = maxf(worst, absf(s.y + 9.0 - at.y) - at.z * 0.5)
				rig.tick([])
	check("nobody is pushed out of the picture", worst <= 0.0, worst)


func _sounds() -> void:
	check("there is a sound for each size", main.sounds.KNOCKOUTS.size() == 3 and main.sounds.KNOCKOUTS.all(func(n): return main.sounds.has(n)))
	for name in main.sounds.KNOCKOUTS:
		var takes: Array = main.sounds._streams.get(name, [])
		check("%s has more than one take" % name, takes.size() >= 2, takes.size())
	var usual: float = main.sounds._streams.ko[0].get_length()
	check("the last stock sounds the longest", main.sounds._streams.ko_last[0].get_length() > main.sounds._streams.ko_hard[0].get_length() and main.sounds._streams.ko_hard[0].get_length() > usual)
	main.menus.close()
	main.begin_training("flak", "halvard")
	for q in [[ko("right"), "ko"], [ko("right", 5.0), "ko_hard"], [ko("bottom", 0.0, true), "ko_last"]]:
		main.sounds.played.clear()
		main.sounds._last.clear()
		main.world.events.assign([q[0]])
		main.sounds.hear_events()
		check("this one is heard as %s" % q[1], main.sounds.played.has(q[1]) and main.sounds.played.filter(func(n): return n.begins_with("ko")).size() == 1, main.sounds.played)
	main.world.events.clear()


func _begin(count: int, stocks := 3) -> void:
	main.menus.close()
	main.rules.stocks = stocks
	main.begin_versus(range(count).map(func(i): return {"id": ["flak", "halvard", "talon", "yuzu"][i], "color": 0, "source": -2, "level": 1, "ready": true}))
	for i in count:
		main.cpus[i] = Puppet.new()
	while main.world.versus.phase != "play":
		await physics_frame
	await frames(3)


## Sends him over the edge and waits for the knockout. Returns what was said about it.
func _knock_out(i: int, knockback: float, angle: float) -> Dictionary:
	var f = main.world.fighters[i]
	f.y += 20.0
	f._leave_ground()
	f.take_hit(knockback, angle, 1, 4, false)
	for n in 400:
		await physics_frame
		for e in main.world.events:
			if e.type == "ko" and e.victim == i:
				return e
	return {}


func _in_a_match() -> void:
	await _begin(2)
	var hud = main.match_hud
	check("before that three stocks are shown and nothing breaks", hud._held[1] == 3 and hud._lost[1].is_empty(), hud._held)
	var e: Dictionary = await _knock_out(1, 320.0, 35.0)
	check("the world tells how fast the launch still was", e.get("speed", 0.0) > 3.3 and not e.last, e)
	var plume = main.effects._plumes[-1]
	check("a hard launch makes the hard blast", plume.how == FirePlume.SIZES[Knockout.HARD])
	var tint: Color = plume._fire.get_shader_parameter("tint")
	check("...in the colour of whoever is gone", absf(tint.h - main.color_of(1).h) < 0.01 and tint.s >= main.color_of(1).s, tint)
	check("...with a light on the stage", plume._lamp.visible and plume._lamp.light_energy > 5.0, plume._lamp.light_energy)
	check("the lines behind the fighters, so that nobody is hidden", plume._strokes.size() == plume.how.spikes.size() + plume.how.rings.size() and plume.get_children().filter(func(n): return n is MeshInstance3D and n.position.z > 0.0).size() == 1)
	check("his card is struck, and one stock breaks", hud._lost[1] == {"age": 0, "size": Knockout.HARD} and hud._held[1] == 2 and hud._lost[0].is_empty(), [hud._lost, hud._held])
	var worn := 0
	while is_instance_valid(plume) and worn < 200:
		await physics_frame
		worn += 1
	check("it burns for as long as it should", absi(worn - FirePlume.SIZES[Knockout.HARD].life) <= 2, worn)
	await frames(3)
	check("...and is gone after that", main.effects._plumes.is_empty() and hud._lost[1].is_empty())
	e = await _fall(0)
	check("whoever falls has no launch left in him", e.get("speed", -1.0) == 0.0, e)
	plume = main.effects._plumes[-1]
	check("...and makes the normal blast, with its fire in front, where the stage cannot hide it", plume.how == FirePlume.SIZES[Knockout.NORMAL] and plume.get_child(0).position.z > 0.0)


func _fall(i: int) -> Dictionary:
	var f = main.world.fighters[i]
	f.x = 130.0
	f.y = -40.0
	f._leave_ground()
	f._set_state("fall", 0)
	for n in 300:
		await physics_frame
		for e in main.world.events:
			if e.type == "ko" and e.victim == i:
				return e
	return {}


## With three in the match the first one is out, and the others play on.
func _last_stock() -> void:
	await _begin(3, 2)
	var e: Dictionary = await _fall(2)
	check("the first of two stocks is not the last", not e.last and main.effects._plumes[-1].how == FirePlume.SIZES[Knockout.NORMAL], e)
	while main.world.fighters[2].state in ["gone", "revive"]:
		main.world.fighters[2].state_frame += 5
		await physics_frame
	e = await _fall(2)
	check("the second one is", e.last and main.effects._plumes[-1].how == FirePlume.SIZES[Knockout.LAST], e)
	check("...and the match goes on", main.world.versus.phase == "play" and main.match_hud._held[2] == 0 and main.match_hud._lost[2].size == Knockout.LAST, main.world.versus.phase)
	await frames(8)
	check("the others can still be seen on their cards", main.match_hud._held[0] == 2 and main.match_hud._held[1] == 2, main.match_hud._held)


## Online the stock is gone some frames before the knockout is certain.
func _online_wait() -> void:
	await _begin(2)
	var hud = main.match_hud
	main.world.versus.stocks[1] = 2
	await frames(6)
	check("a stock that is not certainly lost stays on the card", hud._held[1] == 3 and hud._lost[1].is_empty(), hud._held)
	main.world.versus.stocks[1] = 3
	await frames(2)
	check("...and if it was a mistake nothing has happened", hud._held[1] == 3 and hud._missing[1] == 0)
	main.world.versus.stocks[1] = 2
	await frames(hud.MOST_WAIT + 3)
	check("one that goes without a knockout is taken away quietly", hud._held[1] == 2 and hud._lost[1].is_empty(), hud._held)


## More stocks than there is room for are a number, and in an endless match there are none.
func _many_stocks() -> void:
	for q in [[9, "nine stocks"], [0, "endless"]]:
		await _begin(2, q[0])
		await _fall(1)
		await frames(20)
		check("%s: the card is struck, and nothing goes wrong" % q[1], not main.match_hud._lost[1].is_empty() and main.match_hud._held[1] == (8 if q[0] else main.world.versus.stocks[1]), main.match_hud._held)
	main.rules.stocks = 3
