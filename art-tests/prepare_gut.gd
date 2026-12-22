extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/gut-source-v1.png";var atlas:=clean(Image.load_from_file(source));var cell:=Vector2i(atlas.get_width()/3,atlas.get_height());var names:=["gastro","food_poisoning","parasites"]
	for i in range(names.size()):fit(atlas.get_region(Rect2i(Vector2i(i,0)*cell+Vector2i(4,4),cell-Vector2i(8,8))),Vector2i(28,28),"res://expedition/art/icons/status_"+names[i]+".png")
	var f:=FileAccess.open("res://expedition/art/home/gut-manifest-v1.json",FileAccess.WRITE);f.store_string(JSON.stringify({"source":source,"source_sha256":FileAccess.get_sha256(source),"assets":records,"generations":1,"PixelSpriteCalls":0,"processing":"3x1 inset4px,alpha .38,tight proportional nearest,28px body32px canvas"},"\t"));f.close();quit()
