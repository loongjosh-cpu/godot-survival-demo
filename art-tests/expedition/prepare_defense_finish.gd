extends "res://prepare_advanced.gd"
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://expedition/art/effects"))
	var source:="res://expedition/art/home/defense-finish-source-v1.png";var atlas: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(source)));var ys:=[0.0,.35,.68,1.0]
	var names:=["acoustic_panel","flamer-down","flamer-up","flamer-left","flamer-right","flame-jet-0","flame-jet-1","flame-jet-2","flame-jet-3","ground-fire-0","ground-fire-1","ground-fire-2"]
	for i in range(names.size()):
		var row: int=i/4;var col: int=i%4;var start:=Vector2i(roundi(col*atlas.get_width()/4.0),roundi(ys[row]*atlas.get_height()));var end:=Vector2i(roundi((col+1)*atlas.get_width()/4.0),roundi(ys[row+1]*atlas.get_height()))
		var tile:=atlas.get_region(Rect2i(start,end-start));tile=tile.get_region(tile.get_used_rect())
		if i>=5 and i<=8:tile=tile.get_region(Rect2i(0,roundi(tile.get_height()*.08),tile.get_width(),tile.get_height()-roundi(tile.get_height()*.08)))
		var path: String="res://expedition/art/"+("home/"+names[i]+"-runtime-v1.png" if i<5 else "effects/"+names[i]+".png")
		fit(tile,Vector2i(44,24) if i==0 else Vector2i(44,52) if i<5 else Vector2i(28,44) if i<9 else Vector2i(32,24),path)
	var main:="res://expedition/art/home/flamethrower-runtime-v1.png";Image.load_from_file("res://expedition/art/home/flamer-down-runtime-v1.png").save_png(main);records.append({"runtime":main,"sha256":FileAccess.get_sha256(main),"alias":"down-facing static catalogue body"})
	var file:=FileAccess.open("res://expedition/art/home/defense-finish-manifest-v1.json",FileAccess.WRITE);file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"inspected4x3 gutters; alpha .38; flame jets remove source cap; nearest fit and4px padding","PixelSpriteCalls":0},"\t"));file.close();quit()
