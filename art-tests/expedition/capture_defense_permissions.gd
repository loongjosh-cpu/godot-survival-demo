extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	arena.player.position=Vector2(876,1170);arena.home_durability.begin_battle();arena.publish_presentation();arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/defense-permissions-home.png")
	arena.free();paused=false;await process_frame;quit()
