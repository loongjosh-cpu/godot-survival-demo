extends "res://expedition/verify_home_raid.gd"
func shot(name: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/beds-"+name+".png")
func verify():
	await setup();var last:=""
	for index in range(4):last=make(["wood_bed","iron_bed","comfortable_bed","luxury_bed"][index],Vector2(648+index*120,672))
	arena.player.position=Vector2(900,760);arena.camera.zoom=Vector2(.75,.75);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	arena.construction.open_catalog();arena.ui.construction_category="休息";arena.ui.construction_selection="luxury_bed";arena.ui.rebuild();await shot("catalogue")
	arena.ui.back();near(last);arena.survival.energy=10;arena.home_site.interact(last);await shot("selection")
	await click(arena.ui.panel.global_position+Vector2(150,155));arena.update_sleep(2.5);await shot("progress")
	arena.free();paused=false;await process_frame;quit()
