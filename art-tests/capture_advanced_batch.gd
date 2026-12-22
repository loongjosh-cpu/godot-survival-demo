extends "res://expedition/verify_advanced_batch.gd"
func shot(label: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/advanced-v1-"+label+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var battery:=make("small_battery",Vector2(600,1080)); var id:=make("electric_kitchen",Vector2(720,1080)); var kitchen=arena.homestead.facilities[id]
	arena.player.position=Vector2(816,1152); arena.camera.reset_smoothing(); arena.feedback_time=0; arena._update_sprite(); arena.publish_presentation(); await shot("kitchen-world")
	near(id); prepare_fixture(kitchen,"MAT-006"); arena.power.charge=50; kitchen.open(); await shot("electric-ready"); assert(kitchen.approve())
	kitchen.order.advance(7.5,arena.survival,arena.advance_calendar); kitchen.open(); await shot("power-outage"); kitchen.close(); arena.power.charge=50; kitchen.order.advance(7.5,arena.survival,arena.advance_calendar)
	near(id); arena.power.open(id); await shot("power-management"); arena.ui.back()
	var bench=arena.ui.workbench; near("workbench"); prepare_fixture(bench,"MAT-017"); bench.open(); await shot("advanced-materials"); bench.close()
	var sewing_id:=make("sewing_table",Vector2(720,720)); var sewing=arena.homestead.facilities[sewing_id]; near(sewing_id); prepare_fixture(sewing,"GEAR-015"); sewing.open(); await shot("sewing-presets"); sewing.close()
	reset_inventory(); arena.bag.add("expedition_pack",1); assert(arena.backpacks.equip(0,3)); arena.bag.add_at("polymer",1,6,4); arena.bag.add_at("carbon_plate",1,0,4); arena.bag.add_at("tactical_pack",1,4,2)
	arena.ui.menu_open=true; arena.ui.page="character"; arena.ui.rebuild(); await shot("forty-character"); arena.ui.back()
	near("storage"); arena.home_site.interact("storage"); await shot("forty-storage"); arena.ui.back()
	near(sewing_id); sewing.open(); await shot("forty-production")
	print("ADVANCED BATCH: nine real rendered views captured; charge and cargo are explicit presentation fixtures"); arena.free(); paused=false; quit()
