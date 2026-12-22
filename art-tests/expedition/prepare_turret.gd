extends SceneTree
func _initialize():
	var source=Image.load_from_file("res://expedition/art/home/turret-source-v1.png")
	var body=source.get_region(source.get_used_rect());body.resize(46,48,Image.INTERPOLATE_NEAREST)
	var canvas=Image.create(48,64,false,Image.FORMAT_RGBA8);canvas.blit_rect(body,Rect2i(0,0,46,48),Vector2i(1,16))
	canvas.save_png("res://expedition/art/home/turret-runtime-v1.png");quit()
