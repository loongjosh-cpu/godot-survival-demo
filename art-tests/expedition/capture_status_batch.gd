extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.activity_visual.tick(0);arena.publish_presentation()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/status-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var id: String=make("sofa",Vector2(600,1104));near(id);arena.survival.sanity=50;arena.survival.hunger=50
	arena.camera.zoom=Vector2(1.25,1.25);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.begin_leisure("sofa",id);arena.progress_leisure(5);await shot("sofa")
	arena.stop_leisure();near("bed");arena.survival.energy=10;arena.begin_sleep("bed",2);arena.update_sleep(2.5)
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("sleep")
	arena.stop_sleep();arena.survival.apply_buff("sweet");arena.survival.apply_buff("warm");arena.survival.insomnia_since=arena.world_time
	arena.survival.hangovers[str(floori(arena.world_time/86400))]=20;arena.ui.open_health();await shot("health")
	arena.ui.back();arena.bag.entries.clear();arena.bag.add("sleeping_pill",1);arena.bag.add("whiskey",1);arena.bag.add("fermented_liquid",1);arena.ui.page="character";arena.ui.menu_open=true;arena.ui.rebuild();await shot("inventory")
	arena.use_item(1);await shot("wine-confirm")
	arena.free();paused=false;await process_frame;quit()
