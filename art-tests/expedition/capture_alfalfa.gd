extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.publish_presentation();arena.homestead.queue_redraw();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/alfalfa-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var planter:=make("small_planter",Vector2(600,1104));var compost:=make("composter",Vector2(744,1104))
	var plant=arena.home_site.stations[planter].plants[0];plant.sow(arena.homestead.crop("alfalfa"));plant.growth=plant.target()
	near(planter);arena.camera.zoom=Vector2(2,2);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("plant")
	arena.bag.entries.clear();arena.bag.add("alfalfa",6);arena.bag.add("alfalfa_seeds",1);near(compost)
	var panel=arena.homestead.facilities[compost];panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="COMPOST-002")[0]);await shot("compost");panel.close()
	arena.ui.toggle_character();arena.ui.show_item("bag","alfalfa",0);await shot("inventory");arena.ui.back()
	arena.free();paused=false;await process_frame;quit()
