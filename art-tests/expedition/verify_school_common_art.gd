extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(value: bool,title: String):
	checks+=1
	if not value:failures+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)
func place(zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for enemy in arena.zombies:enemy.set_physics_process(false)
func stairs_in(zone: int) -> Array:
	var result: Array=[]
	for i in range(arena.portals.size()):
		var e: Dictionary=arena.portals[i]
		if e.floor==zone and e.floor>=1 and e.floor<=4 and e.to>=1 and e.to<=4:result.append(i)
	return result
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	var art=arena.common_art
	var data: String=JSON.stringify(arena.Layout.DATA.data);var stock: Array=arena.containers.duplicate(true)
	check(art.props.size()==53 and art.stairs.size()==12,"42 remaining bases, eleven boards and twelve actual stair portals")
	for zone in range(1,5):
		place(zone,Vector2(216,216))
		var complete:=true
		for furniture in arena.Layout.furniture(zone):
			var represented: Array=[]
			for renderer in [art,arena.sample_art,arena.second_floor_art,arena.third_floor_art,arena.fourth_floor_art]:
				for prop in renderer.props:
					if renderer==art and int(prop.get_meta("zone"))!=zone:continue
					if renderer==arena.sample_art and zone!=1:continue
					if renderer==arena.second_floor_art and zone!=2:continue
					if renderer==arena.third_floor_art and zone!=3:continue
					if renderer==arena.fourth_floor_art and zone!=4:continue
					var foot: Rect2=prop.get_meta("source_footprint") if prop.has_meta("source_footprint") else prop.get_meta("footprint") if prop.has_meta("footprint") else Rect2()
					if foot==furniture.rect and not represented.has(foot):represented.append(foot)
			complete=complete and represented.size()==1
		check(complete,"all original furniture bases represented in floor "+str(zone))
		check(arena.camera.limit_top==-64,"north wall camera overhang visible without altering world size "+str(zone))
		var isolated:=true
		for prop in art.props:isolated=isolated and (prop.visible==(int(prop.get_meta("zone"))==zone))
		check(isolated,"generic furniture isolates floor "+str(zone))
	var valid:=true
	for zone in range(1,5):
		var ids: Array=stairs_in(zone)
		for index in ids:
			var entry: Dictionary=arena.portals[index]
			for other in ids:
				if other==index:continue
				valid=valid and entry.position.distance_to(arena.portals[other].position)>60
			for wall in arena.floor_walls[zone]:valid=valid and not wall.grow(8).has_point(entry.position)
			for wall in arena.floor_walls[entry.to]:valid=valid and not wall.grow(8).has_point(entry.arrival)
	check(valid,"stair interaction circles do not overlap and every origin/arrival clears original walls")
	for zone in [2,3]:
		for index in stairs_in(zone):
			var entry: Dictionary=arena.portals[index]
			place(zone,entry.position)
			var e:=InputEventKey.new();e.physical_keycode=KEY_E;e.pressed=true
			arena._unhandled_input(e)
			check(arena.current_floor==entry.to and arena.player.position==entry.arrival,"real E selects correct stair "+str(zone)+" -> "+str(entry.to)+" at "+str(entry.position))
	# Mouse click uses the same real input path, not direct transition calls.
	for index in stairs_in(2):
		var entry: Dictionary=arena.portals[index]
		place(2,entry.position);arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
		var screen: Vector2=arena.get_canvas_transform()*entry.position
		var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;mouse.position=screen
		arena._unhandled_input(mouse)
		check(arena.current_floor==entry.to,"real click selects separate 2F stair to "+str(entry.to))
	place(2,arena.portals[stairs_in(2)[0]].position)
	arena.ui.menu_open=true;arena.ui.sync_pause()
	var key:=InputEventKey.new();key.physical_keycode=KEY_E;key.pressed=true;arena._unhandled_input(key)
	check(paused and arena.current_floor==2,"inventory blocks real stair input")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	place(0,Vector2(2496,1236));check(not art.visible,"all school generic furniture/stairs hidden outdoors")
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"wall/room/patrol source and full container state unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL COMMON ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
