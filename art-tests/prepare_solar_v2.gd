extends SceneTree
func _initialize():
	var source:="res://expedition/art/home/solar-source-v2.png"; var path:="res://expedition/art/home/solar-runtime-v2.png"
	var image:=Image.load_from_file(source); image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color:=image.get_pixel(x,y); color.a=1 if color.a>=0.38 else 0; image.set_pixel(x,y,color)
	var body:=image.get_region(image.get_used_rect()); var ratio:=minf(60.0/body.get_width(),36.0/body.get_height())
	body.resize(roundi(body.get_width()*ratio),roundi(body.get_height()*ratio),Image.INTERPOLATE_NEAREST)
	var output:=Image.create(64,40,false,Image.FORMAT_RGBA8); output.fill(Color.TRANSPARENT); output.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),(output.get_size()-body.get_size())/2); assert(output.save_png(path)==OK)
	var file:=FileAccess.open("res://expedition/art/home/solar-manifest-v2.json",FileAccess.WRITE); file.store_string(JSON.stringify({"source":source,"runtime":path,"source_sha256":FileAccess.get_sha256(source),"runtime_sha256":FileAccess.get_sha256(path),"body":[body.get_width(),body.get_height()],"processing":"alpha .38; effective region; proportional nearest fit","PixelSpriteCalls":0},"\t")); file.close(); print("PASS: horizontal solar sprite prepared"); quit()
