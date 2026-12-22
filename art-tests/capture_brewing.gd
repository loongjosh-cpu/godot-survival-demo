extends "res://expedition/verify_home_raid.gd"
func shot(id: String):
	arena._update_sprite();arena.publish_presentation()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/brewing-"+id+".png")
func verify():
	await setup();var brewer_id:=make("brewer",Vector2(600,1200));make("distiller",Vector2(744,1200))
	arena.player.position=Vector2(720,1296);arena.camera.zoom=Vector2(.85,.85);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	var panel=arena.homestead.facilities[brewer_id];near(brewer_id);panel.open();await shot("recipe")
	panel.approve();arena.advance_calendar(3600);await shot("working")
	panel.open();await shot("active-panel");panel.close()
	arena.construction.open_catalog();arena.ui.construction_category="加工";arena.ui.construction_selection="brewer";arena.ui.rebuild();await shot("catalogue")
	arena.free();paused=false;quit()
