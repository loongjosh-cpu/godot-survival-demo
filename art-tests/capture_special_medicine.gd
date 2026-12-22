extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(id: String):
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/special-medical-"+id+".png")
func capture():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false)
	arena.bag.entries.clear()
	for id in ["painkiller","strong_painkiller","stimulant"]:arena.bag.add(id,1)
	arena.medical.add_wound("fracture",arena.world_time)
	arena.ui.toggle_character();arena.ui.show_item("bag","stimulant",2)
	await shot("inventory")
	arena.ui.back();arena.medical.treat("strong_painkiller",100,arena.world_time);arena.medical.treat("stimulant",100,arena.world_time)
	arena.ui.open_health();await shot("health");arena.ui.back();arena.ui.back()
	await shot("hud")
	arena.advance_calendar(6480);arena.ui.open_health();await shot("fatigue")
	arena.free();paused=false;quit()
