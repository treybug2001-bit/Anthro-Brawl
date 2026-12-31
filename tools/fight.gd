extends SceneTree
## Lets the computer play itself and counts who wins, to judge the balance. All pairings, all stages.
## Godot_console.exe --headless --path . --script res://tools/fight.gd -- 9 60 1
## Level (1 to 9), seconds, and any number that makes it other matches. Several can run side by side with different numbers.
## A stage after that keeps them all there.

const GameData := preload("res://sim/game_data.gd")
const World := preload("res://sim/world.gd")
const Versus := preload("res://sim/versus.gd")
const Cpu := preload("res://sim/cpu.gd")
const LONGEST := 34000


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var level := int(a[0]) if a.size() > 0 else 9
	var until := Time.get_ticks_msec() + (int(a[1]) if a.size() > 1 else 60) * 1000
	var luck := (int(a[2]) if a.size() > 2 else 1) * 10000
	var d = GameData.new()
	d.load_all()
	var chars := {}
	for id in d.settings.roster:
		chars[id] = GameData.load_character(id)
	var stages: Array = [a[3]] if a.size() > 3 else d.settings.stages
	var pairs := []
	for i in d.settings.roster.size():
		for j in range(i + 1, d.settings.roster.size()):
			pairs.append([d.settings.roster[i], d.settings.roster[j]])
	# {name: [won, played, damage dealt, knockouts, own falls]}
	var sums := {}
	var game := 0
	while Time.get_ticks_msec() < until:
		var pair: Array = pairs[(luck + game) % pairs.size()].duplicate()
		var name := "%s against %s" % pair
		if (game / pairs.size()) % 2:
			pair.reverse()
		d.use_stage(stages[(luck + game / (pairs.size() * 2)) % stages.size()])
		var w = World.new(d)
		for id in pair:
			w.add_fighter(chars[id])
		w.versus = Versus.new(w, d.rules)
		var minds := [Cpu.new(0, level, luck + game), Cpu.new(1, level, luck + game + 5000)]
		while w.versus.phase != "over" and w.frame < LONGEST:
			w.step([minds[0].think(w), minds[1].think(w)])
		var tally: Array = w.versus.tally
		for i in 2:
			_add(sums, pair[i], [int(w.versus.winner == i), 1, tally[i].dealt, tally[i].kos, tally[i].selfs])
			if name.begins_with(pair[i]):
				_add(sums, name, [int(w.versus.winner == i), 1, tally[i].dealt, tally[i].kos, tally[i].selfs])
		game += 1
	for name in sums:
		var s: Array = sums[name]
		print("%-28s wins %3d%% of %3d   damage for a knockout %3d   own falls per match %.2f" % [name, 100 * s[0] / s[1], s[1], s[2] / maxi(s[3], 1), float(s[4]) / s[1]])
	quit()


func _add(sums: Dictionary, name: String, these: Array) -> void:
	if not sums.has(name):
		sums[name] = [0, 0, 0.0, 0, 0]
	for i in these.size():
		sums[name][i] += these[i]
