extends "res://expedition/verify_compost.gd"
func shot(id: String):
	arena._update_sprite();arena.publish_presentation()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/compost-"+id+".png")
func verify():
	await setup();station_id=make("composter",Vector2(600,1200));brewer=arena.homestead.facilities[station_id]
	arena.camera.zoom=Vector2(.85,.85);clean("COMPOST-001");arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	brewer.open();await shot("panel");brewer.approve();tick(86400);await shot("working")
	brewer.open();await shot("active");brewer.close();arena.construction.open_catalog();arena.ui.construction_category="加工";arena.ui.construction_selection="composter";arena.ui.rebuild();await shot("catalogue")
	arena.free();paused=false;quit()
