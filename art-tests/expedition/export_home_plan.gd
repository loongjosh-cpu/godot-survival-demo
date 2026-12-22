extends SceneTree
func _initialize():call_deferred("export_plan")
func box(rect: Rect2) -> Array:return [rect.position.x,rect.position.y,rect.size.x,rect.size.y]
func export_plan():
	var arena=load("res://expedition/raid_test.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var home=arena.home_site;var stations: Array=[];var walls: Array=[];var fences: Array=[]
	for station in home.stations.values():
		if station.floor==0 and station.get("enabled",true):stations.append({"id":station.id,"name":station.name,"rect":box(station.foot)})
	for rect in home.building_walls(0):walls.append(box(rect))
	for rect in home.fences(0):fences.append(box(rect))
	arena.world_time=arena.raids.Schedule.FIRST;arena.raids.sync(arena.world_time)
	var first_spawn: Array=[]
	for actor in arena.raids.actors:first_spawn.append([actor.position.x,actor.position.y])
	var data={"scene":"raid_test.tscn","cell":24,"size":[home.SIZE.x,home.SIZE.y],"compound":box(home.COMPOUND),"house":box(home.HOUSE),"defense":box(home.DEFENSE_AREA),"walls":walls,"fences":fences,"stations":stations,"first_spawn":first_spawn,"note":"2026-10-19纵向分区；左上原点，X向右/Y向下"}
	var folder:=ProjectSettings.globalize_path("res://").path_join("../docs/地图").simplify_path()
	DirAccess.make_dir_recursive_absolute(folder)
	var file=FileAccess.open(folder.path_join("家园防御坐标-v3.json"),FileAccess.WRITE);file.store_string(JSON.stringify(data,"  "));file.close()
	arena.free();paused=false;await process_frame;quit()
