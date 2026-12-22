extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena.home_site._physics_process(0);arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/treadmill-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var id: String=make("treadmill",Vector2(600,1104));make("small_battery",Vector2(744,1104));near(id)
	arena.camera.zoom=Vector2(1.25,1.25);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.training.open(id);await shot("instructions");arena.ui.close_notice(arena.ui.active_dialog)
	arena.training.begin(id);arena.training.step(7.5);arena.activity_visual.tick(0.25);await shot("working")
	arena.training.step(7.5);arena.activity_visual.tick(0);arena.ui.page="health";arena.ui.menu_open=true;arena.ui.rebuild();await shot("fatigue")
	arena.free();paused=false;await process_frame;quit()
