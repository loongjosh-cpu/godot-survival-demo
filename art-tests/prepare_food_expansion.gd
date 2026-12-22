extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/food-expansion-source-v1.png"; var atlas:=clean(Image.load_from_file(source)); var cell:=Vector2i(atlas.get_width()/4,atlas.get_height()/2)
	var names:=["cucumber","tomato","strawberry","watermelon","tomato_stew","salad","watermelon_juice"]
	for i in range(names.size()):
		var region:=Rect2i(Vector2i(i%4,i/4)*cell+Vector2i(8,8),cell-Vector2i(16,16))
		fit(atlas.get_region(region),Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var file:=FileAccess.open("res://expedition/art/home/food-expansion-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"source_sha256":FileAccess.get_sha256(source),"assets":records,"processing":"alpha .38; 4x2 cells with8px inner crop to remove generated cell guides; proportional nearest; 32px canvas","PixelSpriteCalls":0},"\t")); file.close(); print("FOOD EXPANSION: seven icons prepared"); quit()
