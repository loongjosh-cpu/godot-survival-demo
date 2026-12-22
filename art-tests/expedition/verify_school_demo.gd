extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,title: String):
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)
func freeze_actors():
	for enemy in arena.zombies:enemy.set_physics_process(false)
func walkable(point: Vector2) -> bool:
	for shape in arena.floor_walls[arena.current_floor]:
		if shape.grow(7).has_point(point):return false
	return Rect2(Vector2.ZERO,Vector2(arena.world_size)).grow(-7).has_point(point)
func verify():
	print("DEMO: loading scene")
	var scene=load("res://expedition/school_demo.tscn")
	if scene==null:check(false,"new scene loads");quit(1);return
	print("DEMO: instantiating")
	arena=scene.instantiate();print("DEMO: adding scene");root.add_child(arena);print("DEMO: scene ready");arena.set_physics_process(false);arena.raids.enabled=false
	freeze_actors();arena.deploy();freeze_actors();await physics_frame
	check(arena.floor_sizes.size()==9,"campus, four school floors and four annex zones")
	check(arena.zombies.size()==71,"64 main map plus seven annex patrol actors")
	check(arena.containers.size()==22,"all original twenty-two positions retained")
	var additions:=0
	for entry in arena.containers:
		var binding: Dictionary=arena.school_loot.rules.points[entry.design_id]
		if str(entry.design_id).begins_with("S"):additions+=1
		check(entry.generated and entry.generation==1 and not entry.loot.is_empty() and entry.loot_pool==binding.pool and entry.loot_grade==binding.grade,"approved fixed first generation: "+entry.design_id)
	check(additions==6,"six formerly empty points now use approved supply")
	for zone in range(9):
		arena.current_floor=zone;arena.apply_floor();freeze_actors()
		check(arena.world_size==arena.floor_sizes[zone],"camera/navigation zone dimensions "+str(zone))
		var other_hidden:=true
		for i in range(arena.zombies.size()):
			if arena.enemy_floors[i]!=zone:other_hidden=other_hidden and not arena.zombies[i].visible and arena.zombies[i].collision_layer==0
		check(other_hidden,"foreign zone enemies cannot render or collide "+str(zone))
		check(arena.room_visibility.blockers.size()<=128,"visibility shader capacity "+str(zone))
		var destinations:=true;var origins:=true
		for portal in arena.portals:
			if portal.to==zone:destinations=destinations and walkable(portal.arrival)
			if portal.floor==zone:origins=origins and walkable(portal.position)
		check(destinations,"all incoming portal arrivals physically clear "+str(zone))
		check(origins,"all outgoing portal triggers physically clear "+str(zone))
		var routes_clear:=true;var starts_clear:=true
		for i in range(arena.zombies.size()):
			if arena.enemy_floors[i]!=zone:continue
			var enemy=arena.zombies[i];starts_clear=starts_clear and walkable(enemy.position)
			for point in enemy.patrol_route.points:routes_clear=routes_clear and walkable(point)
		check(starts_clear,"staggered patrol starts clear "+str(zone))
		var separated:=true;var outside_doors:=true
		for i in range(arena.zombies.size()):
			if arena.enemy_floors[i]!=zone:continue
			for j in range(i):
				if arena.enemy_floors[j]==zone:separated=separated and arena.zombies[i].position.distance_to(arena.zombies[j].position)>=18
			for entry in arena.doors.entries:
				if entry.floor==zone and not entry.open:outside_doors=outside_doors and not entry.rect.grow(8).has_point(arena.zombies[i].position)
		check(separated and outside_doors,"patrol starts do not overlap actors or closed doors "+str(zone))
		check(routes_clear,"all patrol waypoints clear actual geometry "+str(zone))
	check(arena.portals.size()==28,"both stairs between four floors and all annex entrances linked")
	arena.current_floor=0;arena.apply_floor();freeze_actors();arena.player.position=arena.portals[0].position
	check(arena.transition_portal(0) and arena.current_floor==1,"actual main portal reaches 1F")
	freeze_actors();arena.player.position=arena.portals[1].position
	check(arena.transition_portal(1) and arena.current_floor==0,"actual reverse portal returns to campus")
	freeze_actors();arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=arena.portals[0].position
	check(not arena.transition_portal(0),"inventory blocks zone transitions")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	arena.current_floor=4;arena.apply_floor();freeze_actors()
	var door: Dictionary
	for entry in arena.doors.entries:
		if entry.floor==4:door=entry;break
	check(not door.is_empty(),"fourth floor has real shared door system")
	var center: Vector2=door.rect.get_center();arena.player.position=center+Vector2(0,24) if door.rect.size.x>door.rect.size.y else center+Vector2(24,0)
	var index: int=arena.doors.entries.find(door)
	check(arena.doors.begin(index,arena.player),"fourth floor door usable from corridor")
	arena.doors._physics_process(1.5)
	check(door.open and door.body.collision_layer==0,"door opens physical passage after approved operation time")
	# Real physics: every actor in representative zones must move, not merely own route data.
	arena.health=0
	for zone in [0,1,2,3,4,5,6]:
		arena.current_floor=zone;arena.apply_floor();freeze_actors()
		var origins: Dictionary={}
		var maximum: Dictionary={};var initial_cursor: Dictionary={};var advanced: Dictionary={}
		for i in range(arena.zombies.size()):
			if arena.enemy_floors[i]==zone:
				origins[i]=arena.zombies[i].position;maximum[i]=0.0;initial_cursor[i]=arena.zombies[i].patrol_route.cursor;advanced[i]=false;arena.zombies[i].set_physics_process(true)
		var operated:=false
		for frame in range(3000):
			await physics_frame
			for i in origins:
				maximum[i]=maxf(maximum[i],arena.zombies[i].position.distance_to(origins[i]))
				advanced[i]=advanced[i] or arena.zombies[i].patrol_route.cursor!=initial_cursor[i]
			for entry in arena.doors.entries:
				if entry.floor==zone and entry.actor!=null and entry.actor!=arena.player:operated=true
		var moving:=true
		for i in origins:
			if maximum[i]<8 or not advanced[i]:
				moving=false;printerr("STUCK: zone=",zone," enemy=",i," at=",arena.zombies[i].position," target=",arena.zombies[i].patrol_route.points[arena.zombies[i].patrol_route.cursor]," velocity=",arena.zombies[i].velocity," state=",arena.zombies[i].state," wait=",arena.zombies[i].patrol_route.wait_left)
				var e=arena.zombies[i];var g=arena.static_navigation();printerr("GRID: ",g.is_point_solid(Vector2i(e.position/24))," -> ",g.is_point_solid(Vector2i(e.patrol_route.points[e.patrol_route.cursor]/24))," collisions=",e.get_slide_collision_count())
				for c in range(e.get_slide_collision_count()):
					var hit=e.get_slide_collision(c);printerr("HIT: ",hit.get_collider().get_path()," at ",hit.get_collider().global_position)
		check(moving,"all real actors move and advance route waypoints over 50 simulation seconds "+str(zone))
		if zone>0:check(operated,"real patrol actors operate zone doors "+str(zone))
		freeze_actors()
	check(not arena.persistence_enabled,"prototype gameplay saves remain disabled")
	arena.free();paused=false;await process_frame
	print("SCHOOL DEMO: ",checks," checks; failed=",failures);quit(1 if failures else 0)
