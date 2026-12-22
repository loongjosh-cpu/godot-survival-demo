extends SceneTree
const OUTPUT="D:/AI-Art/ComfyUI/output/outdoor-material-study-v1/"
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
	arena.ui.show();arena.ui.status_hud.update_state(arena.presentation_state())
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	check(root.get_texture().get_image().save_png(OUTPUT+label+".png")==OK,"saved "+label)
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.weather.force("clear",false)
	arena.wall_art.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var inventory: Array=arena.containers.duplicate(true)
	var collisions: Array=arena.floor_walls[0].duplicate()
	var old=arena.ground_art
	var roads: Array=old.ROADS.duplicate()
	var connectors: Array=old.connectors.duplicate()
	await shot("before-service",Vector2(1560,1944))
	await shot("before-junction",Vector2(2448,2880))
	await shot("before-entry",Vector2(2496,1272))
	await shot("before-transition",Vector2(2136,2688))
	var order: int=old.get_index();var layer: int=old.z_index
	arena.remove_child(old);old.free()
	var candidate=load("res://expedition/outdoor_material_study.gd").new()
	candidate.arena=arena;candidate.z_index=layer;arena.add_child(candidate);arena.move_child(candidate,order);arena.ground_art=candidate
	check(candidate.ROADS==roads and candidate.connectors==connectors,"material swap preserves exact roads and entrances")
	check(candidate.props.size()==5,"material study retains five existing prop footprints")
	await shot("after-service",Vector2(1560,1944))
	await shot("after-junction",Vector2(2448,2880))
	await shot("after-entry",Vector2(2496,1272))
	await shot("after-sports",Vector2(3336,1680))
	await shot("after-plaza",Vector2(2448,2640))
	await shot("after-transition",Vector2(2136,2688))
	check(JSON.stringify(arena.Layout.DATA.data)==geometry,"all geometry doors and patrol source unchanged")
	check(arena.containers==inventory and arena.containers.size()==22,"all twenty-two containers and their contents unchanged")
	check(arena.floor_walls[0]==collisions,"no physical road or building footprint changes")
	check(arena.zombies.size()==71,"all seventy-one enemies remain in the scene")
	check(not arena.persistence_enabled,"study keeps normal save disabled")
	for zone in range(1,9):
		arena.current_floor=zone;arena.apply_floor();check(not candidate.visible,"outdoor textures hidden in indoor zone "+str(zone))
	var report:={"checks":checks,"failed":failures,"source":"local ComfyUI SDXL base v2 textures with periodic phase atlas","default_scene_changed":false,"world_repeat":384,"atlas_pixels":1024,"base_tile_pixels":256,"texels_per_world_unit":1024.0/384.0}
	var file:=FileAccess.open(OUTPUT+"engine-validation.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
	arena.free();await process_frame
	print("OUTDOOR MATERIAL STUDY: ",checks," checks; failed=",failures);quit(1 if failures else 0)
