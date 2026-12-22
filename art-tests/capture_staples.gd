extends "res://expedition/verify_advanced_batch.gd"
func shot(label: String):
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/staples-"+label+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena)
	var mill_id:=make("stone_mill",Vector2(600,1080));var thermal_id:=make("basic_kitchen",Vector2(696,1080));var nursery:=make("nursery",Vector2(840,1080));var battery:=make("large_battery",Vector2(960,1080))
	var mill=arena.homestead.facilities[mill_id];prepare_fixture(mill,"FOOD-040");near(mill_id);mill.open();await shot("rice-mill");mill.close()
	var kitchen=arena.homestead.kitchens[thermal_id]
	for rid in ["FOOD-002","FOOD-008","FOOD-015","FOOD-019","FOOD-020","FOOD-021","FOOD-022"]:
		prepare_fixture(kitchen,rid);near(thermal_id);kitchen.fuel_left=10;kitchen.open();await shot(rid.to_lower());kitchen.close()
	arena.bag.entries.clear()
	for id in ["corn","pumpkin","paddy","rice","corn_cake","pumpkin_soup","pumpkin_cake","cooked_rice","fried_rice","rice_porridge","pumpkin_porridge"]:arena.bag.add(id,1)
	arena.ui.toggle_character();await shot("inventory");arena.ui.back()
	reset_inventory();arena.bag.add("paddy_seeds",1);arena.bag.add("raw_water",2);near(nursery);arena.power.charge=1000;arena.power.dispatch(arena.world_time)
	assert(arena.homestead.start_action(nursery,0,"sow","paddy"));arena.homestead.advance_job(arena.homestead.job_key(nursery,0),5);arena.homestead.open(nursery);await shot("paddy-water");arena.ui.back()
	arena.homestead.open(nursery);arena.home_site.stations[nursery].plants[0].clear();arena.ui.rebuild();await process_frame;await process_frame
	arena.ui.panel.get_node("CropChoices0").scroll_vertical=1000;await shot("crop-list")
	print("STAPLES: eleven real rendered views; explicit test inventory and charge");quit()
