extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,point: Vector2,center: Vector2,fade: bool=true):
	arena.current_floor=4;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.wall_art.set_physics_process(false);arena.fourth_floor_art.set_physics_process(false)
	for piece in arena.wall_art.pieces[4]:piece.modulate.a=1.0
	if fade:arena.wall_art._physics_process(.18)
	arena.fourth_floor_art.update_visibility();arena.ui.hide()
	arena.camera.global_position=center;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-fourth-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("portraits-west",Vector2(696,888),Vector2(696,888))
	await shot("portraits-east",Vector2(864,888),Vector2(864,888))
	await shot("history",Vector2(768,960),Vector2(768,960))
	await shot("archive",Vector2(1248,192),Vector2(1248,192))
	await shot("approach",Vector2(1248,336),Vector2(1248,336))
	arena.free();await process_frame;print("Captured 5 normal-camera samples without HUD/map labels.");quit()
