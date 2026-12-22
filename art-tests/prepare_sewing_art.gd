extends SceneTree
func _initialize():
	var specs=[
		["sewing-source-v1.png","res://expedition/art/home/sewing-runtime-v1.png",Vector2i(68,52),Vector2i(64,48)],
		["cloth-bag-source-v1.png","res://expedition/art/icons/cloth_bag.png",Vector2i(32,32),Vector2i(28,28)],
		["canvas-pack-source-v1.png","res://expedition/art/icons/canvas_pack.png",Vector2i(32,32),Vector2i(28,28)]]
	var manifest: Array=[]
	for spec in specs:
		var source: String="res://expedition/art/home/"+spec[0]
		var image:=Image.load_from_file(source); assert(image!=null); image.convert(Image.FORMAT_RGBA8)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var color:=image.get_pixel(x,y)
				color.a=1 if color.a>=0.38 else 0; image.set_pixel(x,y,color)
		var region:=image.get_used_rect(); var body:=image.get_region(region)
		var scale:=minf(float(spec[3].x)/body.get_width(),float(spec[3].y)/body.get_height())
		body.resize(maxi(1,roundi(body.get_width()*scale)),maxi(1,roundi(body.get_height()*scale)),Image.INTERPOLATE_NEAREST)
		var output:=Image.create(spec[2].x,spec[2].y,false,Image.FORMAT_RGBA8); output.fill(Color.TRANSPARENT)
		output.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),(spec[2]-body.get_size())/2)
		assert(output.save_png(spec[1])==OK)
		manifest.append({"source":source,"source_sha256":FileAccess.get_sha256(source),"runtime":spec[1],"runtime_sha256":FileAccess.get_sha256(spec[1]),"canvas":[spec[2].x,spec[2].y],"body":[body.get_width(),body.get_height()],"processing":"alpha threshold .38; used region; nearest-neighbor proportional fit"})
	var file:=FileAccess.open("res://expedition/art/home/sewing-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"mode":"built-in image_gen","pixelSpriteCalls":0,"assets":manifest},"\t")); file.close()
	print("PASS: three sewing assets prepared with preserved D sources and hashes"); quit()
