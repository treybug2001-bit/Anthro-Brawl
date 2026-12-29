extends SceneTree
## Makes every sound of the game out of noise and tones and writes them to sounds/. Run it from the project:
##   godot --headless --path . --script res://art/sound/make_sounds.gd
## Any file there can be replaced by a recording with the same name.

const RATE := 44100
var rng := RandomNumberGenerator.new()


## An empty piece of sound this long.
func still(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## Up in `attack` seconds, then dying away over about `decay` seconds.
func fade(t: float, attack: float, decay: float) -> float:
	return minf(t / attack, 1.0) * exp(-maxf(t - attack, 0.0) * 4.0 / decay)


## A drum: a sine that falls from one pitch to another.
func thump(into: PackedFloat32Array, high: float, low: float, decay: float, gain: float, at := 0.0) -> PackedFloat32Array:
	var phase := 0.0
	var from := int(at * RATE)
	for i in range(from, into.size()):
		var t := float(i - from) / RATE
		phase += TAU * (low + (high - low) * exp(-t * 28.0)) / RATE
		into[i] += sin(phase) * fade(t, 0.0015, decay) * gain
	return into


## Noise through a filter that moves from one frequency over a middle one to a last one. `narrow` 0.1 whistles, 1 is wide.
## A swell rises and falls over its length, otherwise it bursts and dies away.
func hiss(into: PackedFloat32Array, path: Array, length: float, gain: float, narrow := 0.7, at := 0.0, swell := false) -> PackedFloat32Array:
	var low := 0.0
	var band := 0.0
	var from := int(at * RATE)
	for i in range(from, mini(into.size(), from + int(length * RATE * (1.0 if swell else 1.6)))):
		var t := float(i - from) / RATE
		var u := minf(t / length, 1.0)
		var f: float = lerpf(path[0], path[1], u * 2.0) if u < 0.5 else lerpf(path[1], path[2], u * 2.0 - 1.0)
		var g := 2.0 * sin(PI * minf(f, RATE / 7.0) / RATE)
		low += g * band
		band += g * (rng.randf_range(-1.0, 1.0) - low - narrow * band)
		var loud := pow(sin(PI * u), 1.6) if swell else fade(t, 0.001, length)
		into[i] += band * loud * gain
	return into


## Ringing metal or glass: tones that do not belong together, the high ones gone first.
func ring(into: PackedFloat32Array, base: float, ratios: Array, decay: float, gain: float, at := 0.0) -> PackedFloat32Array:
	var from := int(at * RATE)
	for n in ratios.size():
		var step: float = TAU * base * ratios[n] / RATE
		var phase := rng.randf() * TAU
		var own := decay / (1.0 + n * 0.45)
		for i in range(from, into.size()):
			var t := float(i - from) / RATE
			into[i] += sin(phase + step * (i - from)) * fade(t, 0.001, own) * gain / (1.0 + n * 0.5)
	return into


## A tone that slides, with some edge to it.
func tone(into: PackedFloat32Array, from_hz: float, to_hz: float, length: float, gain: float, edge := 0.0, at := 0.0, attack := 0.004) -> PackedFloat32Array:
	var phase := 0.0
	var from := int(at * RATE)
	for i in range(from, mini(into.size(), from + int(length * RATE * 1.5))):
		var t := float(i - from) / RATE
		phase += TAU * lerpf(from_hz, to_hz, minf(t / length, 1.0)) / RATE
		var s := sin(phase) + edge * (sin(phase * 2.0) * 0.6 + sin(phase * 3.0) * 0.4)
		into[i] += s * fade(t, attack, length) * gain
	return into


## Hard and buzzing, as if it were too loud for the speaker.
func crush(s: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	for i in s.size():
		s[i] = tanh(s[i] * drive)
	return s


## A short echo of the room.
func room(s: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	for d in [[0.029, 1.0], [0.043, 0.8], [0.067, 0.6], [0.101, 0.45]]:
		var step := int(d[0] * RATE)
		for i in range(step, s.size()):
			s[i] += s[i - step] * gain * d[1] * 0.4
	return s


## Even loudness, no hum below hearing, no click at the end, then 16 bits.
func keep(name: String, s: PackedFloat32Array, peak := 0.9) -> void:
	var slow := 0.0
	var most := 0.0001
	for i in s.size():
		slow += (s[i] - slow) * 0.0025
		s[i] -= slow
		s[i] *= minf(float(s.size() - i) / (0.012 * RATE), 1.0)
		most = maxf(most, absf(s[i]))
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(s[i] / most * peak * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.save_to_wav("res://sounds/%s.wav" % name)


const METAL := [1.0, 1.52, 2.17, 2.83, 3.61, 4.42]
const BELL := [1.0, 2.0, 2.76, 4.1, 5.4]
const GLASS := [1.0, 1.31, 1.83, 2.41, 3.07, 3.9]


func _initialize() -> void:
	rng.seed = 4
	# Swings
	keep("swing_light", hiss(still(0.17), [700, 2300, 900], 0.16, 1.0, 0.55, 0.0, true), 0.5)
	keep("swing_heavy", hiss(hiss(still(0.32), [260, 1100, 300], 0.30, 1.0, 0.5, 0.0, true), [900, 2600, 700], 0.24, 0.35, 0.6, 0.04, true), 0.7)
	keep("swing_sword", ring(hiss(still(0.26), [1900, 5200, 2300], 0.22, 1.0, 0.45, 0.0, true), 3100, [1.0, 1.41], 0.20, 0.03, 0.05), 0.5)
	keep("wing", hiss(hiss(still(0.36), [150, 620, 180], 0.32, 1.0, 0.5, 0.0, true), [700, 1500, 600], 0.2, 0.25, 0.8, 0.08, true), 0.75)
	# Hits
	keep("hit_light", crush(hiss(thump(still(0.16), 260, 95, 0.09, 1.0), [2600, 1500, 700], 0.05, 1.1, 1.0), 1.6), 0.7)
	keep("hit_medium", crush(hiss(thump(still(0.26), 210, 68, 0.15, 1.2), [2200, 1100, 500], 0.08, 1.2, 1.0), 2.0), 0.85)
	keep("hit_heavy", room(crush(hiss(hiss(thump(still(0.55), 190, 46, 0.30, 1.5), [3200, 1400, 400], 0.12, 1.3, 1.0), [600, 300, 160], 0.26, 0.9, 1.0), 2.6), 0.35), 0.95)
	keep("hit_final", room(crush(hiss(hiss(thump(thump(still(1.3), 230, 36, 0.75, 1.7), 90, 30, 0.9, 0.9, 0.05), [4200, 1600, 300], 0.16, 1.4, 1.0), [500, 260, 110], 0.8, 1.0, 1.0), 3.0), 0.6), 1.0)
	keep("hit_slash", crush(ring(hiss(thump(still(0.34), 170, 70, 0.10, 0.8), [5200, 3300, 1400], 0.07, 1.5, 0.8), 2150, METAL, 0.17, 0.16), 1.7), 0.8)
	keep("hit_tip", room(crush(ring(ring(hiss(thump(still(0.75), 200, 52, 0.22, 1.2), [6200, 3600, 1200], 0.08, 1.5, 0.8), 1780, METAL, 0.42, 0.22), 3560, [1.0, 1.5], 0.5, 0.10), 1.9), 0.3), 0.95)
	var zap := still(0.32)
	for i in zap.size():
		var t := float(i) / RATE
		var buzz := 1.0 if fmod(t * 118.0, 1.0) < 0.35 else -0.4
		zap[i] = buzz * rng.randf_range(0.2, 1.0) * fade(t, 0.002, 0.22)
	keep("hit_electric", crush(ring(thump(zap, 180, 60, 0.1, 0.7), 2900, [1.0, 1.37], 0.12, 0.2), 1.5), 0.7)
	# Shields, clashes and grabs
	keep("shield_on", tone(tone(still(0.16), 330, 520, 0.12, 0.7), 660, 1040, 0.10, 0.3), 0.32)
	keep("shield_hit", hiss(ring(thump(still(0.26), 240, 120, 0.12, 1.0), 610, GLASS, 0.15, 0.30), [1400, 900, 500], 0.05, 0.7), 0.7)
	var broken := ring(thump(still(1.2), 200, 40, 0.5, 1.4), 1240, GLASS, 0.5, 0.35)
	for i in 26:
		broken = ring(broken, rng.randf_range(1900, 6200), [1.0, 1.4], rng.randf_range(0.05, 0.22), 0.22, 0.02 + rng.randf() * rng.randf() * 0.7)
	keep("shield_break", crush(hiss(broken, [5000, 2600, 1200], 0.3, 0.9, 0.9), 1.5), 0.95)
	keep("clash", room(ring(hiss(still(0.55), [6000, 4200, 2600], 0.05, 1.0, 0.8), 1420, METAL, 0.32, 0.5), 0.2), 0.75)
	keep("grab", hiss(hiss(thump(still(0.2), 150, 80, 0.09, 1.0), [900, 500, 300], 0.07, 1.4, 0.9), [2400, 1300, 800], 0.05, 0.5, 0.9, 0.045), 0.6)
	keep("escape", hiss(tone(still(0.2), 300, 760, 0.14, 0.5), [1200, 2600, 1200], 0.14, 0.8, 0.6, 0.0, true), 0.5)
	# Feet
	keep("jump", hiss(thump(still(0.15), 130, 190, 0.07, 0.5), [500, 1500, 900], 0.13, 0.9, 0.7, 0.0, true), 0.36)
	keep("air_jump", hiss(still(0.22), [500, 1900, 800], 0.20, 1.0, 0.5, 0.0, true), 0.42)
	keep("land", hiss(thump(still(0.12), 130, 70, 0.07, 1.0), [700, 420, 260], 0.05, 0.9), 0.42)
	keep("land_heavy", hiss(thump(still(0.24), 120, 48, 0.14, 1.2), [600, 320, 180], 0.10, 1.0), 0.6)
	keep("knockdown", room(hiss(thump(still(0.34), 140, 44, 0.18, 1.3), [900, 420, 200], 0.12, 1.2), 0.2), 0.75)
	keep("step", hiss(thump(still(0.07), 150, 90, 0.035, 0.7), [1100, 700, 500], 0.025, 0.8), 0.20)
	keep("dash", hiss(hiss(still(0.17), [600, 1500, 500], 0.15, 1.0, 0.6, 0.0, true), [2600, 1800, 1200], 0.05, 0.4), 0.34)
	keep("tech", ring(hiss(thump(still(0.26), 260, 130, 0.07, 1.0), [3800, 2200, 1300], 0.04, 1.2), 1650, [1.0, 1.5, 2.0], 0.16, 0.25), 0.6)
	# Special moves
	keep("shine", crush(ring(tone(tone(still(0.24), 900, 2500, 0.13, 0.9, 0.4), 1350, 3750, 0.10, 0.4), 2700, [1.0, 1.5], 0.16, 0.2), 1.4), 0.6)
	keep("reflect", ring(tone(still(0.36), 1500, 3300, 0.10, 0.8, 0.3), 3300, BELL, 0.28, 0.35), 0.65)
	keep("shot", crush(hiss(hiss(thump(still(0.2), 320, 80, 0.06, 1.2), [5200, 2400, 900], 0.045, 1.5, 1.0), [900, 500, 300], 0.10, 0.6), 2.2), 0.6)
	keep("needle", hiss(ring(still(0.12), 4300, [1.0, 1.3], 0.06, 0.25), [4200, 6400, 4800], 0.09, 0.9, 0.35, 0.0, true), 0.42)
	keep("needle_ready", ring(still(0.12), 3400, [1.0, 1.52, 2.1], 0.09, 0.8), 0.26)
	keep("tick", ring(hiss(still(0.07), [4200, 3000, 2200], 0.02, 0.7), 2600, [1.0, 1.7], 0.04, 0.6), 0.34)
	var links := still(0.42)
	for i in 11:
		links = ring(links, rng.randf_range(1500, 3100), [1.0, 1.61, 2.3], 0.045, 0.5, i * 0.032 + rng.randf() * 0.012)
	keep("chain", hiss(links, [900, 2600, 1100], 0.36, 0.5, 0.5, 0.0, true), 0.5)
	keep("vanish", hiss(thump(still(0.55), 120, 50, 0.2, 0.8), [2400, 900, 260], 0.42, 1.4, 0.8), 0.75)
	keep("appear", hiss(thump(still(0.34), 100, 60, 0.12, 0.6), [300, 1300, 500], 0.28, 1.0, 0.7, 0.0, true), 0.6)
	keep("wind_up", crush(hiss(tone(still(0.75), 70, 210, 0.68, 0.6, 0.6, 0.0, 0.5), [180, 700, 1500], 0.72, 0.9, 0.8, 0.0, true), 1.3), 0.6)
	keep("burst", crush(hiss(hiss(thump(still(0.9), 160, 40, 0.4, 1.2), [1600, 900, 300], 0.6, 1.2, 0.9), [3500, 1800, 700], 0.2, 0.7), 1.9), 0.9)
	keep("gale", hiss(hiss(still(0.62), [350, 1500, 420], 0.58, 1.0, 0.35, 0.0, true), [1200, 3300, 1400], 0.5, 0.4, 0.4, 0.05, true), 0.7)
	keep("wound", ring(tone(still(0.3), 520, 780, 0.12, 0.7, 0.2), 1560, [1.0, 1.5], 0.18, 0.25), 0.42)
	keep("wound_full", ring(tone(tone(still(0.7), 780, 1170, 0.18, 0.7, 0.3), 1170, 1560, 0.3, 0.5, 0.2, 0.08), 2340, BELL, 0.5, 0.3), 0.6)
	keep("counter", room(ring(ring(still(0.9), 980, BELL, 0.6, 0.6), 1470, METAL, 0.4, 0.3), 0.3), 0.8)
	keep("leap", hiss(ring(still(0.42), 2600, [1.0, 1.41], 0.3, 0.05), [900, 3600, 2400], 0.38, 1.0, 0.4, 0.0, true), 0.65)
	var cry := still(0.72)
	var phase := 0.0
	for i in cry.size():
		# An eagle's scream: a high tone that breaks and falls, rough with breath.
		var t := float(i) / RATE
		var hz := 2500.0 + 700.0 * sin(PI * minf(t / 0.22, 1.0)) - 1500.0 * maxf(t - 0.16, 0.0) + 60.0 * sin(TAU * 34.0 * t)
		phase += TAU * hz / RATE
		cry[i] = (sin(phase) + 0.5 * sin(phase * 0.5) + 0.35 * sin(phase * 2.0)) * (0.75 + 0.25 * rng.randf_range(-1.0, 1.0)) * minf(t / 0.03, 1.0) * exp(-maxf(t - 0.35, 0.0) * 9.0)
	keep("eagle", room(hiss(cry, [2600, 3400, 2200], 0.5, 0.35, 0.3, 0.0, true), 0.5), 0.55)
	keep("charge", tone(tone(still(0.9), 110, 330, 0.8, 0.8, 0.5, 0.0, 0.5), 220, 660, 0.8, 0.25, 0.2, 0.0, 0.5), 0.4)
	# The match
	keep("ko", room(crush(hiss(hiss(thump(thump(still(2.0), 210, 28, 1.1, 1.8), 70, 24, 1.4, 1.0, 0.06), [5200, 1500, 220], 1.1, 1.5, 1.0), [1500, 500, 140], 1.5, 0.9, 1.0), 2.6), 0.6), 1.0)
	keep("count", ring(thump(tone(still(0.3), 440, 440, 0.14, 0.7, 0.5), 200, 110, 0.12, 0.7), 1760, [1.0], 0.1, 0.1), 0.6)
	var go := still(0.95)
	for hz in [523.0, 659.0, 784.0, 1046.0]:
		go = tone(go, hz, hz, 0.55, 0.4, 0.5)
	keep("go", room(crush(hiss(thump(go, 220, 60, 0.3, 1.2), [4000, 2000, 900], 0.12, 0.8), 1.5), 0.3), 0.85)
	var over := still(2.2)
	for n in [[261.0, 0.0], [392.0, 0.0], [523.0, 0.0], [659.0, 0.10], [784.0, 0.20]]:
		over = tone(over, n[0], n[0], 1.2, 0.35, 0.5, n[1])
	keep("game", room(crush(hiss(thump(over, 190, 34, 0.9, 1.5), [5200, 2200, 500], 0.4, 0.9), 1.6), 0.5), 0.95)
	keep("revive", ring(tone(tone(still(0.9), 1046, 784, 0.5, 0.4, 0.1, 0.0, 0.08), 1568, 1175, 0.5, 0.25, 0.0, 0.05, 0.08), 2093, [1.0, 1.5], 0.6, 0.12), 0.4)
	keep("menu_move", tone(still(0.06), 620, 700, 0.03, 0.8, 0.4), 0.30)
	keep("menu_ok", tone(tone(still(0.2), 520, 520, 0.05, 0.7, 0.4), 780, 780, 0.11, 0.8, 0.4, 0.045), 0.45)
	keep("menu_back", tone(tone(still(0.18), 560, 560, 0.05, 0.7, 0.3), 370, 370, 0.09, 0.8, 0.3, 0.045), 0.38)
	keep("menu_pick", room(crush(ring(hiss(thump(still(0.5), 230, 60, 0.22, 1.3), [3800, 1700, 700], 0.09, 1.1), 880, [1.0, 1.5, 2.0], 0.3, 0.18), 1.9), 0.3), 0.8)
	# What Bruno hits people with: ash, sheet steel and twenty pounds of iron
	keep("hit_bat", room(crush(hiss(ring(ring(thump(still(0.42), 260, 74, 0.13, 1.3), 640, [1.0, 2.42, 3.9], 0.10, 0.75), 1510, [1.0, 1.7], 0.045, 0.6), [6800, 3600, 1300], 0.035, 1.7, 1.0), 2.4), 0.28), 0.95)
	keep("hit_chair", room(crush(hiss(ring(ring(thump(still(0.85), 210, 60, 0.18, 1.2), 430, METAL, 0.42, 0.42), 1130, [1.0, 1.37, 1.93, 2.71], 0.30, 0.26), [5600, 2600, 900], 0.07, 1.4, 0.9), 2.1), 0.32), 0.95)
	keep("hit_hammer", room(crush(hiss(ring(thump(thump(still(0.95), 170, 36, 0.42, 1.7), 88, 32, 0.5, 0.7, 0.02), 236, [1.0, 2.76, 5.4], 0.34, 0.34), [2600, 900, 260], 0.15, 1.4, 1.0), 2.6), 0.42), 1.0)
	var rattle := ring(hiss(still(0.32), [2400, 3400, 1800], 0.05, 0.6), 880, METAL, 0.10, 0.5)
	keep("chair_up", ring(rattle, 1210, METAL, 0.09, 0.6, 0.075), 0.32)
	var clatter := ring(hiss(thump(still(0.6), 170, 80, 0.08, 0.8), [3600, 2200, 900], 0.05, 0.8), 520, METAL, 0.26, 0.6)
	for at in [0.07, 0.125, 0.168, 0.2]:
		clatter = ring(clatter, 760.0 + at * 900.0, METAL, 0.07, 0.42 - at, at)
	keep("chair_down", room(clatter, 0.2), 0.45)
	keep("hammer_down", room(ring(hiss(thump(still(0.4), 120, 40, 0.17, 1.4), [700, 360, 180], 0.09, 1.1), 290, [1.0, 2.76], 0.12, 0.14), 0.2), 0.55)
	# Bruno's specials: a hoof on concrete, his nostrils, a pressure gauge and its whistle, a hand on an elbow, and the floor
	keep("scrape", crush(hiss(hiss(still(0.26), [420, 900, 300], 0.22, 1.2, 0.9, 0.0, true), [2600, 3600, 1500], 0.20, 0.5, 0.7, 0.02, true), 1.6), 0.5)
	keep("snort", hiss(hiss(tone(still(0.42), 105, 62, 0.30, 0.45, 0.9, 0.0, 0.02), [1500, 2400, 700], 0.17, 1.0, 0.8, 0.0, true), [1300, 2100, 600], 0.18, 0.9, 0.8, 0.16, true), 0.6)
	keep("pump", hiss(thump(still(0.20), 95, 165, 0.09, 1.1), [1800, 3400, 2400], 0.12, 0.40, 0.5, 0.03, true), 0.5)
	var toot := still(0.62)
	for hz in [932.0, 1109.0, 1397.0]:
		toot = tone(toot, hz * 0.97, hz, 0.34, 0.35, 0.25, 0.02, 0.03)
	keep("whistle", room(hiss(toot, [3200, 4600, 3000], 0.42, 0.55, 0.6, 0.0, true), 0.25), 0.5)
	keep("slap", hiss(hiss(thump(still(0.14), 340, 170, 0.04, 0.6), [3900, 2400, 1300], 0.030, 1.5, 0.9), [1900, 1200, 800], 0.05, 0.7, 0.9, 0.006), 0.55)
	keep("quake", room(crush(hiss(hiss(thump(thump(still(1.05), 150, 30, 0.55, 1.7), 74, 26, 0.7, 0.9, 0.03), [1700, 620, 180], 0.16, 1.3, 1.0), [420, 220, 110], 0.55, 0.8, 1.0), 2.4), 0.4), 0.95)
	# Dr. Trotter's: a capsule on the floor and popping, a sheet snapping open, and the current building up in his palm
	keep("pill_bounce", ring(tone(hiss(still(0.11), [3000, 1900, 1200], 0.018, 0.5), 620, 940, 0.05, 0.8, 0.1), 1870, [1.0, 1.52], 0.05, 0.25), 0.34)
	keep("pill_gone", hiss(tone(still(0.14), 980, 420, 0.05, 0.8, 0.2), [2600, 3800, 2400], 0.07, 0.5, 0.7), 0.30)
	keep("sheet", hiss(hiss(hiss(thump(still(0.46), 190, 90, 0.07, 0.6, 0.10), [420, 1500, 600], 0.24, 1.2, 0.8, 0.0, true), [1500, 900, 500], 0.07, 1.1, 0.9, 0.10), [900, 1700, 700], 0.20, 0.45, 0.8, 0.19, true), 0.6)
	var current := still(0.42)
	for i in current.size():
		var t := float(i) / RATE
		var buzz := 1.0 if fmod(t * (96.0 + 60.0 * t), 1.0) < 0.30 else -0.3
		current[i] = buzz * rng.randf_range(0.1, 1.0) * minf(t / 0.24, 1.0) * fade(maxf(t - 0.26, 0.0), 0.0, 0.07)
	keep("zap", ring(current, 3300, [1.0, 1.31], 0.10, 0.12, 0.24), 0.42)
	print("SOUNDS ", DirAccess.get_files_at("res://sounds").size())
	quit()
