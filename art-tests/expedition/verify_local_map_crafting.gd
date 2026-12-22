extends SceneTree
var scene
var checks:=0
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func verify():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	var map=scene.ui.local_map; var home=scene.home_site; var panel=scene.ui.workbench
	var single:=true
	for id in scene.Items.DATA.data:
		if scene.Items.category(id) in ["材料","贵重品"]: single=single and scene.Items.info(id).size==Vector2i.ONE
	check(single,"all active material icons occupy one real cell")
	check(scene.Items.info("water").size==Vector2i(1,2) and scene.Items.info("club").size==Vector2i(1,3),"water and weapon footprints retain their existing sizes")
	check(scene.ui.show_minimap() and map.clip_children==CanvasItem.CLIP_CHILDREN_ONLY,"home map uses a circular clip with a readable map background")
	check(map.project(scene.player.position)==Vector2.ONE*map.RADIUS,"player remains at the implicit map centre")
	var local:=true
	for wall in map.visible_walls(): local=local and scene.player.position.distance_to(scene.player.position.clamp(wall.position,wall.end))<=map.WORLD_RADIUS
	check(local and map.visible_walls().size()<scene.minimap_walls().size(),"local map omits architecture beyond the surrounding radius")
	var point: Vector2=scene.player.position+Vector2(72,0); var projected: Vector2=map.project(point)
	scene.player.position+=Vector2(24,0)
	check(map.project(point).x<projected.x,"surrounding geometry follows player movement")
	scene.ui.status_hud._process(0)
	check(scene.ui.status_hud.environment_label.visible and scene.ui.status_hud.environment_label.text.contains("温度") and scene.ui.status_hud.environment_label.text.contains("光照"),"home temperature and light remain visible without hover")
	scene.player.position=Vector2(1056,564); scene.bag.entries.clear(); scene.bag.add("wood",2); scene.stash.clear(); scene.storage_grids.clear(); panel.open()
	check(not panel.approve() and panel.active and paused and panel.order.issue.contains("木材"),"failed craft stays in menu and identifies missing material")
	check(panel.frame.get_theme_stylebox("panel").border_width_left==0 and panel.frame.find_children("*","Panel",true,false).is_empty(),"manufacturing frame and sections no longer have enclosing borders")
	scene.bag.add("wood",1)
	check(panel.approve() and not panel.active and not paused,"successful craft automatically closes and resumes world")
	check(home.work_preview.visible and home.work_preview.texture==scene.ui.icon("plank"),"queued product icon appears above actual workstation")
	panel._process(0)
	var station_screen: Vector2=home.get_global_transform_with_canvas()*home.stations.workbench.position
	check(panel.meter.visible and panel.meter.position==station_screen+Vector2(-40,40),"work meter anchors below workstation in world view")
	check(scene.ui.status_hud.state_values.size()==5 and scene.ui.status_hud.state_values[0].text.contains("/"),"five state bars display current and maximum values")
	check(panel.right.count("plank")==0 and panel.left.count("wood")==0,"confirmation reserves ingredients without producing instant output")
	home.change_level(1,Vector2(1104,876))
	check(not home.work_preview.visible and panel.order.state=="working","work icon hides on other floors while project is retained")
	home.change_level(0,Vector2(1056,564)); check(home.work_preview.visible,"returning to workshop restores current product preview")
	panel.cancel(); home.update_work_preview()
	check(not home.work_preview.visible and panel.left.count("wood")==3,"cancel hides preview and returns locked materials exactly once")
	scene.ui.toggle_character(); map._process(0); check(not map.visible,"inventory hides circular map")
	scene.free(); paused=false; await process_frame
	print("LOCAL MAP / CRAFTING CHECKS PASSED: ",checks); quit()
