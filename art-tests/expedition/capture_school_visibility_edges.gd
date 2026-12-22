extends SceneTree
var arena
var suffix:="before"
func _initialize():call_deferred("capture")
func shot(label: String,point: Vector2):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	for actor in arena.zombies:actor.hide();actor.set_physics_process(false)
	arena.ground_art.set_physics_process(false);arena.ground_art.update_visibility()
	arena.ui.hide();arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-edge-"+label+"-"+suffix+".png")
func capture():
	if OS.get_cmdline_user_args().has("after"):suffix="after"
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("shelter-north",Vector2(1260,1872))
	await shot("shelter-east",Vector2(1416,2124))
	await shot("planter-west",Vector2(1752,1584))
	await shot("planter-range",Vector2(1692,1584))
	arena.free();await process_frame;print("EDGE CAPTURE "+suffix);quit()
