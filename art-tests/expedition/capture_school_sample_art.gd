extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,point: Vector2,center: Vector2,fade: bool=true):
	arena.current_floor=1;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.wall_art.set_physics_process(false);arena.sample_art.set_physics_process(false)
	for piece in arena.wall_art.pieces[1]:piece.modulate.a=1.0
	if fade:arena.wall_art._physics_process(.18)
	arena.sample_art.update_visibility();arena.ui.hide()
	arena.camera.global_position=center;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-sample-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("atrium",Vector2(672,588),Vector2(672,588))
	await shot("foreground-before",Vector2(816,700),Vector2(792,636),false)
	await shot("foreground-after",Vector2(816,700),Vector2(792,636),true)
	await shot("clinic-approach",Vector2(1104,528),Vector2(1130,480))
	await shot("clinic-inside",Vector2(1440,588),Vector2(1392,588))
	arena.free();await process_frame;print("Captured 5 normal-camera samples without HUD/map labels.");quit()
