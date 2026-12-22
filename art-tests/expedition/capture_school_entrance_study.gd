extends SceneTree
var OUTPUT="D:/AI-Art/ComfyUI/output/school-entrance-study-v1/"
var facade_v2:=false
var clock_visibility: Dictionary={}
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("capture")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func shot(label: String,point: Vector2):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	arena.wall_art._physics_process(1.0);arena.refresh_information();arena.room_visibility.tick();arena._update_sprite()
	for enemy in arena.zombies:enemy.hide()
	arena.ui.status_hud.update_state(arena.presentation_state())
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	check(root.get_texture().get_image().save_png(OUTPUT+label+".png")==OK,"saved "+label)
	var transform: Transform2D=arena.get_global_transform_with_canvas()
	var bounds:=Rect2(transform*Vector2(2478,1104),Vector2(36,36)*transform.get_scale())
	var viewport: Rect2=arena.get_viewport_rect()
	clock_visibility[label]={"player":[point.x,point.y],"fully_inside_camera":viewport.encloses(bounds),"intersects_camera":viewport.intersects(bounds)}
func capture():
	facade_v2=OS.get_cmdline_user_args().has("--facade-v2")
	if facade_v2:OUTPUT="D:/AI-Art/ComfyUI/output/school-entrance-study-v2/"
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.weather.force("clear",false);arena.wall_art.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var inventory: Array=arena.containers.duplicate(true)
	var collisions: Array=arena.floor_walls[0].duplicate()
	var old=arena.ground_art
	var order: int=old.get_index();var layer: int=old.z_index
	arena.remove_child(old);old.free()
	var ground=load("res://expedition/outdoor_material_study.gd").new()
	ground.arena=arena;ground.z_index=layer;arena.add_child(ground);arena.move_child(ground,order);arena.ground_art=ground
	if facade_v2:
		var previous=arena.campus_art;var previous_order: int=previous.get_index();var previous_layer: int=previous.z_index
		arena.remove_child(previous);previous.free()
		var baseline=load("res://expedition/school_entrance_material_study.gd").new()
		baseline.arena=arena;baseline.z_index=previous_layer;arena.add_child(baseline);arena.move_child(baseline,previous_order);arena.campus_art=baseline
	await shot("before-approach",Vector2(2496,1344))
	await shot("before-entry",Vector2(2496,1272))
	await shot("before-door",Vector2(2496,1224))
	old=arena.campus_art;order=old.get_index();layer=old.z_index
	arena.remove_child(old);old.free()
	var candidate=load("res://expedition/school_facade_material_study.gd" if facade_v2 else "res://expedition/school_entrance_material_study.gd").new()
	candidate.arena=arena;candidate.z_index=layer;arena.add_child(candidate);arena.move_child(candidate,order);arena.campus_art=candidate
	check(candidate.buildings.size()==5 and candidate.props.size()==7,"five footprints and seven landmarks retained")
	for prop in candidate.props:
		if prop.get_meta("kind")=="campus-clock":
			check(prop.position==Vector2(2496,1194),"clock bottom anchor unchanged")
			check(Vector2(prop.texture.get_size())*prop.scale==Vector2(240,96),"entrance retains original world canvas")
	await shot("after-approach",Vector2(2496,1344))
	await shot("after-entry",Vector2(2496,1272))
	await shot("after-west",Vector2(2376,1272))
	await shot("after-east",Vector2(2616,1272))
	await shot("after-door",Vector2(2496,1224))
	if facade_v2:
		await shot("after-northwest",Vector2(1800,1224))
		await shot("after-northeast",Vector2(3192,1224))
		check(clock_visibility["after-door"].fully_inside_camera,"clock fits the ordinary near-door camera")
	check(JSON.stringify(arena.Layout.DATA.data)==geometry,"map geometry portals and patrol sources unchanged")
	check(arena.containers==inventory and arena.containers.size()==22,"container contents unchanged")
	check(arena.floor_walls[0]==collisions,"physical footprint unchanged")
	check(arena.zombies.size()==71 and not arena.persistence_enabled,"enemy count and save restriction retained")
	for i in range(arena.portals.size()):
		var entry: Dictionary=arena.portals[i]
		if entry.floor==0 and entry.to==1:
			arena.current_floor=0;arena.player.position=entry.position;arena.apply_floor()
			check(arena.transition_portal(i) and arena.current_floor==1 and not candidate.visible,"real teaching-building entry hides exterior")
			break
	for i in range(arena.portals.size()):
		var entry: Dictionary=arena.portals[i]
		if entry.floor==1 and entry.to==0:
			arena.player.position=entry.position
			check(arena.transition_portal(i) and arena.current_floor==0 and candidate.visible,"real return restores the same exterior instance")
			break
	for zone in range(1,9):
		arena.current_floor=zone;arena.apply_floor();check(not candidate.visible,"exterior hidden indoors "+str(zone))
	var file:=FileAccess.open(OUTPUT+"engine-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"default_scene_changed":false,"facade_v2":facade_v2,"clock_visibility":clock_visibility},"  "));file.close()
	arena.free();await process_frame
	print("ENTRANCE STUDY: ",checks," checks; failed=",failures);quit(1 if failures else 0)
