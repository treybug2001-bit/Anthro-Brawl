extends "res://tests/base.gd"
## What the camera frames, without drawing anything. Both bodies must stay on screen,
## clear of the percents, from the hit to the blast line.

const CameraRig := preload("res://view/camera_rig.gd")
const FirePlume := preload("res://view/fire_plume.gd")

var rig
var g


func begin(ax: float, bx: float) -> void:
	fresh()
	g = w.add_fighter(GameData.load_character("halvard"))
	for q in [[f, ax], [g, bx]]:
		q[0].x = q[1]
		q[0].prev_x = q[1]
		q[0]._stand_on(0)
		q[0].prev_y = 0.0
		q[0]._set_state("wait", 0)
	rig = CameraRig.new(c, w.blast)
	watch(90, 60)


## One drawn frame. rate is how many are drawn each second, so 30 draws every other step.
func look(aspect := 16.0 / 9.0, delta := 1.0 / 60.0) -> void:
	var subjects := []
	for q in [f, g]:
		subjects.append(CameraRig.subject(q, Vector2(q.x, q.y)))
	rig.update(delta, subjects, null, aspect)


func watch(frames: int, rate := 60, aspect := 16.0 / 9.0) -> Dictionary:
	var out := {"lost": [], "tallest": 0.0, "fire": [], "biggest_step": 0.0, "past": 0.0, "gap": 0.0}
	for i in frames:
		w.step([Pad.new(), Pad.new()])
		rig.tick(w.events)
		for e in w.events:
			if e.type == "ko":
				out.fire.append([i, e])
				out.gap = maxf(out.gap, gap_to_edge(e, aspect))
		if rate == 30 and i % 2 == 1:
			continue
		var before: Rect2 = rig.view(aspect)
		look(aspect, 1.0 / rate)
		var seen: Rect2 = rig.view(aspect)
		out.tallest = maxf(out.tallest, seen.size.y)
		out.biggest_step = maxf(out.biggest_step, absf(seen.size.y - before.size.y))
		out.past = maxf(out.past, past_the_lines(seen, aspect))
		for q in [f, g]:
			var x: float = (q.x - seen.position.x) / seen.size.x
			var y: float = (q.y - seen.position.y) / seen.size.y
			var head: float = (q.y + 18.0 - seen.position.y) / seen.size.y
			# A fighter crossing a blast line leaves by the edge of the screen, and only there.
			var up_top: bool = seen.end.y > w.blast.top - 0.01
			var down_low: bool = seen.position.y < w.blast.bottom + 0.01
			if x < -0.001 or x > 1.001 or y < (-0.001 if down_low else 0.12) or y > 1.001 or (head > 0.99 and not up_top):
				out.lost.append([i, q.index, snappedf(x, 0.01), snappedf(y, 0.01)])
	return out


## How far the view reaches past the blast lines. Very wide screens may pass the side ones.
func past_the_lines(seen: Rect2, aspect: float) -> float:
	var over := maxf(w.blast.bottom - seen.position.y, seen.end.y - w.blast.top)
	if aspect <= 16.0 / 9.0 + 0.001:
		over = maxf(over, maxf(w.blast.left - seen.position.x, seen.end.x - w.blast.right))
	return over


## How far the spot of a knockout is from the nearest edge of the screen.
func gap_to_edge(e: Dictionary, aspect: float) -> float:
	var seen: Rect2 = rig.view(aspect)
	return minf(minf(absf(e.x - seen.position.x), absf(e.x - seen.end.x)), minf(absf(e.y - seen.position.y), absf(e.y - seen.end.y)))


func test_close_fighters_have_room() -> void:
	for x in [-50.0, 0.0, 50.0]:
		begin(x - 6.0, x + 6.0)
		var v: Rect2 = rig.view(16.0 / 9.0)
		check("side by side at %d: the view is at least 130 units tall" % x, v.size.y > 130.0, v.size)
		check("...with 70 above and 90 to each side", v.end.y > 70.0 and v.end.x - x > 90.0 and x - v.position.x > 90.0, v)
	begin(-60.0, 60.0)
	check("at opposite ends both still have room", rig.view(16.0 / 9.0).position.x < -84.0 and rig.view(16.0 / 9.0).end.x > 84.0, rig.view(16.0 / 9.0))


func test_launches_wide() -> void:
	launch_everywhere(16.0 / 9.0)


func test_launches_narrow() -> void:
	launch_everywhere(4.0 / 3.0)


func test_launches_ultrawide() -> void:
	launch_everywhere(21.0 / 9.0)


func launch_everywhere(aspect: float) -> void:
	for rate in [60, 30]:
		var lost := []
		var launches := 0
		var kos := 0
		var past := 0.0
		var gap := 0.0
		for who in [0, 1]:
			for angle in [0.0, 25.0, 45.0, 90.0, 135.0, 180.0, 200.0, 270.0]:
				for kb in [90.0, 150.0, 260.0]:
					begin(-20.0, 90.0 if angle >= 200.0 else -8.0)
					var victim = g if who == 1 else f
					if angle >= 200.0:
						victim.x = 90.0
						victim.y = 10.0
						victim._leave_ground()
						victim._set_state("fall", 0)
						watch(2, rate, aspect)
					victim.take_hit(kb, angle, 1, 6, false)
					var seen := watch(150, rate, aspect)
					launches += 1
					kos += seen.fire.size()
					past = maxf(past, seen.past)
					gap = maxf(gap, seen.gap)
					if not seen.lost.is_empty():
						lost.append([who, angle, kb, seen.lost[0]])
		check("%.2f wide, drawn %d times a second: nobody leaves the screen in %d launches, %d KOs" % [aspect, rate, launches, kos], lost.is_empty() and kos > 10, lost.slice(0, 5))
		check("...the view never passes the blast lines", past < 0.01, past)
		# On a very wide screen the fire still has to start off screen, which is all that shows.
		var most: float = 1.0 if aspect < 1.8 else FirePlume.OUTSIDE
		check("...and every KO is at the edge of the screen", gap < most, gap)


func test_opens_up_and_settles() -> void:
	begin(-8.0, 8.0)
	var still: float = rig.view(1.78).size.y
	g.take_hit(150.0, 40.0, 1, 6, false)
	var seen := watch(40)
	check("a launch opens the view", seen.tallest > still * 1.15, [still, seen.tallest])
	begin(-8.0, 8.0)
	var calm := watch(120)
	check("nothing moves while both stand still", calm.biggest_step < 0.01, calm.biggest_step)
	g.take_hit(30.0, 40.0, 1, 4, false)
	check("a light hit barely moves it", watch(60).tallest < still * 1.12, rig.view(1.78).size.y)
	begin(-8.0, 8.0)
	g.take_hit(260.0, 30.0, 1, 6, false)
	seen = watch(400)
	check("it closes in again afterward", absf(rig.view(1.78).size.y - still) < 12.0, [still, rig.view(1.78).size.y])


func test_ko_spot_stays_in_view() -> void:
	for angle in [30.0, 90.0, 150.0]:
		begin(-20.0, -8.0)
		g.take_hit(260.0, angle, 1, 6, false)
		var at := Vector2.INF
		for i in 200:
			w.step([Pad.new(), Pad.new()])
			rig.tick(w.events)
			look()
			for e in w.events:
				if e.type == "ko":
					at = Vector2(e.x, e.y)
			if at != Vector2.INF:
				break
		var on_line: bool = near(absf(at.x), 190.0) or near(at.y, 170.0) or near(at.y, -110.0)
		check("launch at %d: the KO spot is on the blast line" % angle, on_line, at)
		var worst := 0.0
		for i in 40:
			w.step([Pad.new(), Pad.new()])
			rig.tick(w.events)
			look()
			worst = maxf(worst, gap_to_edge({"x": at.x, "y": at.y}, 16.0 / 9.0))
		check("...and stays right at the edge of the screen while it burns", worst < 1.0, worst)


func test_the_winner_is_shown_large() -> void:
	for px in [-60.0, 0.0, 70.0]:
		begin(px, px + 20.0)
		for i in 100:
			rig.update(1.0 / 60.0, [CameraRig.subject(f, Vector2(f.x, f.y))], null, 16.0 / 9.0, true)
		var seen: Rect2 = rig.view(16.0 / 9.0)
		var feet: float = (f.y - seen.position.y) / seen.size.y
		var head: float = (f.y + 18.0 - seen.position.y) / seen.size.y
		check("the camera moves in on whoever has won at %d" % px, seen.size.y < 80.0, seen.size.y)
		check("...who stands above the percents and below the word", feet > 0.135 and head < 0.5, [feet, head])
		check("...and never shows what lies behind the blast lines", past_the_lines(seen, 16.0 / 9.0) < 0.01, past_the_lines(seen, 16.0 / 9.0))
