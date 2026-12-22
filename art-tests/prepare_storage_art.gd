extends SceneTree
func _initialize():
	var source:=Image.load_from_file("res://expedition/art/home/heavy-storage-rack-v1.png")
	source.convert(Image.FORMAT_RGBA8)
	for y in range(source.get_height()):
		for x in range(source.get_width()):
			var pixel:=source.get_pixel(x,y)
			if pixel.a<96.0/255: source.set_pixel(x,y,Color.TRANSPARENT)
	var rect:=source.get_used_rect()
	var sprite:=source.get_region(rect)
	sprite.resize(48,roundi(48.0*rect.size.y/rect.size.x),Image.INTERPOLATE_NEAREST)
	assert(sprite.save_png("res://expedition/art/home/heavy-storage-rack-runtime-v1.png")==OK)
	print("Storage rack runtime: ",sprite.get_size()," bounds: ",rect)
	quit()
