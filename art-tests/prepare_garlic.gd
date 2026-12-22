extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/garlic-source-v1.png"
	fit(clean(Image.load_from_file(source)),Vector2i(28,28),"res://expedition/art/icons/garlic.png")
	var file:=FileAccess.open("res://expedition/art/home/garlic-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"source_sha256":FileAccess.get_sha256(source),"assets":records,"processing":"alpha .38; tight crop; proportional nearest;28px body32canvas","generations":1,"PixelSpriteCalls":0},"\t"));file.close();quit()
