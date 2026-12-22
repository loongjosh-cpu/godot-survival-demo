extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/agriculture-finish-source-v1.png"
	var atlas: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(source)))
	var names:=["onion","beet","hops","chili","sweet_potato","tobacco","coffee_beans","grape","cocoa_beans","roasted_sweet_potato","cocoa_cookie","meat_stew","feast","candied_fruit","coffee","chili_sauce","raisins","jarred_vegetables","marching_ration","glass_jar","cocoa_powder","chocolate","hot_cocoa","cigarette","onion_plant","beet_plant","hops_plant","chili_plant","sweet_potato_plant","tobacco_plant","coffee_beans_plant","grape_plant","cocoa_beans_plant"]
	# Inspected source gutters: generation uses taller plant rows, not a perfect equal grid.
	var xs:=[0.0,0.167,0.337,0.504,0.667,0.834,1.0];var ys:=[0.0,0.191,0.357,0.499,0.642,0.819,1.0]
	for i in range(names.size()):
		var col: int=i%6;var row: int=i/6
		var start:=Vector2i(roundi(xs[col]*atlas.get_width()),roundi(ys[row]*atlas.get_height()));var end:=Vector2i(roundi(xs[col+1]*atlas.get_width()),roundi(ys[row+1]*atlas.get_height()))
		if i==13:start.x+=roundi(atlas.get_width()*.02)
		if i==23:end.y-=roundi(atlas.get_height()*.015)
		fit(atlas.get_region(Rect2i(start,end-start)),Vector2i(24,32) if i>=24 else Vector2i(28,28),"res://expedition/art/icons/"+names[i]+".png")
	var file:=FileAccess.open("res://expedition/art/home/agriculture-finish-manifest-v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"inspected normalized gutters; alpha .38; nearest tight fit28x28 inventory/24x32 plant; padding4","PixelSpriteCalls":0},"\t"));file.close();print("AGRICULTURE ART:33 sprites prepared");quit()
