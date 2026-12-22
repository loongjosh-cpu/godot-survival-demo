extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(name: String,point: Vector2,center: Vector2,fade: bool=true):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.wall_art.set_physics_process(false);arena.campus_art.set_physics_process(false)
	if fade:arena.wall_art._physics_process(.18)
	arena.ui.hide()
	arena.camera.global_position=center;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.refresh_information();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-campus-"+name+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("school-south",Vector2(2496,1236),Vector2(2496,1236))
	await shot("school-west",Vector2(1692,768),Vector2(1692,768))
	await shot("school-east",Vector2(3300,768),Vector2(3300,768))
	await shot("school-north",Vector2(2496,108),Vector2(2496,108))
	await shot("canteen",Vector2(864,1188),Vector2(864,1188))
	await shot("loading",Vector2(1368,648),Vector2(1368,648))
	await shot("vents",Vector2(540,180),Vector2(540,180))
	await shot("gym",Vector2(3384,864),Vector2(3384,864))
	await shot("gym-south",Vector2(3960,1440),Vector2(3960,1440))
	await shot("workshop",Vector2(720,2478),Vector2(720,2478))
	# Overview uses the exact runtime scene, explicitly a zoomed review view.
	arena.player.position=Vector2(2304,1584);arena.apply_floor();arena.ui.hide()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.camera.zoom=Vector2(.08,.08);arena.camera.reset_smoothing();arena._update_sprite();arena.camera.force_update_scroll()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-campus-overview.png")
	arena.free();await process_frame;print("Captured 10 normal-camera samples and one zoomed overview without HUD/map labels.");quit()
