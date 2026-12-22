extends SceneTree
func _initialize():
	var specs=[["solar",Vector2i(32,48)],["battery",Vector2i(48,36)],["grow-lamp",Vector2i(24,28)]]; var manifest: Array=[]
	for spec in specs:
		var source: String="res://expedition/art/home/"+spec[0]+"-source-v1.png"; var path: String=source.replace("-source-","-runtime-")
		var image:=Image.load_from_file(source); assert(image!=null); image.convert(Image.FORMAT_RGBA8)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var color:=image.get_pixel(x,y); color.a=1 if color.a>=0.38 else 0; image.set_pixel(x,y,color)
		var body:=image.get_region(image.get_used_rect()); var scale:=minf(float(spec[1].x)/body.get_width(),float(spec[1].y)/body.get_height())
		body.resize(maxi(1,roundi(body.get_width()*scale)),maxi(1,roundi(body.get_height()*scale)),Image.INTERPOLATE_NEAREST)
		var output:=Image.create(spec[1].x+4,spec[1].y+4,false,Image.FORMAT_RGBA8); output.fill(Color.TRANSPARENT); output.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),(output.get_size()-body.get_size())/2); assert(output.save_png(path)==OK)
		manifest.append({"source":source,"runtime":path,"source_sha256":FileAccess.get_sha256(source),"runtime_sha256":FileAccess.get_sha256(path),"body":[body.get_width(),body.get_height()],"processing":"alpha .38; used region; proportional nearest-neighbor fit"})
	var file:=FileAccess.open("res://expedition/art/home/power-manifest-v1.json",FileAccess.WRITE); file.store_string(JSON.stringify({"mode":"built-in image_gen","PixelSpriteCalls":0,"assets":manifest},"\t")); file.close(); print("PASS: three power assets prepared"); quit()
