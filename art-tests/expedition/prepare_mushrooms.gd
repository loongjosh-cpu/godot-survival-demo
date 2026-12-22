extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file("res://expedition/art/home/mushroom-bed-source-v1.png")),Vector2i(32,52),"res://expedition/art/home/mushroom-bed-runtime-v1.png")
	fit(clean(Image.load_from_file("res://expedition/art/home/mushroom-source-v1.png")),Vector2i(28,28),"res://expedition/art/icons/mushroom.png")
	fit(clean(Image.load_from_file("res://expedition/art/home/mushroom-soup-source-v1.png")),Vector2i(28,28),"res://expedition/art/icons/mushroom_soup.png")
	quit()
