extends SceneTree
func _initialize():
	var source=Image.load_from_file("res://expedition/art/home/turret-parts-source-v1.png")
	source.convert(Image.FORMAT_RGBA8)
	for y in range(source.get_height()):
		for x in range(source.get_width()):
			var color:=source.get_pixel(x,y);color.a=1 if color.a>=0.38 else 0;source.set_pixel(x,y,color)
	var half:=source.get_width()/2
	for index in range(2):
		var panel=source.get_region(Rect2i(index*half,0,half,source.get_height()))
		var image=panel.get_region(panel.get_used_rect())
		var size:=Vector2i(44,24) if index==0 else Vector2i(28,40)
		image.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		image.save_png("res://expedition/art/home/turret-"+("base" if index==0 else "head")+"-runtime-v1.png")
	quit()
