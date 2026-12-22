extends "res://expedition/verify_home_power.gd"
func shot(id: String):
	arena.player.position=Vector2(1100,600);arena.player.z_index=600;arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/durability-"+id+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	arena.bag.entries.clear();var store=arena.grid_for_store();store.entries.clear();store.add("wood",6);store.add("potato",2,arena.world_time+9000);arena.sync_store(-1)
	arena.home_durability.begin_battle();await shot("before")
	arena.home_durability.hit("storage",200);await shot("storage-spill")
	arena.home_durability.hit("workbench",150);await shot("workbench-gone")
	arena.free();paused=false;await process_frame;quit()
