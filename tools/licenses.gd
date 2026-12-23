extends SceneTree
## Writes the licenses that have to come along with every copy of the game: those of the Godot engine and what is in it.
##   Godot --headless --path . --script res://tools/licenses.gd -- build/LICENSES.txt

func _initialize() -> void:
	var out := "Anthro Brawl is made with the Godot Engine, https://godotengine.org\n\n" + Engine.get_license_text() + "\n\nParts of the engine by others\n"
	for part in Engine.get_copyright_info():
		out += "\n" + part.name + "\n"
		for piece in part.parts:
			for who in piece.copyright:
				out += "    Copyright (c) " + who + "\n"
			out += "    License: " + piece.license + "\n"
	var texts := Engine.get_license_info()
	for name in texts:
		out += "\n\n---- " + name + " ----\n\n" + texts[name] + "\n"
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(out.replace("\r", "").replace("\n", "\r\n"))
	quit()
