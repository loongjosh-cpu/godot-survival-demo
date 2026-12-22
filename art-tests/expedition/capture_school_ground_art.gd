extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,point: Vector2,center: Vector2,fade: bool=true):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.ground_art.set_physics_process(false);arena.ground_art.update_visibility()
	arena.wall_art.set_physics_process(false);arena.campus_art.set_physics_process(false)
	if fade:arena.wall_art._physics_process(.18)
	arena.ui.hide()
	arena.camera.global_position=center;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-ground-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("garden-nw",Vector2(2136,1608),Vector2(2136,1608))
	await shot("garden-ne",Vector2(2760,1608),Vector2(2760,1608))
	await shot("garden-sw",Vector2(2136,2256),Vector2(2136,2256))
	await shot("garden-se",Vector2(2760,2256),Vector2(2760,2256))
	await shot("shelter",Vector2(1416,2124),Vector2(1416,2124))
	await shot("court-gate",Vector2(3996,2640),Vector2(3996,2640))
	await shot("school-entry",Vector2(2496,1236),Vector2(2496,1236))
	await shot("workshop-path",Vector2(1116,2484),Vector2(1116,2484))
	# Overview uses the exact runtime scene, explicitly a zoomed review view.
	arena.player.position=Vector2(2304,1584);arena.apply_floor();arena.ui.hide()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	for prop in arena.ground_art.props:
		prop.self_modulate.a=1.0;prop.material=null # Review overview intentionally bypasses per-pixel sight.
	arena.camera.zoom=Vector2(.08,.08);arena.camera.reset_smoothing();arena._update_sprite();arena.camera.force_update_scroll()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-ground-overview.png")
	arena.free();await process_frame;print("Captured 8 normal-camera samples and one zoomed overview without HUD/map labels.");quit()
