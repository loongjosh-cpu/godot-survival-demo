extends "res://expedition/verify_preserved_food.gd"
func shot(id: String):
	arena._update_sprite();arena.publish_presentation()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/preserve-"+id+".png")
func verify():
	await setup();dry_id=make("drying_rack",Vector2(600,1200));vat_id=make("pickling_vat",Vector2(744,1200));dry=arena.homestead.facilities[dry_id];vat=arena.homestead.facilities[vat_id]
	fixture(dry,"FOOD-034");arena.player.position=Vector2(672,1310);arena.camera.zoom=Vector2(.85,.85);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	near(dry_id);dry.open();await shot("drying-panel");dry.approve();tick(43200);await shot("working")
	fixture(vat,"FOOD-032");vat.open();await shot("pickling-panel");vat.close()
	arena.bag.entries.clear();arena.bag.add("dried_mushrooms",1);arena.bag.add("pickled_vegetables",1);arena.bag.add("pickled_cucumber",1);arena.ui.toggle_character();await shot("foods");arena.ui.back()
	arena.construction.open_catalog();arena.ui.construction_category="加工";arena.ui.construction_selection="drying_rack";arena.ui.rebuild();await shot("rack-catalogue")
	arena.ui.construction_selection="pickling_vat";arena.ui.rebuild();await shot("vat-catalogue")
	arena.free();paused=false;quit()
