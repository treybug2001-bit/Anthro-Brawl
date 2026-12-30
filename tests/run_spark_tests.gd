extends SceneTree
## The sparks of blows in the real game: how hard, which way, when they open and when they fly apart.
##   Godot --headless --fixed-fps 60 --path . --script res://tests/run_spark_tests.gd

const Pad := preload("res://sim/pad.gd")
const HitSparks := preload("res://view/hit_sparks.gd")
const Effects := preload("res://view/effects.gd")
const A := 16

var main
var passed := 0
var failed := 0


## Presses what he is told, one pad a frame.
class Puppet:
	var pads := []
	func think(_w):
		return pads.pop_front() if not pads.is_empty() else Pad.new()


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
	await frames(10)
	main.menus.close()
	_force()
	_way()
	await _every_blow()
	await _a_spark_in_full()
	await _sweetspots()
	await _left_like_right()
	await _pummel()
	_quick_enough()
	main.queue_free()
	await frames(5)
	OS.delay_msec(200)
	await frames(2)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _force() -> void:
	check("a small blow is a light hit", HitSparks.force_of(4.0, false) == "light")
	check("a big one is a medium hit", HitSparks.force_of(14.0, false) == "medium")
	check("whatever launches gets the big burst", HitSparks.force_of(4.0, true) == "launch" and HitSparks.force_of(18.0, true) == "launch")
	var f: Dictionary = HitSparks.FORCE
	check("they look different, not only bigger", f.light.spikes < f.medium.spikes and f.medium.spikes < f.launch.spikes and f.light.frames < f.medium.frames and f.medium.frames < f.launch.frames, f)


func _way() -> void:
	for q in [[0.0, 1, Vector2.RIGHT], [0.0, -1, Vector2.LEFT], [90.0, 1, Vector2.UP * -1], [270.0, -1, Vector2.UP], [45.0, -1, Vector2(-1, 1).normalized()]]:
		var way: Vector2 = Effects.way_of({"angle": q[0], "side": q[1]})
		check("a blow at %d degrees to side %d points where it sends" % [q[0], q[1]], way.is_equal_approx(q[2]), way)


## A strikes B with this pad. Stops on the frame the blow lands.
func strike(a: String, b: String, gap: float, pad, percent := 0.0) -> Dictionary:
	main.begin_training(a, b)
	main.training.options.percent = percent
	await frames(5)
	var f = main.world.fighters[0]
	var g = main.world.fighters[1]
	for z in [f, g]:
		z._stand_on(0)
		z._set_state("wait", 0)
	f.x = 0.0
	g.x = gap
	f.facing = int(signf(gap))
	g.facing = -f.facing
	g.percent = percent
	var puppet := Puppet.new()
	main.cpus[0] = puppet
	await frames(5)
	for i in 2:
		puppet.pads.append(pad)
	for i in 60:
		await physics_frame
		for e in main.world.events:
			if e.type in ["hit", "pummel"] and not sparks().is_empty():
				return e
	return {}


func sparks() -> Array:
	return main.effects.hits.bursts


## Every corner of what is drawn in front, as [distance, direction] from the middle of the spark.
func corners(b: Dictionary) -> Array:
	var mesh: ArrayMesh = main.effects.hits.mesh
	var out := []
	for v in mesh.surface_get_arrays(mesh.get_surface_count() - 1)[Mesh.ARRAY_VERTEX]:
		var p: Vector2 = Vector2(v.x, v.y) - b.at
		out.append([p.length(), p.normalized()])
	return out


func _every_blow() -> void:
	for q in [["flak", "halvard", 9.0, Pad.make(0, 0, A), 0.0, "light"], ["flak", "halvard", 11.0, Pad.make(1, 0, A), 0.0, "medium"],
			["talon", "yuzu", 10.0, Pad.make(1, 0, A), 60.0, "launch"], ["trotter", "bruno", 9.0, Pad.make(1, 0, A), 0.0, "medium"]]:
		var e: Dictionary = await strike(q[0], q[1], q[2], q[3], q[4])
		var name_ := "%s on %s" % [q[0], q[1]]
		check("%s lands, and sparks once" % name_, not e.is_empty() and sparks().size() == 1, [e, sparks().size()])
		if e.is_empty():
			continue
		var b: Dictionary = sparks()[0]
		check("...as a %s hit" % q[5], b.force == q[5], [b.force, e.damage, e.tumble])
		check("...where it landed", b.at.is_equal_approx(Vector2(e.x, e.y)), [b.at, e])
		var g = main.world.fighters[1]
		check("...for as long as he is frozen", b.hold == g.hitlag and b.hold > 0, [b.hold, g.hitlag])
		var from := Vector2(g.x, g.y)
		while g.hitlag > 0:
			check_quiet("...and keeps together until then", HitSparks.gone_of(b) == 0.0, [b.age, b.hold])
			await physics_frame
		for i in 3:
			await physics_frame
		check("...then flies apart as he takes off", HitSparks.gone_of(b) > 0.0 and Vector2(g.x, g.y).distance_to(from) > 0.5, [b.age, b.hold, Vector2(g.x, g.y) - from])
		if q[5] == "launch":
			check("...the same way as he goes", (Vector2(g.x, g.y) - from).normalized().dot(b.way) > 0.9, [Vector2(g.x, g.y) - from, b.way])
			check("...with a ring around his way", main.effects.hits.mesh.get_surface_count() == 2)
		for i in 12:
			await physics_frame
		check("...and nothing is left of it", sparks().is_empty() and main.effects.hits.mesh.get_surface_count() == 0, sparks())


var _told := {}
func check_quiet(what: String, ok: bool, got = "") -> void:
	if not ok or not _told.has(what):
		_told[what] = true
		check(what, ok, got)


func _a_spark_in_full() -> void:
	await strike("talon", "yuzu", 10.0, Pad.make(1, 0, A), 60.0)
	var b: Dictionary = sparks()[0]
	check("the first frame is a full star", corners(b).any(func(c): return c[0] < 0.01))
	while b.age < 4:
		await physics_frame
	var all := corners(b)
	var nearest: float = all.map(func(c): return c[0]).min()
	check("after four frames the middle is open, and the fighters can be seen", nearest > b.size * 0.2, [nearest, b.size])
	all.sort_custom(func(p, q): return p[0] > q[0])
	check("the longest spike shows the way", all[0][1].dot(b.way) > 0.85, [all[0], b.way])
	var back: float = all.filter(func(c): return c[1].dot(b.way) < -0.5).map(func(c): return c[0]).max()
	check("...and those behind are shorter", back < all[0][0] * 0.75, [back, all[0][0]])


func _sweetspots() -> void:
	await strike("halvard", "flak", 24.0, Pad.make(1, 0, A))
	var b: Dictionary = sparks()[0]
	check("the tip of the sword sparks purple", b.tint == HitSparks._lit(HitSparks.TINTS.point, HitSparks.TINT_BRIGHT) and b.ring, b)
	var wide := HitSparks.RING_WIDE
	check("...in a thin ring that is gone before he is", wide <= 0.12 and HitSparks.RING_FRAMES < b.hold + HitSparks.FORCE[b.force].frames, b)
	await strike("trotter", "bruno", 9.0, Pad.make(1, 0, A))
	check("Trotter's palm sparks blue", sparks()[0].tint == HitSparks._lit(HitSparks.TINTS.volts, HitSparks.TINT_BRIGHT), sparks())


## The same blow to the other side is the same spark, turned around.
func _left_like_right() -> void:
	await strike("flak", "halvard", 11.0, Pad.make(1, 0, A))
	var right: Vector2 = sparks()[0].way
	await strike("flak", "halvard", -11.0, Pad.make(-1, 0, A))
	var left: Vector2 = sparks()[0].way
	check("to the left it points to the left", left.is_equal_approx(Vector2(-right.x, right.y)) and right.x > 0.0, [left, right])


func _pummel() -> void:
	main.begin_training("flak", "halvard")
	await frames(5)
	main.effects.hits.bursts.clear()
	var f = main.world.fighters[1]
	f.state = "held_hit"
	f.hitlag = 4
	f.facing = -1
	main.world.events.assign([{"type": "pummel", "x": f.x, "y": f.y + 7.0, "damage": 3.0}])
	main.effects.tick()
	check("a pummel is a light hit away from who does it", sparks().size() == 1 and sparks()[0].force == "light" and sparks()[0].way.x > 0.0 and sparks()[0].hold == 4, sparks())
	main.world.events.clear()


## Eight launches at once are more than four fighters can manage.
func _quick_enough() -> void:
	var hits = main.effects.hits
	hits.bursts.clear()
	for i in 8:
		hits.add(Vector2(i, 10.0), Vector2(1, 1), "launch", 20.0, 2, "brass", true)
	for i in 4:
		hits.tick()
	var best := INF
	for i in 20:
		var from := Time.get_ticks_usec()
		hits.draw()
		best = minf(best, Time.get_ticks_usec() - from)
	print("  eight launches at once take %.2f ms to draw" % (best / 1000.0))
	check("sparks take a small part of a frame", best < 8000.0, best)
	hits.bursts.clear()
