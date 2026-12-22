extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/maintenance-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var id: String=make("wood_box",Vector2(600,1104));make("small_planter",Vector2(744,1104));make("small_battery",Vector2(888,1104))
	near(id);arena.camera.zoom=Vector2(1.25,1.25);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.maintenance.open(id);await shot("menu")
	arena.ui.back();arena.maintenance.confirm_demolish(id);await shot("confirmation");arena.ui.back()
	arena.maintenance.begin(id,"move",Vector2(600,1200),0);arena.maintenance.progress(id,2.5);await shot("working")
	arena.maintenance.progress(id,2.5);near(id);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("moved")
	arena.maintenance.open(id);await shot("after")
	arena.free();paused=false;await process_frame;quit()
