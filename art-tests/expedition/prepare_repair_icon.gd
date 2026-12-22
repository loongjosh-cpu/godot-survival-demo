extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file("res://expedition/art/icons/repair-kit-source-v1.png")),Vector2i(28,28),"res://expedition/art/icons/repair_kit.png")
	quit()
