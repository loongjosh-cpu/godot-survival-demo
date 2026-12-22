extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/grain-chain-source-v1.png"; var atlas:=clean(Image.load_from_file(source)); var cell:=Vector2i(atlas.get_width()/5,atlas.get_height()/2)
	var names:=["wheat","sugarcane","flour","sugar","bread","biscuits","sweet_tomato","jam","vegetable_stew","stone-mill"]
	for i in range(names.size()):
		var region:=Rect2i(Vector2i(i%5,i/5)*cell+Vector2i(4,4),cell-Vector2i(8,8))
		var path: String="res://expedition/art/home/stone-mill-runtime-v1.png" if i==9 else "res://expedition/art/icons/"+names[i]+".png"
		fit(atlas.get_region(region),Vector2i(26,50) if i==9 else Vector2i(28,28),path)
	var file:=FileAccess.open("res://expedition/art/home/grain-chain-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"source_sha256":FileAccess.get_sha256(source),"assets":records,"processing":"alpha .38; 5x2 equal cells,4px inset; tight crop/proportional nearest,4px padding","PixelSpriteCalls":0,"generations":1},"\t"));file.close();quit()
