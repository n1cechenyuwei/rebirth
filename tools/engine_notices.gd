extends SceneTree
## Export the notices of the same Godot build used to package the game.

func _initialize() -> void:
	var target := OS.get_cmdline_user_args()[0]
	var file := FileAccess.open(target, FileAccess.WRITE)
	if not file:
		push_error("Cannot write engine notices: " + target)
		quit(1)
		return

	file.store_line("Godot Engine    https://godotengine.org/")
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line("\n" + component.name)
		for part in component.parts:
			for line in part.copyright:
				file.store_line("  Copyright (c) " + line)
			file.store_line("  License: " + part.license)
	var licenses := Engine.get_license_info()
	for key in licenses:
		file.store_line("\n" + key + "\n" + licenses[key])
	file.close()
	quit()
