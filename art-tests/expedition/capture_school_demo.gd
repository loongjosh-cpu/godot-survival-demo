extends SceneTree
var arena
func _initialize():call_deferred("capture")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	arena.ui.menu_open=false;arena.ui.sync_pause()
	var shots=[['campus',0,Vector2(2496,1272)],['1f',1,Vector2(792,744)],['4f',4,Vector2(696,816)],['canteen',5,Vector2(816,816)],['gym',6,Vector2(960,768)]]
	for shot in shots:
		arena.current_floor=shot[1];arena.apply_floor()
		for enemy in arena.zombies:enemy.set_physics_process(false)
		arena.player.position=shot[2];arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
		arena._update_sprite();arena.refresh_information();arena.publish_presentation();arena.queue_redraw()
		await process_frame;await process_frame;await process_frame
		root.get_texture().get_image().save_png('res://evidence/school-runtime-'+shot[0]+'.png')
	arena.free();await process_frame;print('Captured five real runtime views.');quit()
