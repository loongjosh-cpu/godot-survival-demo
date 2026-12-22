extends SceneTree
const OUTPUT="res://evidence/school-loot/"
var arena
var checks:=0
var failures:=0
var inventories: Array=[]
func _initialize():call_deferred("capture")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func index_of(id: String) -> int:
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:return i
	return -1
func place(index: int,offset: float):
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
	arena.current_floor=arena.containers[index].floor;arena.player.position=arena.container_position(index)+Vector2(0,offset);arena.apply_floor()
	for actor in arena.zombies:actor.set_physics_process(false);actor.hide()
	arena.room_visibility.tick();arena.wall_art._physics_process(1);arena._update_sprite();arena.refresh_information();arena.publish_presentation()
	arena.camera.reset_smoothing();arena.camera.force_update_scroll()
func save(label: String):
	await process_frame;await process_frame;await process_frame
	var frame:=root.get_texture().get_image()
	check(frame.get_size()==Vector2i(960,540) and frame.save_png(OUTPUT+label+".png")==OK,"actual normal frame "+label)
func capture():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;arena.school_loot.rng.seed=11102026;arena.deploy();arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	arena.weather.force("clear",false)
	for entry in arena.containers:inventories.append({"id":entry.design_id,"pool":entry.loot_pool,"grade":entry.loot_grade,"capacity":entry.capacity.duplicate(),"loot":entry.loot.duplicate(true),"generation":entry.generation})
	for id in ["S01","S02","S03","S04","S05","S06","C06","C14"]:
		var index:=index_of(id);place(index,36)
		check(arena.containers[index].generated and not arena.containers[index].loot.is_empty(),"approved supply exists "+id)
		await save("world-"+id)
	for id in ["C04","C14"]:
		var index:=index_of(id);place(index,18)
		# Presentation fixture only; real tool/fee completion is covered by verify_school_loot.
		arena.containers[index].unlocked=true;arena.containers[index].progress=arena.containers[index].duration
		arena.begin_search(index);arena.ui.sync_pause();arena.container_appearance.refresh()
		check(paused and arena.accessible_store() and arena.ui.loot_container==index,"real paused grid presentation "+id)
		await save("inventory-"+id)
	var unchanged:=true
	for before in inventories:
		var entry: Dictionary=arena.containers[index_of(before.id)]
		unchanged=unchanged and entry.loot==before.loot and entry.generation==before.generation
	check(unchanged,"screens do not reroll, add or take any inventory")
	check(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"actors, points and save restriction preserved")
	var file:=FileAccess.open(OUTPUT+"capture-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"inventories":inventories,"loot_seed":11102026,"presentation_fixture":true},"  "))
	arena.free();paused=false;await process_frame
	print("SCHOOL LOOT CAPTURE: ",checks," checks; failed=",failures);quit(1 if failures else 0)
