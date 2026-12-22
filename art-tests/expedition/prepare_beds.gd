extends "res://prepare_advanced.gd"
func _initialize():
	for name in ["iron-bed","comfortable-bed","luxury-bed"]:
		fit(clean(Image.load_from_file("res://expedition/art/home/"+name+"-source-v1.png")),Vector2i(72,64) if name=="luxury-bed" else Vector2i(48,64),"res://expedition/art/home/"+name+"-runtime-v1.png")
	quit()
