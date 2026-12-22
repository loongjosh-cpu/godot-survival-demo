extends "res://prepare_advanced.gd"
func _initialize():
	var source:=clean(Image.load_from_file("res://expedition/art/home/gate-upgrades-source-v1.png"))
	var half:=source.get_height()/2
	for index in range(2):
		var panel=source.get_region(Rect2i(0,index*half,source.get_width(),half))
		var body=panel.get_region(panel.get_used_rect());body.resize(120,44,Image.INTERPOLATE_NEAREST)
		var output=Image.create(120,48,false,Image.FORMAT_RGBA8);output.blit_rect(body,Rect2i(0,0,120,44),Vector2i(0,0))
		output.save_png("res://expedition/art/home/gate-"+("reinforced" if index==0 else "armored")+"-v1.png")
	quit()
