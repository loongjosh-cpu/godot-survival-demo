extends "res://expedition/verify_advanced_batch.gd"
func shot(label: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/food-expansion-v1-"+label+".png")
func bottom(slot: int):
	await process_frame; await process_frame
	arena.ui.panel.get_node("CropChoices%d" % slot).scroll_vertical=1000
	await process_frame; await process_frame
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var ordinary:=make("small_planter",Vector2(600,1080)); var thermal_id:=make("basic_kitchen",Vector2(720,1080)); var nursery:=make("nursery",Vector2(840,1080)); var greenhouse:=make("greenhouse",Vector2(936,1056)); var electric_id:=make("electric_kitchen",Vector2(1080,1080)); var battery:=make("large_battery",Vector2(1200,1080))
	arena.power.charge=1000; arena.world_time=12*3600; arena.power.dispatch(arena.world_time)
	near(ordinary); arena.homestead.open(ordinary); await bottom(0); await shot("ordinary-crops"); arena.ui.back()
	near(nursery); arena.homestead.open(nursery); await bottom(0); await shot("nursery-crops"); arena.ui.back()
	near(greenhouse); arena.homestead.open(greenhouse); arena.ui.selected_plant_slot=5; arena.ui.rebuild(); await bottom(5); await shot("greenhouse-crops"); arena.ui.back()
	var thermal=arena.homestead.kitchens[thermal_id]; near(thermal_id); prepare_fixture(thermal,"FOOD-005"); thermal.fuel_left=10; thermal.open(); await shot("tomato-stew"); thermal.close()
	prepare_fixture(thermal,"FOOD-007"); thermal.fuel_left=0; thermal.open(); await shot("cold-salad"); thermal.close()
	var electric=arena.homestead.facilities[electric_id]; near(electric_id); prepare_fixture(electric,"FOOD-026"); arena.power.charge=0; electric.open(); await shot("cold-juice"); electric.close()
	arena.bag.entries.clear()
	for id in ["cucumber","tomato","strawberry","watermelon","tomato_stew","salad","watermelon_juice"]: arena.bag.add(id,1)
	arena.ui.toggle_character(); arena.ui.show_item("bag","watermelon_juice",6); await shot("food-inventory"); arena.ui.back()
	arena.set_phase("field"); arena.current_floor=2; arena.apply_floor(); arena.player.position=Vector2(576,888); arena.camera.reset_smoothing(); arena._update_sprite(); arena.refresh_information(); arena.publish_presentation(); await shot("school-seeds")
	print("FOOD EXPANSION: eight actual rendered views; stock and charge are explicit screenshot fixtures"); arena.free(); paused=false; quit()
