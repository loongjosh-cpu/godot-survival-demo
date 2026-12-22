extends SceneTree
var records: Array=[]
func clean(path: String) -> Image:
	var image:=Image.load_from_file(path); image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c:=image.get_pixel(x,y); c.a=1 if c.a>=0.38 else 0; image.set_pixel(x,y,c)
	return image
func tight(image: Image) -> Image: return image.get_region(image.get_used_rect())
func write(image: Image,path: String,position: Vector2i,canvas: Vector2i):
	var output:=Image.create(canvas.x,canvas.y,false,Image.FORMAT_RGBA8); output.fill(Color.TRANSPARENT)
	output.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),position); assert(output.save_png(path)==OK)
	records.append({"runtime":path,"sha256":FileAccess.get_sha256(path),"body":[image.get_width(),image.get_height()],"canvas":[canvas.x,canvas.y]})
func pair(a: Image,b: Image,key: String,target: Vector2i):
	a=tight(a); b=tight(b); var scale:=minf(float(target.x)/a.get_width(),float(target.y)/a.get_height())
	a.resize(roundi(a.get_width()*scale),roundi(a.get_height()*scale),Image.INTERPOLATE_NEAREST)
	b.resize(roundi(b.get_width()*scale),roundi(b.get_height()*scale),Image.INTERPOLATE_NEAREST)
	var canvas:=Vector2i(maxi(a.get_width(),b.get_width())+4,maxi(a.get_height(),b.get_height())+4)
	write(a,"res://expedition/art/home/"+key+"-closed-runtime-v1.png",Vector2i(2,canvas.y-2-a.get_height()),canvas)
	write(b,"res://expedition/art/home/"+key+"-open-runtime-v1.png",Vector2i(2,canvas.y-2-b.get_height()),canvas)
func _initialize():
	var home:="res://expedition/art/home/"; var cold:=clean(home+"cold-storage-source-v1.png"); var half:=Vector2i(cold.get_width()/2,cold.get_height()/2)
	pair(cold.get_region(Rect2i(Vector2i.ZERO,half)),cold.get_region(Rect2i(Vector2i(half.x,0),Vector2i(cold.get_width()-half.x,half.y))),"fridge",Vector2i(46,68))
	pair(cold.get_region(Rect2i(Vector2i(0,half.y),Vector2i(half.x,cold.get_height()-half.y))),cold.get_region(Rect2i(half,cold.get_size()-half)),"freezer",Vector2i(70,54))
	var garden:=clean(home+"powered-garden-source-v1.png"); var split:=roundi(garden.get_width()*0.36)
	for spec in [["nursery",Rect2i(0,0,split,garden.get_height()),Vector2i(26,48)],["greenhouse",Rect2i(split,0,garden.get_width()-split,garden.get_height()),Vector2i(94,74)]]:
		var body:=tight(garden.get_region(spec[1])); var ratio:=minf(float(spec[2].x)/body.get_width(),float(spec[2].y)/body.get_height())
		body.resize(roundi(body.get_width()*ratio),roundi(body.get_height()*ratio),Image.INTERPOLATE_NEAREST)
		write(body,home+spec[0]+"-runtime-v1.png",Vector2i(2,2),body.get_size()+Vector2i(4,4))
	var file:=FileAccess.open(home+"cold-garden-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"assets":records,"sources":{"cold-storage-source-v1.png":FileAccess.get_sha256(home+"cold-storage-source-v1.png"),"powered-garden-source-v1.png":FileAccess.get_sha256(home+"powered-garden-source-v1.png")},"processing":"alpha .38; cold 2x2 cells; paired states share closed scale and base left/bottom; garden observed split at36% (generated widths unequal); tight proportional nearest","PixelSpriteCalls":0},"\t")); file.close(); print("COLD GARDEN: six runtime states prepared"); quit()
