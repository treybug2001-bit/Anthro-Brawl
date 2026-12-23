extends SceneTree
## Takes the pictures of the stages for the stage select, models/<id>_card.png. Run it when a stage looks different,
## and let Godot import them after:
##   Godot --path . --resolution 1600x900 --script res://art/stage_cards.gd
##   Godot --headless --path . --import

var main


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.choices_path = ""
	root.add_child(main)
	_take.call_deferred()


func _take() -> void:
	main.menus.close()
	for id in main.data.settings.stages:
		main.show_stage(id)
		for i in 400:
			# The platforms somewhere on their way.
			main.world.step([])
		await _frames(70)
		main.set_process(false)
		var wide: float = main.world.surfaces[0].right * 2.0
		main.camera_rig.height = wide * 0.98
		main.camera_rig.center = Vector2(0, wide * 0.17)
		main._aim_camera()
		await _frames(5)
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.resize(480, 270, Image.INTERPOLATE_LANCZOS)
		picture.save_png("res://models/%s_card.png" % id)
		print("models/%s_card.png" % id)
		main.set_process(true)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
