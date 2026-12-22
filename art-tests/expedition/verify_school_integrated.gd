extends SceneTree
const Types=preload("res://expedition/school_container_types.gd")
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,title: String):
	checks+=1
	if ok:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)
func place(zone: int,point: Vector2):
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.room_visibility.tick()
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data);var before: Array=arena.containers.duplicate(true)
	check(arena.container_appearance!=null,"default school uses dedicated container appearance component")
	for i in range(arena.containers.size()):
		var entry: Dictionary=arena.containers[i];var point: Vector2=arena.container_position(i)
		place(entry.floor,point+Vector2(0,18))
		var prefix: String=Types.info(str(entry.type)).prefix
		var prop: Sprite2D=arena.container_sprites[i];var anchor: Vector2=prop.position
		check(prop.texture.resource_path.ends_with(prefix+"-closed-v1.png"),"correct closed art for "+str(entry.design_id))
		var original: Dictionary=entry.duplicate(true)
		entry.unlocked=true;entry.progress=entry.duration
		arena.update_props()
		check(prop.texture.resource_path.ends_with("-closed-v1.png"),"completed search does not leave lid open "+str(entry.design_id))
		check(arena.container_access_line(i),"front interaction ignores only target base "+str(entry.design_id))
		arena.begin_search(i)
		arena.ui.sync_pause();arena.container_appearance.refresh()
		check(arena.ui.menu_open and arena.ui.loot_container==i and paused and prop.texture.resource_path.ends_with(prefix+"-open-v1.png"),"real search opens correct container session and pauses "+str(entry.design_id))
		var open_scale: Vector2=prop.scale
		arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause();arena.container_appearance.refresh()
		check(prop.position==anchor and prop.scale==open_scale and prop.texture.resource_path.ends_with(prefix+"-closed-v1.png"),"close restores original lid with stable transform "+str(entry.design_id))
		arena.containers[i]=original
	# Doors across all eight indoor zones: both sides, blockers, pause and exclusion.
	for zone in range(1,9):
		var valid:=true;var count:=0
		for i in range(arena.doors.entries.size()):
			var door: Dictionary=arena.doors.entries[i]
			if door.floor!=zone:continue
			count+=1
			var n:=Vector2.DOWN if door.rect.size.x>door.rect.size.y else Vector2.RIGHT
			for sign_value in [-1,1]:
				place(zone,door.rect.get_center()+n*24*sign_value)
				valid=valid and arena.doors.accessible(i,arena.player)
			var a: Vector2=door.rect.get_center()-n*24;var b: Vector2=door.rect.get_center()+n*24
			place(zone,a);valid=valid and not arena.clear_line(a,b)
		check(valid,"every closed door in zone "+str(zone)+" has accessible approaches and blocks LOS; count "+str(count))
	place(1,Vector2(216,336))
	var d: Dictionary=arena.doors.entries[0];arena.player.position=arena.doors.approach(0,arena.player.position)
	check(arena.doors.begin(0,arena.player),"actual door operation starts at valid approach")
	arena.ui.menu_open=true;arena.ui.sync_pause();var elapsed: float=d.elapsed
	arena.doors._physics_process(2.0);arena.container_appearance._physics_process(2.0)
	check(paused and d.elapsed==elapsed and not d.open and not arena.doors.begin(0,arena.player),"pause guards prevent explicit door/fade updates and new operations")
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.doors.cancel_player()
	# A wall must still stop interaction; exempting the target cannot exempt any other blocker.
	var target:=0;place(int(arena.containers[target].floor),Vector2(216,336))
	check(not arena.container_access_line(target),"closed room wall/door still blocks container line")
	for zone in range(9):
		place(zone,Vector2(144,360));var scope:=true
		for i in range(arena.containers.size()):scope=scope and (arena.container_sprites[i].visible==(arena.containers[i].floor==zone))
		check(scope,"container rendering remains scoped to zone "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.containers==before,"complete container state and source geometry/patrol data conserved")
	arena.free();paused=false;await process_frame
	print("SCHOOL INTEGRATED: ",checks," checks; failed=",failures);quit(1 if failures else 0)
