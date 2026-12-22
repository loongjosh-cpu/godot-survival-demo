extends "res://expedition/verify_canteen.gd"
func shot(label: String):
	arena.camera.force_update_scroll();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/canteen-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var tank: String=make("water_tank",Vector2(600,1104));arena.home_site.stations[tank].grid.add("water",4)
	arena.bag.entries.clear();arena.bag.add("canteen",1);arena.bag.add("water",5);arena.survival.water=30
	arena.ui.toggle_character();arena.ui.show_item("bag","canteen",0);await shot("empty")
	for n in range(3):Canteen.apply(arena,index(),"fill")
	await shot("partial")
	for n in range(2):Canteen.apply(arena,index(),"fill")
	await shot("full")
	clear_ui();near(tank);arena.utilities.open(tank);arena.ui.show_item("bag","canteen",index());await shot("tank")
	Canteen.apply(arena,index(),"withdraw",true);await shot("tank-transfer")
	clear_ui();near("workbench");arena.bag.add("sheet",1);arena.bag.add("plastic",1);var panel=arena.ui.workbench;panel.open();panel.recipe_category="工具";panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="GEAR-023")[0]);panel.rebuild();await shot("recipe")
	clear_ui();arena.player.position=Vector2(840,1104);arena.camera.global_position=arena.player.position;arena.camera.zoom=Vector2(1.8,1.8);arena.camera.reset_smoothing();arena.drops.discard(index());await shot("ground")
	arena.free();paused=false;await process_frame;quit()
