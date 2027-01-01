extends SceneTree
## Opens the game right before one round of Survival, to try it without surviving all those before it.
## Godot.exe --path . --script res://tools/survival_round.gd -- flak 6 40
## Fighter (flak, halvard, talon, yuzu, bruno, trotter), the number of the round, and the damage he already has.
## Without any: flak, round 5, unhurt. Nothing of it is kept: your own run and your best results stay as they are.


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
	solo.survival_kept = {}
	solo.begin_survival(who, 0)
	var s: Dictionary = solo.run.state
	s.round = clampi(int(args[1]) if args.size() > 1 else 5, 1, 999) - 1
	s.percent = clampf(float(args[2]) if args.size() > 2 else 0.0, 0.0, 999.0)
	s.next = solo.run.next_from("")
	main.menus.survival_screens.to_round()
