extends SceneTree
var arena
func _initialize():call_deferred("capture")
func freeze():
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	for e in arena.zombies:e.set_physics_process(false)
func save_view(id: String):
	await physics_frame
	await physics_frame
	arena.camera.force_update_scroll()
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/hospital-"+id+".png")
func capture():
	arena=load("res://expedition/expedition_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;freeze();arena.select_field_map("hospital")
	arena.ui.page="departure";arena.ui.menu_open=true;arena.ui.rebuild()
	await save_view("departure")
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.deploy();freeze()
	for spec in [[9,Vector2(984,1320),"clinic"],[10,Vector2(1752,552),"ward"],[11,Vector2(2616,384),"reserve"]]:
		arena.current_floor=spec[0];arena.player.position=spec[1];arena.apply_floor();freeze()
		arena._update_sprite();arena.player.reset_physics_interpolation()
		arena.camera.reset_smoothing();arena.refresh_information();arena.publish_presentation()
		await save_view(spec[2])
	quit()
