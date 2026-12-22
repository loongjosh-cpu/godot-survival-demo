extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.publish_presentation();arena.hunting._process(0);await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/hunting-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var trap: String=make("hunting_trap",Vector2(600,1104));var butcher: String=make("butcher_table",Vector2(744,1104))
	near(trap);arena.camera.zoom=Vector2(1.25,1.25);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("empty")
	arena.hunting.random_value=func():return 0.0
	var start: float=arena.world_time;var next: float=(floori(start/86400)+1)*86400.0;arena.world_time=next;arena.hunting.advance(start,next);await shot("ready")
	arena.hunting.open(trap);await shot("inspect");arena.ui.back();paused=false;arena.hunting.collect(trap)
	near(butcher);var panel=arena.homestead.facilities[butcher];panel.open();panel.select_recipe(panel.RECIPES[0]);await shot("butcher")
	panel.close();panel.approve();panel.order.advance(5,arena.survival,arena.advance_calendar)
	arena.ui.toggle_character();await shot("products");arena.ui.back();paused=false
	panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="HUNT-012")[0]);await shot("byproducts")
	arena.free();paused=false;await process_frame;quit()
