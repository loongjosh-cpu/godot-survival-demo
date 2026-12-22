extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file(ProjectSettings.globalize_path("res://expedition/art/home/treadmill-source-v1.png"))),Vector2i(56,64),"res://expedition/art/home/treadmill-runtime-v1.png")
	quit()
