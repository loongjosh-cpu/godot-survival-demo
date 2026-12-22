extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/meat-food-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var rack:=make("drying_rack",Vector2(600,1200));var kitchen:=make("basic_kitchen",Vector2(744,1200))
	near(kitchen);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	var panel=arena.homestead.kitchens[kitchen];panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="FOOD-009")[0]);await shot("kitchen");panel.close()
	near(rack);panel=arena.homestead.facilities[rack];panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="FOOD-036")[0]);await shot("rack");panel.close()
	arena.bag.entries.clear()
	for id in ["meat_soup","bone_broth","roast_meat","fried_eggs","smoked_meat_eggs","smoked_meat"]:arena.bag.add(id,2)
	arena.ui.toggle_character();await shot("inventory");arena.ui.back()
	arena.free();paused=false;await process_frame;quit()
