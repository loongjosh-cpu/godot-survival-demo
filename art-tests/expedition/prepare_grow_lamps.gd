extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/grow-lamps-source-v2.png"
	var atlas: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(source)))
	# Inspected source: double head occupies more width, with a clean gap at42%.
	var split:=roundi(atlas.get_width()*.42)
	fit(atlas.get_region(Rect2i(0,0,split,atlas.get_height())),Vector2i(24,28),"res://expedition/art/home/grow-lamp-small-runtime-v2.png")
	fit(atlas.get_region(Rect2i(split,0,atlas.get_width()-split,atlas.get_height())),Vector2i(24,28),"res://expedition/art/home/grow-lamp-strong-runtime-v2.png")
	var file:=FileAccess.open("res://expedition/art/home/grow-lamps-manifest-v2.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"inspected crop split .42, alpha .38, tight crop nearest fit24x28 padding4","PixelSpriteCalls":0},"\t"));file.close();quit()
