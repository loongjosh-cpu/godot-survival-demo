extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file("res://expedition/art/home/sandbag-source-v1.png")),Vector2i(26,28),"res://expedition/art/home/sandbag-runtime-v1.png")
	quit()
