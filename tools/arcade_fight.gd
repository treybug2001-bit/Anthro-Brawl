extends SceneTree
## Opens the game right before one fight of an Arcade run, to try it without winning all those before it.
## Godot.exe --path . --script res://tools/arcade_fight.gd -- flak normal 7
## Fighter (flak, halvard, talon, yuzu, bruno, trotter), difficulty (easy, normal, hard, brutal) and the number of the fight.
## Without any: flak, normal, and the last one. Nothing of it is kept: your own run and your best scores stay as they are.


func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_begin.call_deferred(main)


func _begin(main) -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var solo = main.solo
	var who := args[0] if args.size() > 0 else "flak"
	if not who in main.data.settings.roster:
		print("There is no fighter called ", who, ". There are ", ", ".join(main.data.settings.roster))
		who = "flak"
	solo.path = ""
	solo.kept = {}
	if args.size() > 1:
		if solo.how.difficulties.any(func(d): return d.id == args[1]):
			solo.difficulty = args[1]
		else:
			print("There is no difficulty called ", args[1], ". There are ", ", ".join(solo.how.difficulties.map(func(d): return d.id)))
	else:
		solo.difficulty = "normal"
	solo.begin(who, 0)
	var many: int = solo.how.fights.size()
	solo.run.state.fight = clampi(int(args[2]) if args.size() > 2 else many, 1, many) - 1
	main.menus.run_screens.to_map()
