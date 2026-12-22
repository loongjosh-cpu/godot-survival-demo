extends SceneTree
var scene
var checks:=0
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func verify():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	var home=scene.home_site
	check(home.HOUSE.size==Vector2(816,624),"house footprint enlarged with connected rooms")
	check(scene.clear_line(Vector2(780,564),Vector2(912,564)),"north rooms have a real connecting passage")
	check(scene.clear_line(Vector2(780,396),Vector2(912,396)),"open interior has no remaining internal divider collision")
	var before: float=scene.world_time
	scene.player.position=Vector2(1104,852)
	check(home.interact("stairs_up") and home.level==1 and scene.player.position==Vector2(1104,876),"upstairs E interaction places player clear of return stairs")
	var exclusive:=true
	for body in home.bodies: exclusive=exclusive and (body.collision_layer==1 if body.get_meta("floor")==1 else body.collision_layer==0)
	check(exclusive,"upstairs only its own furniture and walls collide")
	check(home.environment().location.contains("二楼"),"upper indoor landing reports second floor rather than ground floor")
	check(not home.accessible("workbench") and home.point_target(home.stations.workbench.position)=="","other floor facilities cannot be clicked or operated")
	scene.player.position=Vector2(876,564); scene.world_time=12*3600; scene.publish_presentation()
	check(home.environment().location.contains("阳台") and home.environment().light_level==2,"daylight balcony reports full natural light")
	scene.ui.status_hud._process(0)
	check(scene.ui.status_hud.location_label.tooltip_text.contains("充分") and scene.ui.status_hud.clock.position.x>=318,"compact HUD retains balcony environment in location tooltip")
	scene.world_time=22*3600
	check(home.environment().light_level==0,"balcony daylight stops after eighteen hours")
	check(scene.minimap_walls()==home.structure(1),"home minimap uses current-floor architecture without station icons")
	scene.player.position=Vector2(1104,852); check(home.interact("return_1") and home.level==0,"upper-floor stairs return to ground floor")
	scene.player.position=Vector2(600,852); check(home.interact("stairs_down") and home.level==-1,"downstairs interaction reaches basement")
	check(home.environment().location.contains("地下室") and home.environment().light_level==0,"basement reports darkness independently of outdoor daylight")
	check(home.levels[-1].visible and not home.levels[0].visible and not home.levels[1].visible,"floor change hides other floors without destroying their state")
	scene.player.position=Vector2(600,852); scene.ui.toggle_character()
	check(not home.interact("return_-1") and home.level==-1,"paused inventory cannot transition floors")
	scene.ui.back(); check(home.interact("return_-1") and home.level==0,"basement stairs return after closing inventory")
	check(scene.clear_line(Vector2(816,1368),Vector2(936,1368)),"outer attack apron has unobstructed space beyond the gate")
	scene.world_time=before
	check(not scene.persistence_enabled,"test floor exploration writes no gameplay saves")
	scene.free(); paused=false; await process_frame
	print("HOME LEVEL CHECKS PASSED: ",checks); quit()
