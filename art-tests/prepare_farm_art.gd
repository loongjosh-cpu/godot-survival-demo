extends SceneTree
func clean(image: Image) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a<96.0/255: image.set_pixel(x,y,Color.TRANSPARENT)
	return image.get_region(image.get_used_rect())
func save_sprite(image: Image, width: int, path: String, square:=false) -> void:
	image=clean(image)
	var height:=roundi(float(width)*image.get_height()/image.get_width())
	if square:
		var ratio:=minf(float(width)/image.get_width(),float(width)/image.get_height())
		image.resize(maxi(1,roundi(image.get_width()*ratio)),maxi(1,roundi(image.get_height()*ratio)),Image.INTERPOLATE_NEAREST)
		var canvas:=Image.create(width,width,false,Image.FORMAT_RGBA8); canvas.fill(Color.TRANSPARENT)
		canvas.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i((Vector2i(width,width)-image.get_size())/2)); image=canvas
	else: image.resize(width,height,Image.INTERPOLATE_NEAREST)
	assert(image.save_png(path)==OK)
func _initialize():
	for entry in [["planter",48],["kitchen",72]]:
		save_sprite(Image.load_from_file("res://expedition/art/home/"+entry[0]+"-source-v1.png"),entry[1],"res://expedition/art/home/"+entry[0]+"-runtime-v1.png")
	var atlas:=Image.load_from_file("res://expedition/art/home/crop-atlas-source-v1.png")
	var cell:=Vector2i(atlas.get_width()/4,atlas.get_height()/2)
	var names:=["potato","cabbage","carrot","seeds","cooked_meal","potato_cake","plant_sprout","plant_foliage"]
	for i in range(names.size()):
		var cropped:=atlas.get_region(Rect2i(Vector2i((i%4)*cell.x,(i/4)*cell.y),cell))
		# Existing generic seed icon is preserved; the new atlas icon has a versioned name.
		var name: String="farm_seed_v1" if names[i]=="seeds" else names[i]
		save_sprite(cropped,32,"res://expedition/art/icons/"+name+".png",true)
	print("Prepared two furniture sprites and eight 32px atlas icons")
	quit()
