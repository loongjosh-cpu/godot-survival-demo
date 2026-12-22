extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func wait_render():
	await process_frame;await process_frame;await process_frame
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for actor in arena.zombies:actor.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var stock: Array=arena.containers.duplicate(true)
	var baseline_walls: Array=arena.floor_walls[0].duplicate()
	arena.current_floor=0;arena.player.position=Vector2(1560,1944);arena.apply_floor()
	arena.ui.menu_open=false;arena.ui.sync_pause()
	var map=arena.ui.local_map
	check(map.project(arena.player.position)==Vector2(22,22),"own position projects to circular map centre")
	var projected: Vector2=map.project(arena.player.position+Vector2(120,0))
	check(projected.is_equal_approx(Vector2(33,22)),"north-up map preserves world distance without heading rotation")
	check(not map.visible_roads().is_empty(),"nearby existing outdoor roads reach minimap")
	var art=arena.ground_art
	check(art.location_label(Vector2(1560,1944))=="西后勤路","western existing route has consistent HUD name")
	check(art.location_label(Vector2(3336,1680))=="东体育路","eastern existing route has consistent HUD name")
	check(art.location_label(Vector2(2448,2640))=="前庭主路","broad central apron has an outdoor location")
	check("南侧横路" in art.location_label(Vector2(2448,2880)),"junction identifies existing crossing without a direction arrow")
	check(art.location_label(Vector2(3996,2196))=="室外球场","existing sports ground keeps its use")
	check(art.location_label(Vector2(3000,1800))=="草地","unmarked open ground is not called a blocked area")
	check(art.location_label(Vector2(2520,3024))=="南侧横路边","arrival exactly on road edge retains useful location text")
	check("西后勤路" in arena.presentation_state().location,"real HUD snapshot uses outdoor road name")
	# Render the actual minimap Control in an isolated transparent viewport.
	var viewport:=SubViewport.new();viewport.size=Vector2i(64,64);viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
	var probe=load("res://expedition/local_minimap.gd").new();probe.ui=arena.ui;viewport.add_child(probe);probe.position=Vector2(8,8)
	await wait_render()
	var image:=viewport.get_texture().get_image()
	var own: Color=image.get_pixel(30,30)
	check(own.r>.85 and own.g>.75 and own.b<.8,"real rendered map centre contains the bright self dot")
	check(image.get_pixel(30,35).is_equal_approx(Color("566555")),"real map renders road beneath self marker")
	check(image.get_pixel(10,30).is_equal_approx(Color("172520")),"map preserves terrain background off the road")
	check(image.get_pixel(8,8).a<.01 and image.get_pixel(51,51).a<.01,"road geometry stays inside circular mask")
	var bytes: PackedByteArray=image.get_data()
	arena.facing=Vector2.LEFT
	await wait_render()
	check(viewport.get_texture().get_image().get_data()==bytes,"turning does not create an orientation arrow or rotate map")
	arena.zombies[0].position=arena.player.position+Vector2(24,0)
	arena.containers[0].loot={"gold":999}
	await wait_render()
	check(viewport.get_texture().get_image().get_data()==bytes,"enemy and container contents do not leak onto minimap")
	arena.containers.assign(stock)
	for zone in range(1,9):
		arena.current_floor=zone;arena.player.position=Vector2(144,360);arena.apply_floor()
		check(arena.minimap_roads().is_empty() and map.visible_roads().is_empty(),"campus roads absent in indoor zone "+str(zone))
	arena.ui.menu_open=true;arena.ui.sync_pause();probe._process(0)
	check(paused and not probe.visible,"inventory pause hides map with existing UI")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	arena.set_phase("home");probe._process(0)
	check(probe.visible and arena.minimap_roads().is_empty(),"home keeps self dot without importing school roads")
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.floor_walls[0]==baseline_walls,"road art preserves complete geometry and patrol source")
	check(arena.containers==stock,"road art preserves all twenty-two containers and original supplies")
	check(not arena.persistence_enabled,"wayfinding does not enable saves")
	viewport.free();arena.free();paused=false;await process_frame
	print("SCHOOL WAYFINDING: ",checks," checks; failed=",failures);quit(1 if failures else 0)
