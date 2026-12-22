extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/injury-source-v1.png";var atlas:=clean(Image.load_from_file(source));var cell:=Vector2i(atlas.get_width()/3,atlas.get_height()/3)
	var names:=["status_scratch","status_tear","status_bite","status_fracture","status_wound_infection","status_zombie_infection","antibiotics","serum","splint"]
	for i in range(names.size()):fit(atlas.get_region(Rect2i(Vector2i(i%3,i/3)*cell+Vector2i(4,4),cell-Vector2i(8,8))),Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var file:=FileAccess.open("res://expedition/art/home/injury-manifest-v1.json",FileAccess.WRITE);file.store_string(JSON.stringify({"source":source,"source_sha256":FileAccess.get_sha256(source),"assets":records,"processing":"3x3 atlas4px inset,alpha .38,tight crop proportional nearest,28px body/32 canvas","generations":1,"PixelSpriteCalls":0},"\t"));file.close();quit()
