extends SceneTree
## Export distribution notices from the same engine that built the game.

func _initialize() -> void:
	var output: String="res://build/windows/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var file: FileAccess=FileAccess.open(output+"LICENSES.txt",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("Sanctum of Ash\n\nGodot Engine\nhttps://godotengine.org/license/\n")
	file.store_line(Engine.get_license_text())
	for font: String in ["Cinzel","Alegreya"]:
		file.store_line("\n"+font+"\n")
		file.store_line(FileAccess.get_file_as_string("res://assets/fonts/"+font+"-OFL.txt"))
	file.store_line("\nGodot third-party components\n")
	for record: Dictionary in Engine.get_copyright_info():
		file.store_line("\n"+str(record.name))
		for part: Dictionary in record.parts:
			for line: String in part.copyright:
				file.store_line("  "+line)
			file.store_line("  "+part.license)
	var terms: Dictionary=Engine.get_license_info()
	for license_name: String in terms:
		file.store_line("\n"+license_name+"\n"+str(terms[license_name]))
	file.close()
	quit(0)
