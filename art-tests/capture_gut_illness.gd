extends "res://expedition/verify_advanced_batch.gd"
func shot(name: String):
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/gut-"+name+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false)
	arena.bag.entries.clear();arena.bag.add("raw_water",1);arena.bag.add("medicine",1);arena.survival.water=40
	arena.ui.toggle_character();arena.ui.show_item("bag","raw_water",0);await shot("raw-water")
	arena.ui.back()
	for id in ["parasites","food_poisoning","gastro"]:arena.medical.infect(id,arena.world_time,false)
	arena.medical.sync_modifiers(arena.survival,arena.world_time)
	arena.ui.open_health();await shot("health")
	var scroll=arena.ui.panel.get_node("HealthStatusList");scroll.scroll_vertical=1000;await shot("health-bottom")
	arena.ui.back();arena.health=50
	for kind in ["scratch","tear","bite","fracture"]:arena.medical.add_wound(kind,arena.world_time)
	arena.medical.diseases.wound_infection=arena.world_time+259200;arena.medical.diseases.zombie_infection=arena.world_time+172800
	arena.ui.show_item("bag","medicine",1);await shot("medicine-all")
	arena.ui.back();arena.publish_presentation();await shot("nine-statuses")
	arena.ui.open_health();await process_frame;await process_frame;arena.ui.panel.get_node("HealthStatusList").scroll_vertical=1000;await shot("nine-bottom")
	arena.ui.back();arena.medical=load("res://systems/injury_state.gd").new();arena.ui.open_health();await shot("healthy")
	print("GUT: seven actual views; ordinary illness states are explicit presentation fixtures");quit()
