extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();arena.raids.enabled=false
	var id:=make("composter",Vector2(600,1200));near(id);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.bag.entries.clear();arena.bag.add("bone",2)
	var panel=arena.homestead.facilities[id];panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="COMPOST-003")[0])
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/bone-compost-menu.png")
	panel.close();arena.free();paused=false;await process_frame;quit()
