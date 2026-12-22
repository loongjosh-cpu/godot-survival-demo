extends "res://prepare_advanced.gd"
func _initialize():
	fit(clean(Image.load_from_file(ProjectSettings.globalize_path("res://expedition/art/home/sofa-source-v1.png"))),Vector2i(64,44),"res://expedition/art/home/sofa-runtime-v1.png")
	for id in ["sleeping_pill","whiskey"]:
		fit(clean(Image.load_from_file(ProjectSettings.globalize_path("res://expedition/art/home/"+id+"-source-v1.png"))),Vector2i(24,24),"res://expedition/art/icons/"+id+".png")
	for activity in ["sleep","sofa","guitar"]:prepare_animation(activity)
	quit()

func prepare_animation(activity: String):
	var directory: String="res://pixelsprite/survivor-activities/"+activity+"/"
	DirAccess.make_dir_recursive_absolute(directory+"runtime")
	var frames: Array=[];var bounds:=Rect2i()
	for n in range(1,10):
		var frame: Image=clean(Image.load_from_file(ProjectSettings.globalize_path(directory+"raw/frame_%02d.png" % n)))
		frames.append(frame)
		bounds=frame.get_used_rect() if n==1 else bounds.merge(frame.get_used_rect())
	var ratio: float=(34.0 if activity=="sofa" else 44.0)/bounds.size.y
	var size:=Vector2i(roundi(bounds.size.x*ratio),roundi(bounds.size.y*ratio))
	var sheet:=Image.create(96*9,88,false,Image.FORMAT_RGBA8);sheet.fill(Color.TRANSPARENT)
	for n in range(9):
		var body: Image=frames[n].get_region(bounds);body.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		var canvas:=Image.create(96,88,false,Image.FORMAT_RGBA8);canvas.fill(Color.TRANSPARENT)
		canvas.blit_rect(body,Rect2i(Vector2i.ZERO,size),Vector2i(48-size.x/2,80-size.y))
		assert(canvas.save_png(directory+"runtime/frame_%02d.png" % (n+1))==OK)
		sheet.blit_rect(canvas,Rect2i(0,0,96,88),Vector2i(n*96,0))
	assert(sheet.save_png(directory+"contact.png")==OK)
