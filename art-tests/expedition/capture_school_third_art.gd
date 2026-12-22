extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,point: Vector2,center: Vector2,fade: bool=true):
	arena.current_floor=3;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.wall_art.set_physics_process(false);arena.third_floor_art.set_physics_process(false)
	for piece in arena.wall_art.pieces[3]:piece.modulate.a=1.0
	if fade:arena.wall_art._physics_process(.18)
	arena.third_floor_art.update_visibility();arena.ui.hide()
	arena.camera.global_position=center;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-third-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("inside",Vector2(288,564),Vector2(288,564))
	await shot("clock",Vector2(312,444),Vector2(312,444))
	await shot("approach",Vector2(480,504),Vector2(480,504))
	await shot("south-door",Vector2(480,648),Vector2(480,648))
	await shot("outside-hidden",Vector2(768,768),Vector2(768,768))
	arena.free();await process_frame;print("Captured 5 normal-camera samples without HUD/map labels.");quit()
