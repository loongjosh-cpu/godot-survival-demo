extends SceneTree
var arena
func _initialize():call_deferred("capture")
func shot(id: String,state: String):
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
	var index:=-1
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:index=i;break
	var entry: Dictionary=arena.containers[index]
	arena.current_floor=entry.floor;arena.player.position=arena.container_position(index)+Vector2(0,18);arena.apply_floor()
	for enemy in arena.zombies:enemy.set_physics_process(false);enemy.hide()
	arena.wall_art.set_physics_process(false);arena.wall_art._physics_process(.18)
	if state=="open":
		entry.unlocked=true;entry.progress=entry.duration;arena.begin_search(index);arena.ui.sync_pause()
	arena.container_appearance.refresh();arena.room_visibility.tick();arena.ui.hide()
	arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-integrated-"+id+"-"+state+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for id in ["C01","C02","C03","C04","C05","C06","C08","C11","C14","S01","S03","S05","S06"]:await shot(id,"closed")
	await shot("C06","open");await shot("C06","closed")
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
	arena.current_floor=0;arena.player.position=Vector2(2496,1236);arena.apply_floor();arena.ui.hide()
	for enemy in arena.zombies:enemy.hide();enemy.set_physics_process(false)
	arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/school-integrated-campus.png")
	arena.free();await process_frame
	print("Captured nine actual container types and medical open/close with real session.");quit()
