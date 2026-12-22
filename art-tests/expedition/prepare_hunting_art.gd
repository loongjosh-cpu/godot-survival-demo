extends "res://prepare_advanced.gd"
func _initialize():
	var root:="res://expedition/art/"
	var props: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(root+"home/hunting-props-source-v1.png")))
	# Generator gave the table more horizontal room; inspected source boundaries avoid contamination.
	var width: int=props.get_width();var height: int=props.get_height()
	var first_end:=roundi(width*0.30);var second_end:=roundi(width*0.575)
	var common:=Vector2i(first_end,height)
	var first: Image=props.get_region(Rect2i(0,0,first_end,height))
	var second:=Image.create(common.x,common.y,false,Image.FORMAT_RGBA8);second.fill(Color.TRANSPARENT)
	var crop: Image=props.get_region(Rect2i(first_end,0,second_end-first_end,height))
	second.blit_rect(crop,Rect2i(Vector2i.ZERO,crop.get_size()),Vector2i((common.x-crop.get_width())/2,0))
	var pair: Array=[first,second]
	var bounds: Rect2i=pair[0].get_used_rect().merge(pair[1].get_used_rect())
	var ratio:=minf(30.0/bounds.size.x,32.0/bounds.size.y)
	var size:=Vector2i(maxi(1,roundi(bounds.size.x*ratio)),maxi(1,roundi(bounds.size.y*ratio)))
	for i in range(2):
		var body: Image=pair[i].get_region(bounds);body.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		var canvas:=Image.create(34,36,false,Image.FORMAT_RGBA8);canvas.fill(Color.TRANSPARENT);canvas.blit_rect(body,Rect2i(Vector2i.ZERO,size),(canvas.get_size()-size)/2)
		canvas.save_png(root+"home/hunting-trap-"+("open" if i==0 else "closed")+"-runtime-v1.png")
	fit(props.get_region(Rect2i(second_end,0,width-second_end,height)),Vector2i(56,52),root+"home/butcher-table-runtime-v1.png")
	var icons: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(root+"home/hunting-icons-source-v1.png")))
	var unit:=Vector2i(icons.get_width()/3,icons.get_height()/3)
	var names:=["carcass_small","carcass_medium","carcass_large","raw_meat","egg","feather","animal_fat","bone","antler"]
	for i in range(names.size()):fit(icons.get_region(Rect2i(Vector2i(i%3,i/3)*unit,unit)),Vector2i(28,28),root+"icons/"+names[i]+".png")
	quit()
