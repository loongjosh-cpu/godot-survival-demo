extends "res://prepare_advanced.gd"
func body_crop(image: Image) -> Image:
	# Atlas neighbours occasionally leave a few pixels across cell borders.
	# Crop to the largest connected object, rather than treating those pixels as its silhouette.
	var width:=image.get_width();var height:=image.get_height()
	var seen:=PackedByteArray();seen.resize(width*height)
	var largest:=0;var bounds:=Rect2i()
	for y in range(height):
		for x in range(width):
			var key:=y*width+x
			if seen[key]!=0 or image.get_pixel(x,y).a==0:continue
			var stack: Array[Vector2i]=[Vector2i(x,y)];seen[key]=1;var count:=0;var low:=Vector2i(x,y);var high:=low
			while not stack.is_empty():
				var at: Vector2i=stack.pop_back();count+=1;low=low.min(at);high=high.max(at)
				for dy in range(-1,2):
					for dx in range(-1,2):
						var next:=at+Vector2i(dx,dy)
						if next.x<0 or next.x>=width or next.y<0 or next.y>=height:continue
						var index:=next.y*width+next.x
						if seen[index]!=0 or image.get_pixelv(next).a==0:continue
						seen[index]=1;stack.append(next)
			if count>largest:largest=count;bounds=Rect2i(low,high-low+Vector2i.ONE)
	return image.get_region(bounds)
func _initialize():
	var source:="res://expedition/art/home/staples-source-v1.png";var atlas:=clean(Image.load_from_file(source));var cell:=Vector2i(atlas.get_width()/4,atlas.get_height()/3)
	var names:=["corn","pumpkin","paddy","rice","corn_cake","pumpkin_soup","pumpkin_cake","cooked_rice","fried_rice","rice_porridge","pumpkin_porridge"]
	for i in range(names.size()):
		fit(body_crop(atlas.get_region(Rect2i(Vector2i(i%4,i/4)*cell+Vector2i(4,4),cell-Vector2i(8,8)))),Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var f:=FileAccess.open("res://expedition/art/home/staples-manifest-v1.json",FileAccess.WRITE);f.store_string(JSON.stringify({"source":source,"source_sha256":FileAccess.get_sha256(source),"assets":records,"processing":"4x3 atlas4px inset,alpha .38,largest connected object bounding crop/proportional nearest,28px body32px canvas","generations":1,"PixelSpriteCalls":0},"\t"));f.close();quit()
