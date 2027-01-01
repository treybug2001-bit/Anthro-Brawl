extends Node3D
## Short flashes for hits, blocks, grabs, clashes and shines, stars around the dizzy, and fire
## for knockouts. Decoration only.

const FirePlume := preload("res://view/fire_plume.gd")
const Knockout := preload("res://view/knockout.gd")
const SmokePuff := preload("res://view/smoke_puff.gd")
const Burner := preload("res://view/burner.gd")
const Gale := preload("res://view/gale.gd")
const WarEagle := preload("res://view/war_eagle.gd")
const Steam := preload("res://view/steam.gd")
const HitSparks := preload("res://view/hit_sparks.gd")
const Style := preload("res://view/style.gd")

const LIFE := 12

var main
var _sparks: Array = []
var hits := HitSparks.new()
var _meshes := {}

const BOLT_FRAMES := 16
const BOLT_COUNT := 9
## Red lightning around a hit that will probably KO: {at, angle, age}.
var _storms: Array = []
var _bolts := ImmediateMesh.new()
var _bolt_seed := -1
var _plumes: Array = []
static var _is_warm := false
var _puffs: Array = []

const DIZZY_STARS := 4
## From the beginning of the sound of a whip to its crack, in frames. See art/sound/make_beast.py.
const CRACK_AFTER := 3
## {fighter index: burner}, the fire around whoever is about to take off, or flying.
var _burners := {}
## The wind of every roll that is under way or dying down.
var _gales: Array = []
## {fighter index: eagle}, for whoever has a move with "effect": "eagle", until the last feather is gone.
var _eagles := {}
## {fighter index: steam}, for whoever has a move with "effect": "steam" or a full punch put away.
var _steams := {}
## {fighter index: which of his states was the last shine to flash}
var _shone := {}
## {fighter index: [which of his states it was, how many times something came or went]}, for moves with a "weapon".
var _pulled := {}
## {fighter index: [nodes]}, circling the heads of dizzy fighters.
var _dizzy := {}
## The hovering pads that bring fighters back in a match: {fighter index: {node, away}}
var _pads := {}
const PAD_LEAVES := 26


func _ready() -> void:
	_meshes.hit = _star(9, 0.42, Color(1.0, 0.86, 0.45))
	_meshes.heavy = _star(12, 0.30, Color(1.0, 0.55, 0.25))
	_meshes.clash = _star(6, 0.25, Color(0.85, 0.95, 1.0))
	_meshes.point = _star(6, 0.25, Color(0.80, 0.60, 1.0))
	_meshes.brass = _star(6, 0.25, Color(1.0, 0.80, 0.30))
	_meshes.gilt = _star(20, 0.97, Color(0.95, 0.55, 0.10), 0.80)
	_meshes.halo = _star(20, 0.97, Color(0.42, 0.10, 0.80), 0.80)
	# Yuzu's: pinker than the sword's.
	_meshes.spark = _star(6, 0.25, Color(1.0, 0.58, 0.95))
	_meshes.aura = _star(20, 0.97, Color(0.78, 0.06, 0.66), 0.80)
	_meshes.flash = _star(5, 0.34, Color(1.0, 0.66, 0.16))
	_meshes.blaze = _star(20, 0.97, Color(1.0, 0.36, 0.05), 0.84)
	_meshes.puff = _star(20, 0.97, Color(0.92, 0.95, 1.0), 0.90)
	_meshes.shine = _star(3, 1.0, Color(0.35, 0.75, 1.0), 0.72)
	_meshes.ring = _star(20, 0.97, Color(0.65, 0.88, 1.0), 0.86)
	_meshes.shard = _star(4, 0.32, Color(0.55, 0.82, 1.0))
	_meshes.grab = _star(8, 0.55, Color(1.0, 1.0, 1.0), 0.62)
	_meshes.steel = _star(8, 0.60, Color(0.92, 0.94, 1.0))
	_meshes.armor = _star(6, 0.88, Color(1.0, 0.78, 0.36), 0.78)
	# A thin ring of sound, and the small bang at the end of a whip.
	_meshes.roar = _star(28, 0.985, Color(1.0, 0.74, 0.40), 0.925)
	_meshes.crack = _star(8, 0.22, Color(1.0, 0.96, 0.84))
	_meshes.dizzy = _star(5, 0.45, Color(1.0, 0.86, 0.25))
	var node := MeshInstance3D.new()
	node.mesh = _bolts
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	# Over the sparks of the blow.
	mat.render_priority = 2
	node.material_override = mat
	add_child(node)
	hits.main = main
	add_child(hits)
	if not _is_warm:
		_warm_up()


## The graphics card gets to know a shader when it first draws with it, and the picture would stand still for that at the
## first knockout. So one burns as the game starts, a thousandth of its size, until it has been seen for some frames.
func _warm_up() -> void:
	var plume := FirePlume.new()
	add_child(plume)
	plume.start(main.to_world(0.0, 20.0), Vector2.RIGHT, main.world_scale() * 0.001, 0.0, Color.RED, Knockout.LAST)
	_plumes.append(plume)


## A flat star, or a hollow outline when hole is above 0.
func _star(points: int, inner: float, col: Color, hole := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points * 2
	for i in n:
		var p := Vector2.from_angle(TAU * i / n) * (1.0 if i % 2 == 0 else inner)
		var q := Vector2.from_angle(TAU * (i + 1) / n) * (1.0 if i % 2 == 1 else inner)
		for corner in [p, q, p * hole, q, q * hole, p * hole]:
			st.add_vertex(Vector3(corner.x, corner.y, 0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.set_material(mat)
	return st.commit()


func _spawn(kind: String, at: Vector2, size: float, life := LIFE) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[kind]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = main.to_world(at.x, at.y) + Vector3(0, 0, 0.9)
	node.rotation.z = main.world.frame * 0.7
	add_child(node)
	_sparks.append({"node": node, "age": 0, "life": life, "size": size * main.world_scale()})
	_shape(_sparks[-1])


func _shape(s: Dictionary) -> void:
	var t: float = float(s.age) / s.life
	s.node.scale = Vector3.ONE * s.size * (0.45 + 0.75 * sqrt(t))
	s.node.transparency = t * t


## One simulation frame has passed.
func tick() -> void:
	for s in _sparks:
		s.age += 1
		_shape(s)
		if s.age >= s.life:
			s.node.queue_free()
	_sparks = _sparks.filter(func(s): return s.age < s.life)
	hits.tick()
	for s in _storms:
		s.age += 1
	_storms = _storms.filter(func(s): return s.age < BOLT_FRAMES)
	for p in _plumes:
		p.tick()
		_is_warm = _is_warm or p.age > 20
		if p.is_over():
			p.queue_free()
	_plumes = _plumes.filter(func(p): return not p.is_over())
	for p in _puffs:
		p.tick()
		if p.age >= p.life:
			p.queue_free()
	_puffs = _puffs.filter(func(p): return p.age < p.life)
	for e in main.world.events:
		var at := Vector2(e.x, e.y)
		match e.type:
			"hit":
				_strike(e, at)
				if e.lethal:
					_storms.append({"at": at, "angle": way_of(e).angle(), "age": 0})
			"shield":
				_spawn("ring", at, 2.4 + e.damage * 0.16)
				_spawn("shard", at, 1.8 + e.damage * 0.10)
			"armor" when e.has("way"):
				# A boss feels it all the same, he only does not show it.
				hits.add(at, e.way, HitSparks.force_of(e.damage, false), e.damage, main.world.fighters[e.victim].hitlag, "brass" if e.sweet else "", e.sweet)
			"staggered":
				_spawn("gilt", at, 15.0, 22)
				_spawn("gilt", at, 9.0, 15)
				for i in 9:
					var way := Vector2.from_angle(TAU * i / 9.0 + 0.3)
					_spawn("brass", at + way * (6.0 + i % 3 * 2.5), 2.8, 18 + i % 3 * 4)
			"rage":
				_spawn("blaze", at, 17.0, 22)
				_spawn("blaze", at, 10.0, 15)
				_spawn("heavy", at, 9.0, 10)
			"armor":
				# It bounces off: a hard plate instead of a star.
				_spawn("armor", at, 4.4 + e.damage * 0.20, 14)
				_spawn("steel", at, 2.0 + e.damage * 0.10, 8)
			"shield_break":
				_spawn("ring", at, 15.0, 22)
				_spawn("ring", at, 9.0, 16)
				for i in 9:
					var way := Vector2.from_angle(TAU * i / 9.0 + 0.3)
					_spawn("shard", at + way * (5.0 + i % 3 * 2.0), 2.6, 18 + i % 3 * 3)
			"grab":
				_spawn("grab", at, 3.4)
			"escape":
				_spawn("grab", at, 5.0)
			"pummel":
				for f in main.world.fighters:
					if f.state == "held_hit" and f.x == e.x:
						hits.add(at, Vector2(-f.facing, 0.3), "light", e.damage, f.hitlag)
			"tech":
				# A bright ring where they catch themselves.
				var at_wall: float = -e.side * 3.0 if e.where == "wall" else 0.0
				var spot := at + Vector2(at_wall, {"floor": 0.5, "wall": 7.0, "ceiling": 15.0}[e.where])
				_spawn("ring", spot, 6.0, 14)
				_spawn("clash", spot, 3.6, 10)
			"bounce":
				_spawn("grab", at, 4.6)
			"clash", "blocked":
				_spawn("clash", at, 1.8 if e.get("small", false) else 4.0)
			"needle_ready":
				# At the hand as drawn, which is turned toward the camera a little.
				var hand: Vector3 = main.fighter_views[e.fighter].bone("hand.L").origin / main.world_scale()
				at = Vector2(hand.x, hand.y)
				_spawn("spark", at + Vector2(0.0, 2.5), 2.8 if e.full else 1.6, 11 if e.full else 7)
				if e.full:
					_spawn("aura", at + Vector2(0.0, 2.5), 2.6, 11)
			"wound":
				# A flash at the point of the sword each time the blow has got heavier.
				var view = main.fighter_views[e.fighter]
				if view.blade_light == null:
					# Or at his fist.
					var fist: Vector3 = view.bone("hand.R").origin / main.world_scale()
					at = Vector2(fist.x, fist.y)
					_spawn("brass", at, 5.6 if e.full else 1.8 + 0.25 * e.level, 11 if e.full else 5)
					_spawn("blaze", at, 6.8 if e.full else 2.0 + 0.25 * e.level, 13 if e.full else 6)
					continue
				var point: Vector3 = view.blade_light.at(1.0) / main.world_scale()
				at = Vector2(point.x, point.y)
				_spawn("point", at, 7.0 if e.full else 3.2 + 0.6 * e.level, 16 if e.full else 10)
				_spawn("halo", at, 8.0 if e.full else 2.6 + 0.6 * e.level, 18 if e.full else 10)
				if e.full:
					_spawn("halo", at, 4.6, 13)
			"counter":
				# The blow rings off the waiting sword.
				var blade: Vector3 = main.fighter_views[e.fighter].blade_light.at(0.45) / main.world_scale()
				at = Vector2(blade.x, blade.y)
				_spawn("halo", at, 7.5, 14)
				_spawn("point", at, 5.6, 13)
				_spawn("clash", at, 3.4, 10)
			"leap":
				var like: String = main.world.fighters[e.fighter].move.get("effect", "")
				_spawn("gilt" if like == "eagle" else "puff" if like in ["steam", "fist"] else "halo", at + Vector2(0.0, 1.5), 7.5, 14)
				_spawn("puff", at + Vector2(0.0, 1.0), 6.0, 12)
			"quake":
				_steam_of(main.world.fighters[e.fighter]).quake(at)
				_spawn("heavy", at + Vector2(0.0, 1.0), 5.5, 9)
			"pill_thrown":
				_spawn("puff", at, 3.4, 9)
			"pill_bounce":
				_spawn("puff", at - Vector2(0.0, 1.2), 2.2, 8)
			"pill_gone":
				_spawn("puff", at, 3.0, 9)
				_spawn("steel", at, 1.6, 6)
			"mash_lift":
				_spawn("puff", at + Vector2(0.0, 1.0), 6.5, 11)
			"needle_stuck":
				_spawn("clash", at, 1.5, 7)
			"needle_gone":
				_spawn("spark", at, 1.0, 7)
			"shot":
				_spawn("flash", at + Vector2(e.side * 1.6, 0.0), 3.0, 3)
				_spawn("hit", at + Vector2(e.side * 0.8, 0.0), 1.7, 2)
			"graze", "bullet_stuck":
				_spawn("flash", at, 1.9, 7)
				_spawn("hit", at, 1.0, 5)
			"bullet_gone":
				_spawn("flash", at, 0.8, 6)
			"reflect":
				_spawn("shine", at, 3.4, 10)
				_spawn("ring", at, 3.0, 12)
			"rush":
				# He may have hit or landed on that same frame, and be in another move already.
				if main.world.fighters[e.fighter].move.get("rush", {}).has("aim_clip"):
					_spawn("blaze", at, 11.0, 16)
					_spawn("heavy", at, 8.0, 9)
			"vanish_out", "quit":
				_puff(at, e.radius, 42, 1.0, 0.8)
			"vanish_in":
				# Behind him, so that he steps out of it.
				_puff(at, 9.0, 30, 0.7, -0.7)
			"target":
				_spawn("hit", at, 4.6, 9)
				_spawn("ring", at, 7.5, 15)
			"ko":
				_burn(e, at)
	for f in main.world.fighters:
		# Online the first frames of it may have passed before the press arrived.
		if f.move_id == "shine" and f.state_frame in [1, 2, 3, 4, 5, 6] and f.pose.updated == main.world.frame and _shone.get(f.index, -1) != f.state_count:
			_shone[f.index] = f.state_count
			_spawn("shine", Vector2(f.x, f.y + 7.0), f.move.hitboxes[0].radius + 1.0, 9)
		if f.move.has("weapon"):
			_conjure(f)
		if f.character.has("whip") and f.pose.updated == main.world.frame:
			_resound(f)
	_circle_stars()
	_burn_around()
	_blow()
	_fly()
	_steam()
	_carry_back()
	hits.draw()


## A blow that landed.
func _strike(e: Dictionary, at: Vector2) -> void:
	var tint := ""
	if e.electric:
		# The end of a chain stings pink, what comes out of a palm is blue.
		tint = "volts" if main.world.fighters[e.attacker].move.get("effect", "") == "volts" else "sting"
	elif e.sweet:
		# The point of the blade is purple like the trail of the sword, a boot or fist caught just right is brass.
		tint = "point" if e.at == "tip" else "brass"
	hits.add(at, way_of(e), HitSparks.force_of(e.damage, e.tumble), e.damage, main.world.fighters[e.victim].hitlag, tint, e.sweet)


## Where a blow sends its victim.
static func way_of(e: Dictionary) -> Vector2:
	return Vector2(cos(deg_to_rad(e.angle)) * e.side, sin(deg_to_rad(e.angle)))


## Bruno's steam and dust.
func _steam() -> void:
	for f in main.world.fighters:
		if Steam.wanted(f):
			_steam_of(f)
	for index in _steams.keys():
		var steam = _steams[index]
		if not steam.fighter in main.world.fighters:
			steam.queue_free()
			_steams.erase(index)
			continue
		steam.tick()
		if steam.done() and not Steam.wanted(steam.fighter):
			steam.queue_free()
			_steams.erase(index)


func _steam_of(f) -> Node3D:
	if not _steams.has(f.index):
		var steam := Steam.new()
		steam.main = main
		steam.fighter = f
		add_child(steam)
		_steams[f.index] = steam
	return _steams[f.index]


## The golden eagle of Marshal Talon's specials.
func _fly() -> void:
	for f in main.world.fighters:
		if f.move.get("effect", "") == "eagle" and not _eagles.has(f.index):
			var eagle := WarEagle.new()
			eagle.main = main
			eagle.fighter = f
			add_child(eagle)
			_eagles[f.index] = eagle
	for index in _eagles.keys():
		var eagle = _eagles[index]
		if not eagle.fighter in main.world.fighters:
			eagle.queue_free()
			_eagles.erase(index)
			continue
		eagle.tick()
		if eagle.done() and eagle.fighter.move.get("effect", "") != "eagle":
			eagle.queue_free()
			_eagles.erase(index)


## A pad hangs under whoever comes back, and flies off once he has left it.
func _carry_back() -> void:
	for f in main.world.fighters:
		if f.state == "revive":
			if _pads.has(f.index) and _pads[f.index].away > 0:
				_pads[f.index].node.queue_free()
				_pads.erase(f.index)
			if not _pads.has(f.index):
				_pads[f.index] = {"node": _make_pad(main.color_of(f.index)), "away": 0}
			_pads[f.index].node.position = main.to_world(f.x, f.y - 0.4)
	for index in _pads.keys():
		var pad: Dictionary = _pads[index]
		if index < main.world.fighters.size() and main.world.fighters[index].state == "revive":
			continue
		pad.away += 1
		pad.node.position.y += 0.004 * pad.away
		pad.node.scale = Vector3.ONE * (1.0 - float(pad.away) / PAD_LEAVES)
		if pad.away >= PAD_LEAVES:
			pad.node.queue_free()
			_pads.erase(index)


## Dark metal with a glowing rim in the player's colour, and the beam it hovers on.
func _make_pad(col: Color) -> Node3D:
	var pad := Node3D.new()
	var plate := CylinderMesh.new()
	plate.top_radius = 0.62
	plate.bottom_radius = 0.40
	plate.height = 0.13
	var rim := TorusMesh.new()
	rim.inner_radius = 0.58
	rim.outer_radius = 0.67
	var beam := CylinderMesh.new()
	beam.top_radius = 0.34
	beam.bottom_radius = 0.05
	beam.height = 0.62
	for part in [[plate, -0.065, Color(0.20, 0.21, 0.29), 0.0, 1.0], [rim, 0.0, col, 1.8, 1.0], [beam, -0.44, col, 0.9, 0.30]]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(part[2], part[4])
		if part[3] > 0.0:
			mat.emission_enabled = true
			mat.emission = part[2]
			mat.emission_energy_multiplier = part[3]
		if part[4] < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			mat.metallic = 0.4
			mat.roughness = 0.4
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = mat
		node.position.y = part[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pad.add_child(node)
	add_child(pad)
	return pad


## Wind for a dash without fire. It starts as he winds up and lives on for a moment after he has stopped.
func _blow() -> void:
	for f in main.world.fighters:
		var r: Dictionary = f.move.get("rush", {})
		if not r.is_empty() and not r.has("aim_clip") and not f.move.has("effect") and f.state_frame < r.go_frame and not _gales.any(func(g): return g.fighter == f and g.fading < 0):
			var gale := Gale.new()
			gale.main = main
			gale.fighter = f
			add_child(gale)
			_gales.append(gale)
	for g in _gales:
		if g.fighter.hitlag == 0 or g.fighter.pose.updated == main.world.frame:
			g.tick()
	for g in _gales.filter(func(g): return g.done() or not g.fighter in main.world.fighters):
		g.queue_free()
		_gales.erase(g)


## Fire builds up around a fighter who winds up for a flight, and streams out behind him on the way.
func _burn_around() -> void:
	for f in main.world.fighters:
		var r: Dictionary = f.move.get("rush", {})
		var strength := 0.0
		var stream := Vector2.UP
		var flying: bool = r.has("aim_clip") and f.special.rushing > 0
		if flying:
			strength = 1.0
			stream = -f.special.way
		elif r.has("aim_clip") and f.state_frame < r.go_frame:
			strength = clampf((f.state_frame - 6.0) / (r.go_frame - 12.0), 0.0, 0.85)
		if strength > 0.0 and not _burners.has(f.index):
			_burners[f.index] = Burner.new()
			_burners[f.index].main = main
			_burners[f.index].fighter = f
			add_child(_burners[f.index])
		if _burners.has(f.index) and (f.hitlag == 0 or f.pose.updated == main.world.frame):
			_burners[f.index].tick(strength, stream, flying)
	for index in _burners.keys():
		if index >= main.world.fighters.size() or _burners[index].heat <= 0.0:
			_burners[index].queue_free()
			_burners.erase(index)


## What he hits with comes out of nowhere in a small cloud, and leaves the same way.
func _conjure(f) -> void:
	var seen: Array = _pulled.get(f.index, [-1, 0])
	if seen[0] != f.state_count:
		seen = [f.state_count, 0]
	var due := int(f.state_frame >= f.move.weapon.out) + int(f.state_frame >= f.move.weapon.away)
	if due > seen[1]:
		# Chalk off his hands.
		var hands: Vector2 = (f.pose.point("hand.L") + f.pose.point("hand.R")) / 2.0
		_puff(Vector2(f.x + hands.x * f.facing, f.y + hands.y), 4.0, 14, 0.4, -0.75)
		_puffs[-1].tint(Color("8f8778"), Color("d6cebd"), Color("fffaf0"))
	_pulled[f.index] = [seen[0], maxi(due, seen[1])]


## The bang at the end of his whip, a moment after the sound of it has begun, and his voice, which can be seen.
func _resound(f) -> void:
	for s in f.move.get("sounds", []):
		if s[1] == "whip_crack" and f.state_frame == s[0] + CRACK_AFTER:
			var tip: Vector2 = f.pose.point("lash3")
			tip = Vector2(f.x + tip.x * f.facing, f.y + tip.y)
			_spawn("crack", tip, 5.2, 7)
			_spawn("roar", tip, 6.5, 11)
	var r: Dictionary = f.move.get("roar", {})
	if not r.is_empty() and f.state_frame >= r.from and f.state_frame <= r.until and (f.state_frame - int(r.from)) % 5 == 0:
		var jaws: Vector2 = f.pose.point("jaws")
		_spawn("roar", Vector2(f.x + jaws.x * f.facing, f.y + jaws.y), 30.0, 17)


func _puff(at: Vector2, radius: float, life: int, flash: float, depth: float) -> void:
	var puff := SmokePuff.new()
	add_child(puff)
	puff.start(main.to_world(at.x, at.y) + Vector3(0, 0, depth), radius * main.world_scale(), life, flash, main.world.frame % 97 * 0.37)
	_puffs.append(puff)


## Small stars run around the head of a dizzy fighter, and pass behind it.
func _circle_stars() -> void:
	for f in main.world.fighters:
		if f.state == "dizzy" and not _dizzy.has(f.index):
			_dizzy[f.index] = []
			for i in DIZZY_STARS:
				var node := MeshInstance3D.new()
				node.mesh = _meshes.dizzy
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
				_dizzy[f.index].append(node)
	for index in _dizzy.keys():
		var f = main.world.fighters[index] if index < main.world.fighters.size() else null
		if f == null or f.state != "dizzy":
			for node in _dizzy[index]:
				node.queue_free()
			_dizzy.erase(index)
			continue
		var head: Vector2 = f.body_point("skull")
		for i in DIZZY_STARS:
			var turn: float = main.world.frame * 0.09 + TAU * i / DIZZY_STARS
			var node: MeshInstance3D = _dizzy[index][i]
			var at: Vector3 = main.to_world(head.x + cos(turn) * 4.6, head.y + 3.4 + sin(turn) * 0.8)
			node.position = at + Vector3(0, 0, sin(turn) * 4.6 * main.world_scale())
			node.rotation.z = turn * 2.0
			node.scale = Vector3.ONE * 1.1 * main.world_scale()


## Fire shoots in from the blast line, straight across it but leaning toward the stage.
func _burn(e: Dictionary, at: Vector2) -> void:
	var middle := Vector2(0.0, 20.0) - at
	var plume := FirePlume.new()
	add_child(plume)
	plume.start(main.to_world(at.x, at.y), (Knockout.inward(at, main.world.blast) + middle.normalized() * 0.6).normalized(), main.world_scale(), main.world.frame * 0.37,
		main.color_of(e.victim), Knockout.size_of(e, main.world.blast), middle)
	_plumes.append(plume)


## The lightning jumps to a new shape a few times a second, also while time is slow.
func _process(_delta: float) -> void:
	var now := Engine.get_physics_frames() / 3
	if now == _bolt_seed or main.paused:
		return
	_bolt_seed = now
	_bolts.clear_surfaces()
	if _storms.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = now
	_bolts.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in _storms:
		var left: float = 1.0 - float(s.age) / BOLT_FRAMES
		for i in BOLT_COUNT:
			# The first bolts follow the launch, the rest burst out all around.
			var angle: float = s.angle + rng.randf_range(-0.22, 0.22) if i < 3 else TAU * (i + rng.randf()) / (BOLT_COUNT - 3)
			var length: float = rng.randf_range(15.0, 24.0) if i < 3 else rng.randf_range(7.0, 14.0)
			var path := _jagged(s.at, angle, length, rng)
			_ribbon(path, 2.3 * left, 0.95, Color(0.05, 0.0, 0.02))
			_ribbon(path, 1.2 * left, 1.0, Color(0.95, 0.02, 0.05))
			_ribbon(path, 0.3 * left, 1.05, Color(1.0, 0.72, 0.6))
	_bolts.surface_end()


func _jagged(from: Vector2, angle: float, length: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := 7
	var along := Vector2.from_angle(angle)
	for i in steps + 1:
		var t := float(i) / steps
		var off := rng.randf_range(-1.0, 1.0) * length * 0.13 if i > 0 and i < steps else 0.0
		out.append(from + along * (length * (0.12 + 0.88 * t)) + along.orthogonal() * off)
	return out


## Thickest in the middle, pointed at both ends.
func _ribbon(path: PackedVector2Array, width: float, depth: float, col: Color) -> void:
	var edges := []
	for i in path.size():
		var side := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized().orthogonal()
		var w := width * sin(PI * clampf((i + 0.35) / path.size(), 0.0, 1.0)) * 0.5
		edges.append([path[i] + side * w, path[i] - side * w])
	_bolts.surface_set_color(col)
	for i in edges.size() - 1:
		for p in [edges[i][0], edges[i][1], edges[i + 1][0], edges[i][1], edges[i + 1][1], edges[i + 1][0]]:
			_bolts.surface_add_vertex(main.to_world(p.x, p.y) + Vector3(0, 0, depth))
