extends "res://prepare_advanced.gd"
func _initialize():
	var sheet: Image=clean(Image.load_from_file(ProjectSettings.globalize_path("res://expedition/art/home/stealth-sheet-source-v1.png")))
	var cell:=Vector2i(sheet.get_width()/5,sheet.get_height())
	var names:=["soft_shoes","tactical_boots","military_boots","camouflage_cloak","night_suit"]
	for i in range(names.size()):fit(sheet.get_region(Rect2i(Vector2i(i*cell.x,0),cell)),Vector2i(32,32),"res://expedition/art/icons/"+names[i]+".png")
	quit()
