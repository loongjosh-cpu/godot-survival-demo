extends SceneTree
func _initialize():
	var records: Array=[]
	for spec in [["medium-solar",Vector2i(72,48)],["large-solar",Vector2i(96,56)]]:
		var source: String="res://expedition/art/home/"+spec[0]+"-source-v1.png"; var path: String=source.replace("-source-","-runtime-")
		var image:=Image.load_from_file(source); assert(image!=null); image.convert(Image.FORMAT_RGBA8)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var color:=image.get_pixel(x,y); color.a=1 if color.a>=0.38 else 0; image.set_pixel(x,y,color)
		var body:=image.get_region(image.get_used_rect()); var ratio:=minf(float(spec[1].x)/body.get_width(),float(spec[1].y)/body.get_height())
		body.resize(roundi(body.get_width()*ratio),roundi(body.get_height()*ratio),Image.INTERPOLATE_NEAREST)
		var image_out:=Image.create(spec[1].x+4,spec[1].y+4,false,Image.FORMAT_RGBA8); image_out.fill(Color.TRANSPARENT); image_out.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),(image_out.get_size()-body.get_size())/2); assert(image_out.save_png(path)==OK)
		records.append({"source":source,"runtime":path,"source_sha256":FileAccess.get_sha256(source),"runtime_sha256":FileAccess.get_sha256(path),"body":[body.get_width(),body.get_height()],"processing":"alpha .38, used region, proportional nearest fit"})
	var file:=FileAccess.open("res://expedition/art/home/solar-family-manifest-v1.json",FileAccess.WRITE); file.store_string(JSON.stringify({"mode":"built-in image_gen edit","small_reference":"solar-source-v2.png","PixelSpriteCalls":0,"assets":records},"\t")); file.close(); print("PASS: two differentiated solar tiers prepared"); quit()
