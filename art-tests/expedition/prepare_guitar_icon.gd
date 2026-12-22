extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file(ProjectSettings.globalize_path("res://expedition/art/home/guitar-source-v1.png"))),Vector2i(32,32),"res://expedition/art/icons/guitar.png")
	quit()
