extends "res://expedition/verify_home_power.gd"
func shot(label: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/cold-garden-v1-"+label+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var fridge:=make("fridge",Vector2(600,1080)); var freezer:=make("freezer",Vector2(720,1080)); var nursery:=make("nursery",Vector2(840,1080)); var greenhouse:=make("greenhouse",Vector2(936,1056)); var battery:=make("large_battery",Vector2(1176,1080))
	arena.power.charge=5000; arena.world_time=12*3600; arena.power.dispatch(arena.world_time)
	arena.player.position=Vector2(828,1140); arena.camera.reset_smoothing(); arena.feedback_time=0; arena._update_sprite(); arena.publish_presentation(); await shot("world")
	arena.bag.entries.clear(); var grid=arena.home_site.stations[fridge].grid; grid.add("potato",6); grid.add("cabbage",4); near(fridge); arena.home_site.interact(fridge); arena.home_site.update_appearance(); await shot("fridge-inventory"); arena.ui.back(); arena.home_site.update_appearance()
	near(fridge); arena.home_site.interact(fridge); arena.home_site.update_appearance(); arena.ui.set_process(false); arena.ui.hide(); await shot("fridge-open-world"); arena.ui.show(); arena.ui.set_process(true); arena.ui.back(); arena.home_site.update_appearance()
	var large=arena.home_site.stations[freezer].grid; large.add_at("carrot",5,9,11); near(freezer); arena.home_site.interact(freezer); await shot("freezer-inventory"); arena.ui.back()
	for i in range(6):
		var plant=arena.home_site.stations[greenhouse].plants[i]; plant.sow(arena.homestead.crop(["potato","cabbage","carrot"][i%3])); plant.water_until=arena.world_time+86400; plant.growth=i*3
	arena.power.mount(greenhouse); near(greenhouse); arena.homestead.open(greenhouse); await shot("six-slots")
	arena.ui.selected_plant_slot=5; arena.ui.rebuild(); await shot("sixth-slot"); arena.ui.back()
	near(nursery); arena.homestead.open(nursery); await shot("nursery"); arena.ui.back()
	near(greenhouse); arena.power.open(greenhouse); await shot("power-list"); arena.ui.back()
	arena.construction.open_catalog(); arena.ui.construction_category="种植"; arena.ui.construction_selection="greenhouse"; arena.ui.rebuild(); await shot("greenhouse-catalogue")
	arena.ui.construction_category="仓储"; arena.ui.construction_selection="freezer"; arena.ui.rebuild(); await shot("freezer-catalogue")
	print("COLD GARDEN: ten real rendered views; fridge-open-world intentionally hides HUD/menu; power/crops/cargo are explicit fixtures"); arena.free(); paused=false; quit()
