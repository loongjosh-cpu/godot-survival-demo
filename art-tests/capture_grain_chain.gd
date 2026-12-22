extends "res://expedition/verify_advanced_batch.gd"
func shot(label: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/grain-chain-"+label+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	var mill_id:=make("stone_mill",Vector2(696,1080)); var kitchen_id:=make("basic_kitchen",Vector2(792,1080)); var electric_id:=make("electric_kitchen",Vector2(888,1080)); var battery:=make("large_battery",Vector2(1008,1080)); var greenhouse:=make("greenhouse",Vector2(1128,1056))
	arena.player.position=Vector2(840,1160); await shot("world")
	var mill=arena.homestead.facilities[mill_id]; prepare_fixture(mill,"FOOD-039"); near(mill_id); mill.open(); await shot("mill-flour"); mill.close()
	prepare_fixture(mill,"FOOD-041"); near(mill_id); mill.open(); await shot("mill-sugar"); mill.close()
	var electric=arena.homestead.facilities[electric_id]
	prepare_fixture(electric,"FOOD-016"); near(electric_id); arena.power.charge=1000; electric.open(); await shot("bread"); electric.close()
	prepare_fixture(electric,"FOOD-017"); near(electric_id); electric.open(); await shot("biscuits"); electric.close()
	var kitchen=arena.homestead.kitchens[kitchen_id]
	for recipe in ["FOOD-006","FOOD-023","FOOD-027"]:
		prepare_fixture(kitchen,recipe); near(kitchen_id); kitchen.fuel_left=10; kitchen.open(); await shot(recipe.to_lower()); kitchen.close()
	arena.bag.entries.clear()
	for id in ["wheat","sugarcane","flour","sugar","bread","biscuits","sweet_tomato","jam","vegetable_stew","wheat_seeds","sugarcane_seeds"]:arena.bag.add(id,1)
	arena.ui.toggle_character(); await shot("inventory"); arena.ui.back()
	arena.power.charge=2000; arena.power.dispatch(arena.world_time); near(greenhouse); arena.homestead.open(greenhouse); await process_frame; await process_frame
	arena.ui.panel.get_node("CropChoices0").scroll_vertical=1000; await shot("crops"); arena.ui.back()
	arena.ui.construction_category="加工"; arena.ui.construction_selection="stone_mill"; arena.ui.page="construction"; arena.ui.menu_open=true; arena.ui.rebuild(); await shot("catalogue")
	print("GRAIN CHAIN: eleven actual OpenGL views; explicit material/charge fixtures"); quit()
