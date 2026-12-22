extends "res://prepare_advanced.gd"
func _initialize():
	var sheet: Image=clean(Image.load_from_file(ProjectSettings.globalize_path("res://expedition/art/home/armor-sheet-source-v1.png")))
	var cell:=Vector2i(sheet.get_width()/5,sheet.get_height()/2)
	var names:=["cloth_armor","leather_armor","iron_armor","chain_armor","plate_armor","composite_armor","military_armor","basic_armor_patch","advanced_armor_patch","leather"]
	for i in range(names.size()):
		fit(sheet.get_region(Rect2i(Vector2i(i%5,i/5)*cell,cell)),Vector2i(32,32),"res://expedition/art/icons/"+names[i]+".png")
	quit()
