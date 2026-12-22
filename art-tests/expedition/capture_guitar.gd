extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.activity_visual.tick(0.2);arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/guitar-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false;arena.bag.entries.clear();arena.bag.add("guitar",1)
	arena.survival.hunger=50;arena.survival.sanity=50;arena.player.position=Vector2(876,1140);arena.player.velocity=Vector2.ZERO
	arena.camera.zoom=Vector2(1.5,1.5);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.ui.page="character";arena.ui.menu_open=true;arena.ui.rebuild();arena.ui.show_item("bag","guitar",0);await shot("inventory")
	arena.use_item(0);arena.progress_leisure(6);await shot("playing")
	arena.progress_leisure(9);await shot("completed")
	arena.free();paused=false;await process_frame;quit()
