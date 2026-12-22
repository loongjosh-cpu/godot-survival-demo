extends SceneTree
const OUTPUT="res://evidence/school-service-materials/"
var arena
var baseline:=false
var checks:=0
var failures:=0
var routes: Array=[]
func _initialize():call_deferred("capture")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func shot(label: String,point: Vector2):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	arena.wall_art._physics_process(1.0);arena.refresh_information();arena.room_visibility.tick();arena._update_sprite()
	for enemy in arena.zombies:enemy.hide()
	arena.ui.status_hud.update_state(arena.presentation_state())
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	check(root.get_texture().get_image().save_png(OUTPUT+("before-" if baseline else "after-")+label+".png")==OK,"saved "+label)
func capture():
	baseline=OS.get_cmdline_user_args().has("--before")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if baseline:
		var original: Texture2D=load("res://expedition/art/school/demo-campus-workshop.svg")
		check(original.get_image().save_png(OUTPUT+"original-workshop.png")==OK,"export original workshop")
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.weather.force("clear",false);arena.wall_art.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var inventory: Array=arena.containers.duplicate(true)
	await shot("workshop",Vector2(720,2484))
	await shot("guard",Vector2(972,2664))
	await shot("workshop-route",Vector2(1116,2484))
	await shot("guard-south",Vector2(720,2928))
	await shot("south-gate",Vector2(2520,3024))
	if not baseline:
		for prop in arena.campus_art.props:
			check(arena.campus_art.buildings[int(prop.get_meta("building"))].encloses(prop.transform*prop.get_rect()),"landmark inside source building: "+str(prop.get_meta("kind")))
			if prop.get_meta("kind")=="campus-workshop":
				var frame: Rect2=prop.transform*Rect2(Vector2(41,42)*3+prop.offset,Vector2(72,54)*3)
				check(frame.is_equal_approx(Rect2(684,2388,72,54)),"workshop art aligns original southern doorway")
		for i in range(arena.portals.size()):
			var entry: Dictionary=arena.portals[i]
			if entry.floor!=0 or entry.to not in [7,8]:continue
			check(arena.campus_art.portal_building_index(entry)==(4 if entry.to==7 else 3),"portal paints only its actual destination building")
			arena.current_floor=0;arena.player.position=entry.position;arena.apply_floor()
			check(arena.transition_portal(i) and arena.current_floor==entry.to,"actual entry "+str(entry.name))
			for j in range(arena.portals.size()):
				var back: Dictionary=arena.portals[j]
				if back.floor!=arena.current_floor or back.to!=0:continue
				arena.player.position=back.position
				check(arena.transition_portal(j) and arena.current_floor==0,"actual return "+str(entry.name));break
		# The workshop's approved 72-wide passage between the two original buildings.
		var clear:=true
		for point in [Vector2(720,2484),Vector2(936,2484),Vector2(1116,2484),Vector2(1116,2640),Vector2(1116,2808)]:
			for wall in arena.floor_walls[0]:clear=clear and not wall.grow(8).has_point(point)
		check(clear,"workshop dogleg retains usable clearance along the original route")
		var grid: AStarGrid2D=arena.static_navigation(0)
		for route in [["south gate to guard",Vector2(2520,3024),Vector2(972,2664)],["south gate to workshop",Vector2(2520,3024),Vector2(720,2484)],["guard to workshop",Vector2(972,2664),Vector2(720,2484)]]:
			var path: PackedVector2Array=grid.get_point_path(arena.nearest_cell(grid,route[1]),arena.nearest_cell(grid,route[2]))
			var valid: bool=not path.is_empty();var length:=0.0
			for step in range(1,path.size()):
				valid=valid and arena.clear_line(path[step-1],path[step]);length+=path[step-1].distance_to(path[step])
			if not path.is_empty():valid=valid and arena.clear_line(route[1],path[0]) and arena.clear_line(path[-1],route[2])
			check(valid,"static route stays connected: "+str(route[0]))
			routes.append({"label":route[0],"world_length_between_grid_centers":length,"static_navigation_only":true,"clear":valid})
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.containers==inventory,"all geometry patrols and inventories conserved")
	check(arena.containers.size()==22 and arena.zombies.size()==71 and not arena.persistence_enabled,"counts and save restriction unchanged")
	var file:=FileAccess.open(OUTPUT+("before" if baseline else "after")+"-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"baseline":baseline,"routes":routes},"  "));file.close()
	arena.free();await process_frame
	print("SERVICE MATERIALS: ",checks," checks; failed=",failures);quit(1 if failures else 0)
