extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.wall_art.set_physics_process(false);arena.annex_art.set_physics_process(false)
	for piece in arena.wall_art.pieces[zone]:piece.modulate.a=1.0
	if true:arena.wall_art._physics_process(.18)
	arena.annex_art.update_visibility();arena.ui.hide()
	arena.camera.global_position=point;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-annex-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("dining",5,Vector2(552,672))
	await shot("kitchen",5,Vector2(444,216))
	await shot("kitchen-sink",5,Vector2(936,216))
	await shot("dry",5,Vector2(1200,576))
	await shot("wash",5,Vector2(1224,876))
	await shot("court",6,Vector2(972,444))
	await shot("bleacher",6,Vector2(708,624))
	await shot("equipment",6,Vector2(816,1128))
	await shot("maintenance",6,Vector2(1344,1128))
	await shot("guard",7,Vector2(288,144))
	await shot("workbench",8,Vector2(288,144))
	for zone in range(5,9):
		arena.current_floor=zone;arena.player.position=Vector2(arena.floor_sizes[zone])/2;arena.apply_floor();arena.ui.hide()
		for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
		arena.room_visibility.hide()
		for prop in arena.annex_art.props:
			if prop.visible:prop.self_modulate.a=1.0
		arena.camera.zoom=Vector2(.19,.19);arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
		await process_frame;await process_frame;await process_frame
		root.get_texture().get_image().save_png("res://evidence/school-annex-overview-"+str(zone)+".png")
	arena.free();await process_frame;print("Captured 11 normal-camera samples and 4 zoomed overviews without HUD/map labels.");quit()
