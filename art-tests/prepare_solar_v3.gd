extends SceneTree
func _initialize():
	var records: Array=[]
	for spec in [["small-solar-source-v3.png","small-solar",Vector2i(26,24)],["solar-source-v2.png","medium-solar",Vector2i(50,30)],["medium-solar-source-v1.png","large-solar",Vector2i(50,46)]]:
		var source: String="res://expedition/art/home/"+spec[0]
		var path: String="res://expedition/art/home/"+spec[1]+"-runtime-v3.png"
		var image:=Image.load_from_file(source); assert(image!=null); image.convert(Image.FORMAT_RGBA8)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var color:=image.get_pixel(x,y); color.a=1 if color.a>=0.38 else 0; image.set_pixel(x,y,color)
		var body:=image.get_region(image.get_used_rect()); var ratio:=minf(float(spec[2].x)/body.get_width(),float(spec[2].y)/body.get_height())
		body.resize(roundi(body.get_width()*ratio),roundi(body.get_height()*ratio),Image.INTERPOLATE_NEAREST)
		var output:=Image.create(spec[2].x+4,spec[2].y+4,false,Image.FORMAT_RGBA8); output.fill(Color.TRANSPARENT)
		output.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),(output.get_size()-body.get_size())/2); assert(output.save_png(path)==OK)
		records.append({"source":source,"runtime":path,"source_sha256":FileAccess.get_sha256(source),"runtime_sha256":FileAccess.get_sha256(path),"body":[body.get_width(),body.get_height()]})
	var file:=FileAccess.open("res://expedition/art/home/solar-family-manifest-v3.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"assets":records,"processing":"alpha .38, crop, proportional nearest; four pixel canvas padding","new_generations":1,"PixelSpriteCalls":0},"\t")); file.close()
	print("PASS solar family 1/2/4 prepared"); quit()
