extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/raw-fuel-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var kitchen:=make("basic_kitchen",Vector2(600,1200));near(kitchen);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena.bag.entries.clear();arena.bag.add("raw_meat",2,arena.world_time+259200);arena.bag.add("animal_fat",1)
	arena.ui.toggle_character();arena.ui.show_item("bag","raw_meat",0);await shot("detail");arena.ui.back()
	var panel=arena.homestead.kitchens[kitchen];panel.load_fuel("animal_fat");panel.open();await shot("kitchen");panel.close()
	arena.medical.infect("parasites",arena.world_time,false);arena.ui.menu_open=true;arena.ui.page="health";arena.ui.rebuild();await shot("health")
	arena.free();paused=false;await process_frame;quit()
