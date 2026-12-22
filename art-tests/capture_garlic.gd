extends "res://expedition/verify_food_expansion.gd"
func shot(name: String):
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/garlic-"+name+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false)
	var nursery:=make("nursery",Vector2(600,1080));var battery:=make("large_battery",Vector2(720,1080))
	arena.power.charge=2000;arena.power.dispatch(arena.world_time);arena.bag.entries.clear();arena.bag.add("garlic_seeds",1);arena.bag.add("garlic",4);near(nursery)
	arena.homestead.open(nursery);await process_frame;await process_frame
	var scroll=arena.ui.panel.get_node("CropChoices0");scroll.scroll_vertical=1000;await shot("sowing")
	arena.ui.back();arena.homestead.start_action(nursery,0,"sow","garlic");arena.homestead.advance_job(arena.homestead.job_key(nursery,0),5)
	arena.homestead.open(nursery);await shot("planted");arena.ui.back()
	arena.medical.infect("parasites",arena.world_time,false);arena.medical.sync_modifiers(arena.survival,arena.world_time);arena.ui.open_health();await shot("parasite-help");arena.ui.back()
	arena.ui.show_item("bag","garlic",0);await shot("raw-use")
	eat("garlic");arena.ui.open_health();await shot("cured")
	print("GARLIC: five actual views; disease fixture only for presentation");quit()
