extends "res://expedition/verify_home_raid.gd"
func shot(name: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/sandbag-"+name+".png")
func verify():
	await setup();arena.raids.gate_open=true;arena.raids.apply_gate()
	for p in [Vector2(768,1536),Vector2(816,1536),Vector2(864,1536),Vector2(912,1536)]:make("sandbag",p)
	arena.player.position=Vector2(876,1490);arena.camera.zoom=Vector2(.75,.75);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await shot("world")
	arena.construction.open_catalog();arena.ui.construction_category="防御";arena.ui.construction_selection="sandbag";arena.ui.rebuild()
	await shot("catalogue")
	arena.free();paused=false;await process_frame;quit()
