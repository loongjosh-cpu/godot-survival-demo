extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/garage-alpha-source-v1.png";var atlas:=clean(Image.load_from_file(ProjectSettings.globalize_path(source)));var cell:=Vector2i(atlas.get_width()/3,atlas.get_height()/2)
	var names:=["garage-damaged-v1","garage-repaired-v1","bicycle-garage-v1","motorcycle-garage-v1","gas_car-garage-v1","electric_car-garage-v1"]
	var regions:=[Rect2i(36,55,500,500),Rect2i(544,60,470,495),Rect2i(1034,282,475,285),Rect2i(36,650,465,300),Rect2i(514,682,490,268),Rect2i(1020,678,480,270)]
	for i in range(names.size()):
		fit(atlas.get_region(regions[i]),Vector2i(96,108) if i<2 else Vector2i(56,36),"res://expedition/art/home/"+names[i]+".png")
	var file:=FileAccess.open("res://expedition/art/home/garage-manifest-v1.json",FileAccess.WRITE);file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"inspected6 individual regions to exclude adjacent garage floor; alpha .38; tight crop; nearest proportional fit;4px pad","PixelSpriteCalls":0},"\t"));file.close();quit()

