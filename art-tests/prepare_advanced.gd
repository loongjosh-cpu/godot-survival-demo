extends SceneTree
var records: Array=[]
func clean(image: Image) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c:=image.get_pixel(x,y); c.a=1 if c.a>=0.38 else 0; image.set_pixel(x,y,c)
	return image
func fit(image: Image,target: Vector2i,path: String):
	var body:=image.get_region(image.get_used_rect()); var ratio:=minf(float(target.x)/body.get_width(),float(target.y)/body.get_height())
	body.resize(maxi(1,roundi(body.get_width()*ratio)),maxi(1,roundi(body.get_height()*ratio)),Image.INTERPOLATE_NEAREST)
	var output:=Image.create(target.x+4,target.y+4,false,Image.FORMAT_RGBA8); output.fill(Color.TRANSPARENT)
	output.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),(output.get_size()-body.get_size())/2); assert(output.save_png(path)==OK)
	records.append({"runtime":path,"sha256":FileAccess.get_sha256(path),"body":[body.get_width(),body.get_height()]})
func _initialize():
	var root:="res://expedition/art/home/"
	fit(clean(Image.load_from_file(root+"electric-kitchen-source-v1.png")),Vector2i(72,50),root+"electric-kitchen-runtime-v1.png")
	var atlas:=clean(Image.load_from_file(root+"advanced-icons-source-v1.png")); var cell:=Vector2i(atlas.get_width()/3,atlas.get_height()/2)
	var names:=["polymer","carbon_plate","advanced_container","tactical_pack","expedition_pack"]
	for i in range(names.size()):
		var tile:=atlas.get_region(Rect2i(Vector2i(i%3,i/3)*cell,cell))
		fit(tile,Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var file:=FileAccess.open(root+"advanced-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"assets":records,"sources":{"electric-kitchen-source-v1.png":FileAccess.get_sha256(root+"electric-kitchen-source-v1.png"),"advanced-icons-source-v1.png":FileAccess.get_sha256(root+"advanced-icons-source-v1.png")},"processing":"alpha .38; atlas 3x2 equal cells; tight crop; proportional nearest; 4px canvas padding","PixelSpriteCalls":0},"\t")); file.close(); print("ADVANCED ART: six assets prepared"); quit()
