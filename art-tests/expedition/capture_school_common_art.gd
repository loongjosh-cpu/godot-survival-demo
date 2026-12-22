extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.wall_art.set_physics_process(false);arena.common_art.set_physics_process(false)
	for piece in arena.wall_art.pieces[zone]:piece.modulate.a=1.0
	if true:arena.wall_art._physics_process(.18)
	arena.common_art.update_visibility();arena.ui.hide()
	arena.camera.global_position=point;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-common-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("classroom",1,Vector2(216,216))
	await shot("blackboard",1,Vector2(216,72))
	await shot("office",1,Vector2(720,216))
	await shot("art",2,Vector2(264,576))
	await shot("meeting",4,Vector2(768,216))
	await shot("instruments",4,Vector2(288,564))
	await shot("rest",4,Vector2(792,552))
	await shot("stairs-west-2f",2,Vector2(132,336))
	await shot("stairs-east-2f",2,Vector2(1404,768))
	await shot("stairs-1f",1,Vector2(132,336))
	await shot("stairs-4f",4,Vector2(132,336))
	for zone in range(1,5):
		arena.current_floor=zone;arena.player.position=Vector2(arena.floor_sizes[zone])/2;arena.apply_floor();arena.ui.hide();arena.player.hide()
		for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
		arena.room_visibility.hide()
		for renderer in [arena.sample_art,arena.second_floor_art,arena.third_floor_art,arena.fourth_floor_art,arena.common_art]:
			renderer.set_physics_process(false)
			for prop in renderer.props:
				if renderer.visible:prop.self_modulate.a=1.0
		for prop in arena.common_art.stairs:prop.self_modulate.a=1.0
		arena.camera.zoom=Vector2(.19,.19);arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
		await process_frame;await process_frame;await process_frame
		root.get_texture().get_image().save_png("res://evidence/school-common-overview-"+str(zone)+".png")
	arena.free();await process_frame;print("Captured 11 normal-camera samples and 4 zoomed overviews without HUD/map labels.");quit()
