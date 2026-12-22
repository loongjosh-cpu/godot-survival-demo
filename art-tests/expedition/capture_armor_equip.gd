extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/armor-equip-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false;arena.bag.entries.clear();arena.bag.add("cloth_bag",1);arena.backpacks.equip(0,0)
	arena.bag.add("iron_armor",1);arena.backpacks.equip(0,1);arena.receive_zombie_hit(20,"normal")
	arena.bag.add("leather_armor",1);arena.ui.toggle_character();arena.ui.show_item("tool","iron_armor",1);await shot("worn")
	arena.ui.show_item("bag","leather_armor",0);await shot("candidate")
	arena.free();paused=false;await process_frame;quit()
