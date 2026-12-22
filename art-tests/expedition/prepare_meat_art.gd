extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/meat-food-source-v1.png"
	var atlas: Image=Image.load_from_file(ProjectSettings.globalize_path(source))
	print("Source alpha corner/centre: ",atlas.get_pixel(0,0).a," / ",atlas.get_pixel(511,511).a)
	atlas=clean(atlas)
	var cell:=Vector2i(atlas.get_width()/3,atlas.get_height()/2)
	var names:=["meat_soup","bone_broth","roast_meat","fried_eggs","smoked_meat_eggs","smoked_meat"]
	for i in range(names.size()):fit(atlas.get_region(Rect2i(Vector2i(i%3,i/3)*cell,cell)),Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var file:=FileAccess.open("res://expedition/art/home/meat-food-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"3x2 cells; alpha .38; tight crop; nearest fit28; padding4","PixelSpriteCalls":0},"\t"));file.close();quit()
