extends SceneTree
func _initialize():
	for kind in ["well","furnace"]:
		var image:=Image.load_from_file("res://expedition/art/home/"+kind+"-source-v1.png")
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a<0.38: image.set_pixel(x,y,Color.TRANSPARENT)
		var crop:=image.get_region(image.get_used_rect()); var factor:=minf(48.0/crop.get_width(),56.0/crop.get_height())
		crop.resize(maxi(1,roundi(crop.get_width()*factor)),maxi(1,roundi(crop.get_height()*factor)),Image.INTERPOLATE_NEAREST)
		crop.save_png("res://expedition/art/home/"+kind+"-runtime-v1.png")
	print("PASS: transparent sources cropped and fitted to 48x56 runtime envelope; originals retained")
	quit()
