extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file("res://expedition/art/home/railgun-head-source-v1.png")),Vector2i(40,60),"res://expedition/art/home/railgun-head-runtime-v1.png")
	var source:=clean(Image.load_from_file("res://expedition/art/home/barbed-wire-source-v1.png"))
	var wire:=source.get_region(source.get_used_rect());wire.resize(26,16,Image.INTERPOLATE_NEAREST)
	var output:=Image.create(30,20,false,Image.FORMAT_RGBA8);output.fill(Color.TRANSPARENT);output.blit_rect(wire,Rect2i(0,0,26,16),Vector2i(2,2))
	output.save_png("res://expedition/art/home/barbed-wire-runtime-v1.png")
	quit()
