extends SceneTree
func _initialize():
	var image:=Image.load_from_file("res://expedition/art/school/demo-campus-clock.svg")
	assert(image!=null)
	assert(image.save_png("D:/AI-Art/ComfyUI/input/school-entrance-original.png")==OK)
	print("Rendered original 240x96 school-clock entrance reference without geometry changes.")
	quit()
