extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func cell(point: Vector2) -> Vector2i: return Vector2i(floori(point.x/24),floori(point.y/24))
func reachable(a: Vector2,b: Vector2) -> bool:
	return not arena.navigation.is_point_solid(cell(a)) and not arena.navigation.is_point_solid(cell(b)) and arena.navigation.get_point_path(cell(a),cell(b)).size() > 0
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); arena.deploy()
	# Route baseline tests open doors; closed gates have separate physics/AI tests.
	for entry in arena.doors.entries: entry.open = true
	arena.apply_geometry(); arena.refresh_information()
	check(arena.containers.size() == 16,"sixteen finite searchable containers across two floors")
	check(arena.zombies.size() == 28,"enemy population includes outdoor and differentiated indoor encounters")
	arena.player.position = Vector2(432,340); arena.transition_portal(0)
	check(arena.world_size == Vector2i(1536,1056) and arena.navigation.region.size == Vector2i(64,44),"expanded floor has full navigation extent")
	check(arena.camera.limit_right == 1536 and arena.camera.limit_bottom == 1056,"camera covers enlarged floor")
	for floor_index in [1,2]:
		arena.current_floor = floor_index; arena.apply_floor()
		for enemy in arena.zombies: enemy.set_physics_process(false)
		var origin := Vector2(768,912)
		var all_rooms := true
		for room in arena.Layout.rooms(floor_index):
			var target: Vector2 = room.rect.position+Vector2(36,60)
			all_rooms = all_rooms and reachable(origin,target)
		check(all_rooms,"all nine room areas reachable on floor %d" % floor_index)
		var all_containers := true; var all_capacities := true
		for i in range(arena.containers.size()):
			if int(arena.containers[i].floor) != floor_index: continue
			var target: Vector2 = arena.container_position(i)+Vector2(0,20)
			all_containers = all_containers and reachable(origin,target) and arena.clear_line(target,arena.container_position(i))
			all_capacities = all_capacities and arena.grid_for_store(i).totals() == arena.containers[i].loot
		check(all_containers,"all searchable approaches reachable and visible on floor %d" % floor_index)
		check(all_capacities,"every floor %d container inventory fits finite capacity" % floor_index)
		var safe_spawns := true
		for i in range(arena.zombies.size()):
			if arena.enemy_floors[i] == floor_index: safe_spawns = safe_spawns and reachable(origin,arena.zombies[i].home)
		check(safe_spawns,"enemy starts clear of walls and furniture on floor %d" % floor_index)
		var safe_arrivals := true
		for portal in arena.portals:
			if portal.to == floor_index: safe_arrivals = safe_arrivals and reachable(origin,portal.arrival)
		check(safe_arrivals,"all entry and stair arrivals reachable on floor %d" % floor_index)
		# A blocked north corridor must not force combat: west/south route remains.
		for x in range(29,35):
			for y in range(14,18): arena.navigation.set_point_solid(Vector2i(x,y),true)
		check(reachable(Vector2(192,384),Vector2(1344,768)),"alternate ring route survives blocked north corridor on floor %d" % floor_index)
		# With both main corridors blocked, central room still connects west/east.
		for x in range(29,35):
			for y in range(30,34): arena.navigation.set_point_solid(Vector2i(x,y),true)
		check(reachable(Vector2(480,576),Vector2(1056,576)),"central shortcut remains third route on floor %d" % floor_index)
		arena._build_navigation()
	arena.current_floor = 1; arena.apply_floor(); arena.player.position = Vector2(1248,768)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	arena.camera.reset_smoothing(); await process_frame; await process_frame
	var point: Vector2 = root.get_final_transform()*(arena.get_global_transform_with_canvas()*Vector2(1320,768))
	for pressed in [true,false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = point; event.global_position = point
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
	check(arena.destination.x > 1200 and arena.intent == "move","native click beyond old map edge is not clamped")
	for i in range(100): arena._physics_process(1.0/60); await physics_frame
	check(arena.player.position.x > 1300,"actual automatic movement works in enlarged east wing")
	# Walk a full route with geometry active; disable actors to isolate wall/furniture navigation.
	for enemy in arena.zombies: enemy.collision_layer = 0
	arena.player.position = Vector2(768,912); arena.destination = Vector2(192,384); arena.intent = "move"
	Engine.time_scale = 8
	for i in range(240):
		arena._physics_process(1.0/60); await physics_frame
		if arena.intent == "": break
	Engine.time_scale = 1
	check(arena.player.position.distance_to(Vector2(192,384)) < 12,"actual walking route navigates lobby rooms and turns to west stair")
	arena.player.position = Vector2(1392,768)
	check(arena.transition_portal(4) and arena.current_floor == 2,"east staircase reaches second floor independently")
	check(not arena.navigation.is_point_solid(Vector2i(32,23)),"second floor discards first floor planter obstacle")
	arena.player.position = Vector2(1392,768)
	check(arena.transition_portal(5) and arena.current_floor == 1,"east staircase returns to first floor")
	arena.ui.toggle_character(); await process_frame
	check(not arena.ui.board.get_parent() is ScrollContainer and arena.ui.panel.get_global_rect().encloses(arena.ui.board.get_global_rect()),"expanded school keeps full backpack layout")
	check(not arena.persistence_enabled,"expanded map testing does not write save files")
	print("SCHOOL DESIGN CHECKS PASSED: ",checks); quit()
