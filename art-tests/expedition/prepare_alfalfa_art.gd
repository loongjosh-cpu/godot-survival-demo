extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/alfalfa-source-v1.png"
	var atlas: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(source)))
	var cell:=Vector2i(atlas.get_width()/3,atlas.get_height())
	var names:=["alfalfa","alfalfa_seeds","alfalfa_plant"]
	for i in range(3):fit(atlas.get_region(Rect2i(Vector2i(i*cell.x,0),cell)),Vector2i(24,28) if i==2 else Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var file:=FileAccess.open("res://expedition/art/home/alfalfa-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"3 equal cells; alpha .38; tight crop; nearest; padding4","PixelSpriteCalls":0},"\t"));file.close();quit()
