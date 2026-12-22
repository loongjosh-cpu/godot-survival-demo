extends "res://expedition/verify_home_raid.gd"
func shot(name: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/mushroom-"+name+".png")
func verify():
	await setup();var id:=make("mushroom_bed",Vector2(720,1080));var kitchen_id:=make("basic_kitchen",Vector2(960,1080))
	near(id);arena.camera.zoom=Vector2(.75,.75);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	arena.homestead.open(id);await shot("choices")
	arena.ui.back();var plant=arena.home_site.stations[id].plants[0];plant.sow(arena.homestead.crop("mushroom"));plant.water_until=arena.world_time+86400;plant.growth=48
	near(id);arena.homestead.open(id);await shot("mature")
	arena.ui.back();var kitchen=arena.homestead.kitchens[kitchen_id];near(kitchen_id);arena.bag.entries.clear();arena.bag.add("mushroom",2);arena.bag.add("raw_water",1)
	for i in range(kitchen.RECIPES.size()):
		if kitchen.RECIPES[i].id=="FOOD-010":kitchen.choice=i
	kitchen.open();await shot("recipe")
	arena.free();paused=false;await process_frame;quit()
