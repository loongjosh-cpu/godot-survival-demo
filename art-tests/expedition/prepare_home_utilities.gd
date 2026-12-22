extends "res://prepare_advanced.gd"
func _initialize():
	var source:="res://expedition/art/home/home-utilities-source-v1.png";var atlas: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(source)))
	var names:=["rain_collector","water_tank","wind_generator","weather_station","advanced_cabinet","diesel","gasoline","wind_rotor","weather_clear","weather_cloudy","weather_rain","weather_wind"]
	var xs:=[[0.0,.303,.521,.752,1.0],[0.0,.29,.517,.724,1.0],[0.0,.255,.503,.745,1.0]];var ys:=[0.0,.425,.775,1.0]
	for i in range(names.size()):
		var row: int=i/4;var col: int=i%4;var start:=Vector2i(roundi(xs[row][col]*atlas.get_width()),roundi(ys[row]*atlas.get_height()));var end:=Vector2i(roundi(xs[row][col+1]*atlas.get_width()),roundi(ys[row+1]*atlas.get_height()))
		var path: String="res://expedition/art/"+("icons/"+names[i]+".png" if i in [5,6] or i>=8 else "home/"+names[i]+"-runtime-v1.png")
		if i==7:
			var radius:=roundi(atlas.get_width()*.14);var hub:=Vector2i(roundi(atlas.get_width()*.867),roundi(atlas.get_height()*.63));var rotor:=atlas.get_region(Rect2i(hub-Vector2i.ONE*radius,Vector2i.ONE*radius*2));rotor.resize(44,44,Image.INTERPOLATE_NEAREST);rotor.save_png(path);records.append({"runtime":path,"sha256":FileAccess.get_sha256(path),"pivot":"inspected hub centered"})
		else:fit(atlas.get_region(Rect2i(start,end-start)),Vector2i(28,28) if i in [5,6] or i>=8 else Vector2i(44,52),path)
	var preview:=Image.create(72,96,false,Image.FORMAT_RGBA8);preview.fill(Color.TRANSPARENT)
	var mast:=Image.load_from_file("res://expedition/art/home/wind_generator-runtime-v1.png");var rotor:=Image.load_from_file("res://expedition/art/home/wind_rotor-runtime-v1.png")
	preview.blend_rect(mast,Rect2i(Vector2i.ZERO,mast.get_size()),Vector2i(12,40));preview.blend_rect(rotor,Rect2i(Vector2i.ZERO,rotor.get_size()),Vector2i(14,22))
	var preview_path:="res://expedition/art/home/wind_generator-preview-v1.png";preview.save_png(preview_path);records.append({"runtime":preview_path,"sha256":FileAccess.get_sha256(preview_path),"purpose":"static catalogue composite of mast and rotor"})
	var file:=FileAccess.open("res://expedition/art/home/home-utilities-manifest-v1.json",FileAccess.WRITE);file.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"assets":records,"processing":"inspected unequal cell gutters; alpha .38; nearest fit; rotor hub preserved","PixelSpriteCalls":0},"\t"));file.close();quit()
