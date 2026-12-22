extends "res://expedition/measure_school_limited_combat.gd"
## Fixed route driver for the playable hospital. Test policy is separate from game rules.
const ROUTES := {
	"ambulance": {"target":"H20", "up":[], "down":[], "exit":0},
	"ward": {"target":"H28", "up":[[10,"B"]], "down":[[9,"A"]], "exit":1},
	"ward-west": {"target":"H28", "up":[[10,"A"]], "down":[[9,"A"]], "exit":1},
	"reserve": {"target":"H35", "up":[[10,"B"],[11,"B"]], "down":[[10,"C"],[9,"C"]], "exit":0},
	"reserve-east": {"target":"H35", "entry":[Vector2(2904,1488),Vector2(2796,1488)], "up":[[10,"B"],[11,"B"]], "down":[[10,"C"],[9,"C"]], "exit":0},
	"reserve-west": {"target":"H35", "up":[[10,"C"],[11,"C"]], "down":[[10,"C"],[9,"C"]], "exit":0},
	"reserve-upper": {"target":"H35", "up":[[10,"C"],[11,"C"]], "down":[[10,"B"],[9,"B"]], "exit":0},
}
const C_RETREAT := {"down":[[10,"C"],[9,"C"]], "exit":0}
const SOUTH_HALL_ENTRY := Vector2(1740, 588)
var reference_only := false
var screenshot_enabled := false
var output_name := ""
const PlayerNavigation = preload("res://expedition/hospital_player_navigation.gd")
var route_graphs: Dictionary = {}
var combat_floor := 9
var observation_seconds := 0
var edge_observation := false
var evidence_tag := ""
var upper_wait := 0
var upper_cautious := false
var upper_north := false
var prepared_loadout := false
var east_withdrawal := false
var upper_abort_requested := false
var phase_start := 0
var split_stops := false
var split_p17_lane := false
var west_lanes := false

func load_patrol_override(path: String) -> bool:
	var candidates = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not candidates is Array or candidates.size() != 12:
		return false
	var first: int = arena.hospital_specs.size() - candidates.size()
	for i in range(candidates.size()):
		var spec: Dictionary = candidates[i]
		if spec.id != arena.hospital_specs[first + i].id or spec.kind != arena.hospital_specs[first + i].kind:
			return false
		arena.hospital_specs[first + i] = spec
		var index := 71 + first + i
		var actor = arena.zombies[index]
		arena.place_patrol(actor, 0.0)
		if not arena.patrol_start_clear(actor, 11, index):
			return false
	var lifecycle = arena.school_enemies
	lifecycle.slots.clear()
	lifecycle.configure(arena)
	return lifecycle.slots.size() == arena.zombies.size()

func apply_p17_lane_candidate() -> bool:
	var start := Vector2(2448, 516)
	var finish := Vector2(2448, 624)
	var shift := Vector2(24, 0)
	var corners := [start, start + shift, finish + shift, finish]
	var blockers: Array = arena.floor_walls[11].duplicate()
	for door in arena.doors.entries:
		if door.floor == 11:
			blockers.append(door.rect)
	for edge in range(1, corners.size()):
		for shape in blockers:
			if arena.room_visibility.intersects(shape.grow(7), corners[edge - 1], corners[edge]):
				return false
	var changed := 0
	for i in range(arena.hospital_specs.size()):
		if not str(arena.hospital_specs[i].id).begins_with("P17-"):
			continue
		var route = arena.zombies[i + 71].patrol_route
		var points := PackedVector2Array()
		var stops := {}
		var detour := false
		var completed := 0
		for j in range(route.points.size()):
			var p: Vector2 = route.points[j]
			if p == start and j + 1 < route.points.size() and route.points[j + 1] == p + Vector2(0, 12):
				points.append(p)
				detour = true
			if route.point_waits.has(str(j)):
				stops[str(points.size())] = route.point_waits[str(j)]
			points.append(p + shift if detour else p)
			if detour and p == finish:
				points.append(p)
				detour = false
				completed += 1
		if completed != 1 or detour or points.size() != route.points.size() + 2 or stops.size() != route.point_waits.size():
			return false
		if not route.configure_loop(points, stops):
			return false
		route.cursor = 1
		changed += 1
	return changed == 4

func apply_stop_candidate() -> bool:
	var shared := Vector2(2448,552)
	var replacements := {"P15":Vector2(2412,552), "P17":Vector2(2448,588)}
	var actors_changed := 0
	for i in range(arena.hospital_specs.size()):
		var id: String = arena.hospital_specs[i].id
		var group := id.get_slice("-", 0)
		if not replacements.has(group):
			continue
		var route = arena.zombies[i + 71].patrol_route
		var stops: Dictionary = route.point_waits.duplicate()
		var removed := 0
		var added := 0
		for j in range(route.points.size()):
			var point: Vector2 = route.points[j]
			var key := str(j)
			if point == shared and is_equal_approx(float(stops.get(key, 0)), 1.0):
				stops.erase(key)
				removed += 1
			elif point == replacements[group]:
				if stops.has(key):
					return false
				stops[key] = 1.0
				added += 1
		var expected := 1 if group == "P15" else 2
		if removed != expected or added != expected:
			return false
		route.point_waits = stops
		actors_changed += 1
	return actors_changed == 8

func apply_phase_candidate() -> bool:
	if phase_start == 0:
		return true
	for i in range(arena.hospital_specs.size()):
		if arena.hospital_specs[i].id != "P17-3":
			continue
		var index := i + 71
		var actor = arena.zombies[index]
		var old_points: PackedVector2Array = actor.patrol_route.points
		if phase_start < 0 or phase_start >= old_points.size():
			return false
		var points := PackedVector2Array()
		var waits := {}
		for j in range(old_points.size()):
			var original := (j + phase_start) % old_points.size()
			points.append(old_points[original])
			if actor.patrol_route.point_waits.has(str(original)):
				waits[str(j)] = actor.patrol_route.point_waits[str(original)]
		var old_position: Vector2 = actor.position
		actor.position = points[0]
		if not arena.patrol_start_clear(actor, 11, index):
			actor.position = old_position
			return false
		actor.patrol_route.configure_loop(points, waits)
		actor.patrol_route.cursor = 1
		actor.home = points[0]
		return true
	return false

func combat_disengage_requested() -> bool:
	return upper_pressure_exceeded()

func upper_pressure_exceeded() -> bool:
	if not upper_cautious or retreating or arena.current_floor != 11 or arena.phase != "field":
		return false
	if upper_abort_requested:
		return true
	var threatening := 0
	for i in range(arena.zombies.size()):
		var actor = arena.zombies[i]
		if arena.enemy_floors[i] != 11 or actor.health <= 0 or actor.state not in ["chase","attack"]:
			continue
		if actor.position.distance_to(arena.player.position) <= 90 and arena.can_observe(actor.position):
			threatening += 1
	if threatening < 2 and arena.health >= 65:
		return false
	upper_abort_requested = true
	event("upper_abort_pressure", {"visible_pursuers":threatening, "health":arena.health})
	return true

func approach_upper_hall() -> bool:
	var start: float = arena.map_elapsed
	event("upper_landing", {"planned_wait":upper_wait, "health":arena.health})
	# Upper-floor patrols tick on the active floor. Vary the interval after landing.
	for frame in range(upper_wait * 60):
		if arena.phase != "field" or arena.health < 45:
			return false
		if visible_nearby_enemy() >= 0 or arena.hit_stun > 0:
			break
		await physics_frame
		sample_trace()
	event("upper_depart_landing", {"waited":arena.map_elapsed-start, "health":arena.health})
	if not await walk(SOUTH_HALL_ENTRY, "C stair to south hall"):
		return false
	event("upper_hall_entered", {"health":arena.health})
	if upper_north:
		if not await walk(Vector2(1656, 312), "north via public west hall"):
			return false
		if not await walk(Vector2(1752, 228), "rear transfer hall"):
			return false
		event("upper_north_entered", {"health":arena.health})
	return true

func visible_nearby_enemy() -> int:
	for i in range(arena.zombies.size()):
		var actor = arena.zombies[i]
		if arena.enemy_floors[i] != arena.current_floor or actor.health <= 0:
			continue
		if actor.position.distance_to(arena.player.position) <= 108 and arena.can_observe(actor.position):
			return i
	return -1

func defend() -> bool:
	if upper_cautious and upper_abort_requested and retreating and arena.current_floor == 11:
		return false
	if upper_cautious and not retreating and arena.current_floor == 11:
		var target := nearest_threat()
		if target < 0:
			return false
		var actor = arena.zombies[target]
		if actor.state not in ["chase","attack"] or actor.position.distance_to(arena.player.position) > 30:
			return false
	if not retreating and arena.current_floor < combat_floor:
		if case_data.profile != "club-reserve":
			return false
		var threat := nearest_threat()
		if threat < 0 or (not engaged.has(threat) and not engaged.is_empty()):
			return false
		var actor = arena.zombies[threat]
		if actor.position.distance_to(arena.player.position) > 30 or actor.state not in ["chase", "attack"]:
			return false
	return await super.defend()

func wait_door(index: int) -> bool:
	var door: Dictionary = arena.doors.entries[index]
	var result: bool = await super.wait_door(index)
	if not result and arena.phase == "field":
		print("DOOR PROBE: ", door.rect, " player=", arena.player.position,
			" approach=", arena.doors.approach(index, arena.player.position),
			" accessible=", arena.doors.accessible(index, arena.player),
			" operation=", arena.doors.operation(arena.player))
	return result

func clear_permanent_segment(from: Vector2, to: Vector2) -> bool:
	for wall in arena.floor_walls[arena.current_floor]:
		if arena.room_visibility.intersects(wall.grow(PlayerNavigation.CLEARANCE), from, to):
			return false
	return true

func next_route_door(goal: Vector2) -> int:
	var zone: int = arena.current_floor
	if not route_graphs.has(zone):
		route_graphs[zone] = PlayerNavigation.new(arena.floor_sizes[zone], arena.floor_walls[zone])
	var graph = route_graphs[zone]
	var path: PackedVector2Array = graph.route(arena.player.position, goal, clear_permanent_segment)
	for step in range(1, path.size()):
		for i in range(arena.doors.entries.size()):
			var door: Dictionary = arena.doors.entries[i]
			if door.floor == zone and not door.open and arena.room_visibility.intersects(door.rect.grow(PlayerNavigation.CLEARANCE), path[step-1], path[step]):
				return i
	return -1

func walk(goal: Vector2, label: String) -> bool:
	var origin: Vector2 = arena.player.position
	var start: float = arena.map_elapsed
	arena.cancel_command()
	# Pick and operate doors from the open-door plan, then issue one ground
	# destination. A ground command alone does not open a closed door.
	for attempt in range(30):
		if arena.can_reach_hospital_point(arena.player.position, goal):
			break
		var door := next_route_door(goal)
		if door < 0:
			break
		if not await wait_door(door):
			return false
		arena.cancel_command()
	var previous := origin
	var stalled := 0
	for frame in range(15000):
		if arena.phase != "field":
			return false
		if upper_pressure_exceeded():
			arena.cancel_command()
			return false
		if arena.player.position.distance_to(goal) <= 5 and arena.player_clear_path(arena.player.position, goal):
			arena.cancel_command()
			trip.legs.append({"label":label,"zone":arena.current_floor,"from":[origin.x,origin.y],"to":[goal.x,goal.y],"seconds":arena.map_elapsed-start})
			return true
		if await defend():
			if upper_pressure_exceeded():
				return false
			stalled = 0
		if arena.phase != "field":
			return false
		if arena.intent == "" or stalled > 60:
			if arena.hit_stun <= 0 and arena.attack_time < 0:
				# A zombie may close a door after the command starts.
				if stalled > 180:
					break
				if stalled > 60 and stalled % 30 == 1:
					var door := next_route_door(goal)
					if door >= 0:
						arena.cancel_command()
						if not await wait_door(door):
							return false
						stalled = 0
				movement_command(goal)
		await physics_frame
		sample_trace()
		stalled = stalled + 1 if arena.player.position.distance_squared_to(previous) < .001 and arena.hit_stun <= 0 else 0
		previous = arena.player.position
	event("movement_attempt_stopped", {"label":label,"goal":[goal.x,goal.y]})
	return false

func event(kind: String, detail: Dictionary = {}):
	super.event(kind, detail)
	if kind in ["door_attempt_stopped","movement_attempt_stopped","stairs_used","stairs_interrupted","container_approach","search_interrupted","extraction_reached","observe_from_forecourt","observation_finished","leave_observation_early","upper_landing","upper_depart_landing","upper_hall_entered","upper_abort_pressure"]:
		print(kind, " @ ", arena.player.position, " t=", snappedf(arena.map_elapsed,.1), " ", detail)

func isolate_actors():
	if not reference_only:
		return
	arena.field_pursuit.set_physics_process(false)
	for actor in arena.zombies:
		actor.set_physics_process(false)
		actor.collision_layer = 0
		actor.collision_mask = 0
		actor.hide()

func setup(label: String):
	arena = load("res://expedition/expedition_demo.tscn").instantiate()
	root.add_child(arena)
	arena.raids.enabled = false
	arena.school_loot.rng.seed = 28112026
	arena.select_field_map("hospital")
	if prepared_loadout:
		for item in ["soft_shoes", "camouflage_cloak", "cloth_armor"]:
			var remaining: int = arena.bag.add(item, 1)
			var index := -1
			for i in range(arena.bag.entries.size()):
				if arena.bag.entries[i].id == item:
					index = i
					break
			assert_invariant(remaining == 0 and index >= 0 and arena.backpacks.equip(index), "equip real " + item + " before departure")
	if west_lanes:
		assert_invariant(load_patrol_override("res://expedition/data/hospital_3f_patrols.json"), "approved patrol data uses the actual actor, route and spawn setup")
	if split_stops:
		assert_invariant(load_patrol_override("res://evidence/hospital-3f-original-patrols.json"), "restore the historical routes before applying the old comparison")
		assert_invariant(apply_stop_candidate(), "split candidate preserves the original pause count and duration")
	if split_p17_lane:
		assert_invariant(apply_p17_lane_candidate(), "P17 southbound offset fits the original hall and preserves pauses")
	assert_invariant(apply_phase_candidate(), "candidate uses a clear original P17-3 waypoint")
	arena.deploy()
	arena.mode = "sneak"
	isolate_actors()
	trip = {"label":label,"legs":[],"doors":0,"searches":0,"trace":[],"pickup":{}}
	assert_invariant(arena.phase == "field" and arena.current_floor == 9 and arena.garage.trip_vehicle == "walk", "default hospital walking departure")
	await physics_frame

func stairs(legs: Array) -> bool:
	for leg in legs:
		if arena.phase != "field":
			return false
		var side := 0
		var found := false
		for p in arena.portals:
			if p.floor != arena.current_floor or p.to != leg[0]:
				continue
			if p.name.begins_with(leg[1]):
				found = true
				break
			side += 1
		if not found or not await portal(leg[0], side):
			event("stairs_interrupted", {"expected":leg})
			return false
		event("stairs_used", {"shaft":leg[1]})
	return true

func capture_checkpoint(id: String):
	if not screenshot_enabled:
		return
	await RenderingServer.frame_post_draw
	var filename := "res://evidence/hospital-expedition-" + str(case_data.route) + "-" + str(case_data.profile) + "-" + id + ".png"
	assert_invariant(root.get_texture().get_image().save_png(filename) == OK, "save actual viewport " + id)

func visit(id: String) -> bool:
	var index := -1
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id == id:
			index = i
			break
	if index < 0:
		return false
	var source: Rect2 = arena.Layout.rect(arena.containers[index].source_rect)
	var marker: Vector2 = arena.container_position(index)
	var side := (marker - marker.clamp(source.position, source.end)).normalized()
	if side == Vector2.ZERO:
		event("approach_missing", {"target":id})
		return false
	var goal := marker + side * 18
	if not await walk(goal, "container " + id):
		return false
	var visible := bool(arena.can_observe(marker))
	var selectable := bool(arena.container_hit(index, source.get_center()))
	event("container_approach", {"target":id, "marker_visible":visible, "body_selectable":selectable})
	await capture_checkpoint("approach")
	var deadline: float = arena.map_elapsed + 25
	while arena.phase == "field" and arena.map_elapsed < deadline:
		await physics_frame
		sample_trace()
		if arena.phase != "field":
			return false
		if arena.ui.menu_open and arena.ui.loot_container == index:
			assert_invariant(paused, "real search opens paused inventory")
			var grid = arena.current_grid()
			if grid == null or grid.entries.is_empty():
				return false
			var item: String = grid.entries[0].id
			var before := owned_total(item)
			var bag_count: int = arena.bag.count(item)
			var warehouse_count: int = arena.grid_for_store(-1).count(item)
			var moved: bool = arena.transfer_from_store(item, Vector2i(-1,-1), 1)
			assert_invariant(moved and arena.bag.count(item) == bag_count + 1 and owned_total(item) == before, "inventory transfer conserved")
			trip.pickup = {"container":id,"item":item,"quantity":1,"owned_before":before,"home_before":bag_count+warehouse_count}
			await capture_checkpoint("loot")
			assert_invariant(arena.ui.back() and not paused, "close inventory through the normal UI action")
			return moved
		if upper_pressure_exceeded():
			arena.cancel_command()
			return false
		if await defend():
			continue
		if arena.player.position.distance_to(goal) > 5:
			if not await walk(goal, "return to " + id):
				return false
		if arena.searching < 0 and arena.hit_stun <= 0 and arena.attack_time < 0:
			arena.cancel_command()
			var interact := InputEventKey.new()
			interact.physical_keycode = KEY_E
			interact.pressed = true
			arena._unhandled_input(interact)
	event("search_interrupted", {"target":id, "progress":arena.containers[index].progress})
	return false

func withdraw(route: Dictionary) -> bool:
	if arena.phase != "field":
		return false
	retreating = true
	event("retreat_started")
	if upper_cautious and trip.pickup.is_empty():
		arena.mode = "run"
	if upper_abort_requested and arena.current_floor == 11:
		if not await walk(Vector2(1740, 650), "retreat through C stair door"):
			return false
	# If the objective failed before reaching the top, start at the applicable leg.
	var remainder: Array = []
	for leg in route.down:
		if leg[0] < arena.current_floor:
			remainder.append(leg)
	if not await stairs(remainder):
		return false
	if arena.current_floor != 9:
		return false
	if east_withdrawal and not trip.pickup.is_empty():
		if not await walk(Vector2(2796, 1488), "withdraw through emergency side door"):
			return false
		if not await walk(Vector2(2904, 1488), "reach east yard"):
			return false
		if not await walk(Vector2(2940, 2016), "follow exterior east road south"):
			return false
	if not await walk(arena.exits[route.exit], "extraction " + str(route.exit)):
		return false
	event("extraction_reached")
	await capture_checkpoint("extraction")
	for frame in range(365):
		await physics_frame
		if arena.phase != "field":
			break
	return arena.phase == "home" and arena.completed_trips == 1

func run_hospital(route_id: String, profile: String):
	seed(28112026)
	reference_only = profile == "reference"
	policy = "none" if reference_only else "club" if profile in ["club-late", "club-reserve"] else profile
	engaged.clear()
	combat_seconds = 0
	retreating = false
	upper_abort_requested = false
	visited_portals.clear()
	case_data = {"route":route_id, "profile":profile, "seed":28112026, "events":[], "steps":[],
		"max_alerted":0, "max_swift_memories":0, "door_competition_seconds":0.0}
	await setup(route_id + "/" + profile)
	var route: Dictionary = ROUTES[route_id]
	combat_floor = route.up.back()[0] if profile in ["club-late", "club-reserve"] and not route.up.is_empty() else 9
	if policy == "club":
		arena.select_weapon(1)
	previous_health = arena.health
	tick = 0
	event_seen.clear()
	actor_zones = arena.enemy_floors.duplicate()
	actor_states.clear()
	observed_health.clear()
	for actor in arena.zombies:
		actor_states.append(actor.state)
		observed_health.append(actor.health)
	attack_baseline = arena.attack_count
	var source: String = JSON.stringify(arena.Layout.DATA.data)
	monitoring = not reference_only
	case_data.observation_seconds = observation_seconds
	case_data.edge_observation = edge_observation
	case_data.upper_cautious = upper_cautious
	case_data.upper_north = upper_north
	case_data.prepared_loadout = prepared_loadout
	case_data.east_withdrawal = east_withdrawal
	case_data.split_stops = split_stops
	case_data.split_p17_lane = split_p17_lane
	case_data.west_lanes = west_lanes
	var ready := true
	if observation_seconds > 0:
		# Departure starts inside the southern extraction circle. Stage one
		# short step into the forecourt before waiting for a different phase.
		var offset := Vector2(204, 0) if edge_observation else Vector2(0, -60)
		var staging: Vector2 = arena.exits[0] + offset
		ready = await walk(staging, "observation staging outside extraction")
		event("observe_from_forecourt")
		var observation_start: float = arena.map_elapsed
		var leave_at := observation_start + observation_seconds
		var interrupted := false
		for frame in range((observation_seconds + 2) * 60):
			if not ready or arena.phase != "field" or arena.map_elapsed >= leave_at:
				break
			if edge_observation:
				var enemy := visible_nearby_enemy()
				if enemy >= 0 or arena.hit_stun > 0:
					interrupted = true
					event("leave_observation_early", {"visible_enemy":enemy})
					break
			await physics_frame
			sample_trace()
		ready = ready and arena.phase == "field" and (interrupted or arena.map_elapsed >= leave_at)
		event("observation_finished", {"ready":ready, "phase":arena.phase, "seconds_waited":arena.map_elapsed-observation_start})
	var found := false
	if ready and arena.phase == "field":
		for waypoint in route.get("entry", []):
			if not await walk(waypoint, "emergency side entrance"):
				ready = false
				break
	if ready and arena.phase == "field" and await stairs(route.up):
		if route_id != "reserve-upper" or await approach_upper_hall():
			found = await visit(route.target)
	var search_time: float = arena.map_elapsed
	var exit_route: Dictionary = C_RETREAT if route_id == "reserve-upper" and not found else route
	var returned := await withdraw(exit_route)
	monitoring = false
	var kills := 0
	for i in range(71, arena.zombies.size()):
		if arena.zombies[i].health <= 0:
			kills += 1
	case_data.merge({"objective":found, "objective_seconds":search_time, "escaped":returned,
		"final_phase":arena.phase, "health":arena.health, "elapsed":arena.map_elapsed,
		"final_zone":arena.current_floor, "final_position":[arena.player.position.x,arena.player.position.y],
		"attacks":arena.attack_count-attack_baseline, "kills":kills, "contacts":engaged.keys(),
		"combat_seconds":combat_seconds, "doors":trip.doors, "portals":visited_portals.duplicate(),
		"pickup":trip.pickup, "legs":trip.legs, "trace":trip.trace})
	if returned and found:
		var at_home: int = arena.bag.count(trip.pickup.item) + arena.grid_for_store(-1).count(trip.pickup.item)
		trip.pickup.home_after = at_home
		assert_invariant(owned_total(trip.pickup.item) == trip.pickup.owned_before and at_home == trip.pickup.home_before + 1, "return delivers collected item to the warehouse or bag")
	assert_invariant(source == JSON.stringify(arena.Layout.DATA.data) and not arena.persistence_enabled, "layout and save mode preserved")
	outcomes.append(case_data.duplicate(true))
	save_measurements()
	print("HOSPITAL EXPEDITION ", route_id, "/", profile, " objective=", found, " return=", returned, " health=", arena.health, " kills=", kills, " seconds=", arena.map_elapsed)
	arena.free()
	paused = false
	await process_frame

func verify():
	var args := OS.get_cmdline_user_args()
	west_lanes = args.has("--west-lanes")
	prepared_loadout = args.has("--prepared-loadout")
	east_withdrawal = args.has("--east-withdrawal")
	split_p17_lane = args.has("--split-p17-lane")
	split_stops = args.has("--split-stops") or split_p17_lane
	if west_lanes and split_stops:
		printerr("Choose either the approved lanes or the historical east-corridor comparisons.")
		quit(2)
		return
	var phase_seconds := 30 if args.has("--phase-diagnose") else 110
	for arg in args:
		if arg.begins_with("--phase-start="):
			phase_start = int(arg.trim_prefix("--phase-start="))
		elif arg.begins_with("--phase-seconds="):
			phase_seconds = clampi(int(arg.trim_prefix("--phase-seconds=")), 30, 240)
	if args.has("--phase-window"):
		await measure_phase_window(phase_seconds * 60)
		return
	if args.has("--probe-patrol-window"):
		await probe_patrol_window()
		return
	if args.has("--probe-south-wall"):
		await verify_navigation()
		return
	var route_id := args[0] if not args.is_empty() else "ward"
	if not ROUTES.has(route_id):
		quit(2)
		return
	screenshot_enabled = args.has("--screenshots")
	physics_frame.connect(observe)
	var profiles: Array = []
	for i in range(1, args.size()):
		if args[i] in ["reference","none","club","club-late","club-reserve"]:
			profiles.append(args[i])
		elif args[i].begins_with("--observe="):
			observation_seconds = clampi(int(args[i].trim_prefix("--observe=")), 0, 60)
		elif args[i] == "--edge-observation":
			edge_observation = true
		elif args[i] == "--entry-comparison":
			evidence_tag = "-entry-comparison"
		elif args[i].begins_with("--upper-wait="):
			upper_wait = clampi(int(args[i].trim_prefix("--upper-wait=")), 0, 30)
		elif args[i] == "--upper-cautious":
			upper_cautious = true
		elif args[i] == "--upper-north":
			upper_north = true
	if profiles.is_empty():
		profiles = ["reference","none","club"]
	var suffix := "-" + str(profiles[0]) if profiles.size() == 1 else ""
	if observation_seconds > 0:
		suffix += "-observe-" + str(observation_seconds)
	if edge_observation:
		suffix += "-edge"
	if route_id == "reserve-upper":
		suffix += "-wait-" + str(upper_wait)
	if upper_cautious:
		suffix += "-cautious"
	if upper_north:
		suffix += "-north"
	if prepared_loadout:
		suffix += "-prepared"
	if east_withdrawal:
		suffix += "-east-withdrawal"
	if phase_start != 0:
		suffix += "-phase-" + str(phase_start)
	if split_stops:
		suffix += "-split-stops"
	if split_p17_lane:
		suffix += "-p17-lane"
	if west_lanes:
		suffix += "-west-lanes"
	output_name = "res://evidence/hospital-navigation-" + route_id + suffix + evidence_tag + ".json"
	for profile in profiles:
		await run_hospital(route_id, profile)
	quit(1 if invariant_failures else 0)

func save_measurements():
	var f := FileAccess.open(output_name, FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failed":invariant_failures,"cases":outcomes}, "  "))

func measure_phase_window(duration_frames: int):
	seed(28112026)
	await setup("P17-3 south hall phase")
	if invariant_failures:
		quit(1)
		return
	# Run all patrols with the observation player out of perception range.
	arena.player.position = Vector2(-1000, -1000)
	arena.current_floor = 11
	arena.apply_floor()
	var region := Rect2(1728, 516, 192, 108)
	var junction := Rect2(2430, 534, 36, 36)
	var raw: Array = []
	var diagnostics: Array = []
	var previous_cursor := -1
	var crossings := 0
	var actor_cursors := {}
	var actor_laps := {}
	var cursor_since := {}
	var longest_stall := {}
	var west := Rect2(1614, 216, 90, 72)
	var south_merge := Rect2(1890, 534, 36, 36)
	var east_merge := Rect2(2430, 222, 36, 54)
	for frame in range(duration_frames):
		await physics_frame
		if frame % 6 != 0:
			continue
		var here: Array[String] = []
		var at_junction: Array[String] = []
		var at_west: Array[String] = []
		var at_south_merge: Array[String] = []
		var at_east_merge: Array[String] = []
		for i in range(arena.hospital_specs.size()):
			var actor = arena.zombies[i + 71]
			if arena.enemy_floors[i + 71] != 11:
				continue
			var id: String = arena.hospital_specs[i].id
			var current_cursor: int = actor.patrol_route.cursor
			if actor_cursors.has(id) and current_cursor < actor_cursors[id]:
				actor_laps[id] = int(actor_laps.get(id, 0)) + 1
			if current_cursor != actor_cursors.get(id, -1):
				cursor_since[id] = frame
			var stall: float = (frame - int(cursor_since[id])) / 60.0
			if stall > float(longest_stall.get(id, {}).get("seconds", 0.0)):
				longest_stall[id] = {"seconds":stall,"target":str(actor.patrol_route.points[current_cursor]),
					"position":str(actor.position)}
			actor_cursors[id] = current_cursor
			if id == "P17-3":
				var cursor: int = actor.patrol_route.cursor
				if previous_cursor >= 0 and cursor < previous_cursor:
					crossings += 1
				previous_cursor = cursor
				if frame % 300 == 0:
					var target: Vector2 = actor.patrol_route.points[cursor]
					var contacts: Array = []
					for hit in range(actor.get_slide_collision_count()):
						var collider = actor.get_slide_collision(hit).get_collider()
						var other: int = arena.zombies.find(collider)
						contacts.append(arena.hospital_specs[other-71].id if other >= 71 else str(collider))
					var detail := {"seconds":frame / 60.0,"cursor":cursor,"position":str(actor.position),
						"target":str(target),"velocity":str(actor.velocity),"contacts":contacts,
						"door":arena.doors.operation(actor),"clear":arena.clear_line(actor.position,target)}
					diagnostics.append(detail)
					if duration_frames == 1800:
						print("PHASE ACTOR ", phase_start, " ", detail)
			if region.has_point(actor.position):
				here.append(id)
			if junction.has_point(actor.position):
				at_junction.append(id)
			if west.has_point(actor.position):
				at_west.append(id)
			if south_merge.has_point(actor.position):
				at_south_merge.append(id)
			if east_merge.has_point(actor.position):
				at_east_merge.append(id)
		raw.append({"seconds":frame / 60.0,"actors":here,"junction":at_junction,
			"west":at_west,"south_merge":at_south_merge,"east_merge":at_east_merge})
		if frame % 1800 == 0:
			print("PHASE WINDOW ", phase_start, " t=", frame / 60, " P17-3 laps=", crossings)
	assert_invariant(arena.phase == "field", "phase scan preserves active expedition")
	var label := "hospital-phase-diagnose-" if duration_frames == 1800 else "hospital-phase-window-"
	var suffix := "-split-stops" if split_stops else "-current"
	if split_p17_lane:
		suffix += "-p17-lane"
	if west_lanes:
		suffix = "-west-lanes"
	if duration_frames != 6600 and duration_frames != 1800:
		suffix += "-" + str(duration_frames / 60) + "s"
	var f := FileAccess.open("res://evidence/" + label + str(phase_start) + suffix + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"phase_start":phase_start,"laps":crossings,
		"actor_laps":actor_laps,"split_stops":split_stops,"split_p17_lane":split_p17_lane,
		"seconds":duration_frames/60.0,"samples":raw,"position_trace":diagnostics,
		"longest_stall":longest_stall,"west_lanes":west_lanes}))
	quit(1 if invariant_failures else 0)

func probe_patrol_window():
	policy = "none"
	await setup("first-floor patrol window")
	# Leave enemies active, placing only this probe's observer outside their perception.
	arena.player.position = Vector2(-1000, -1000)
	var samples: Array = []
	for frame in range(1501):
		if frame % 300 == 0:
			for index in [93,95,96,107]:
				var actor = arena.zombies[index]
				var route = actor.patrol_route
				samples.append({"enemy":index,"seconds":arena.map_elapsed,
					"position":[actor.position.x,actor.position.y],"state":actor.state,
					"cursor":route.cursor,"target":[route.points[route.cursor].x,route.points[route.cursor].y],
					"moving":actor.velocity.length()>0,"door":arena.doors.operation(actor)})
		await physics_frame
	assert_invariant(arena.phase == "field", "patrol sample stays in the active expedition")
	for index in [93,95,96,107]:
		var cursors := {}
		for sample in samples:
			if sample.enemy == index and sample.seconds >= 10:
				cursors[sample.cursor] = true
		assert_invariant(cursors.size() > 1, "hospital patrol continues past its former fixed waypoint: actor " + str(index))
	var file := FileAccess.open("res://evidence/hospital-navigation-patrol-window.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":invariant_failures,"samples":samples}, "  "))
	quit(1 if invariant_failures else 0)

func probe_door(point: Vector2, centre: Vector2, expected_open := true) -> bool:
	arena.player.position = point
	arena.cancel_command()
	for i in range(arena.doors.entries.size()):
		var entry: Dictionary = arena.doors.entries[i]
		if entry.floor == arena.current_floor and entry.rect.get_center() == centre:
			if not arena.doors.begin(i, arena.player):
				return false
			for frame in range(94):
				await physics_frame
			return entry.open == expected_open
	return false

func probe_ground_move(from: Vector2, to: Vector2, seconds: int) -> bool:
	arena.cancel_command()
	arena.player.position = from
	arena.player.velocity = Vector2.ZERO
	arena.destination = to
	arena.intent = "move"
	for frame in range(seconds * 60):
		await physics_frame
		if arena.player.position.distance_to(to) <= 5:
			return true
	print("PROBE STALL: from=", from, " goal=", to, " actual=", arena.player.position)
	return false

func probe_container_approach() -> bool:
	arena.cancel_command()
	arena.player.position = Vector2(2256, 345)
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id == "H28":
			arena.target_container = i
			arena.intent = "container"
			for frame in range(180):
				await physics_frame
				if arena.searching == i:
					return true
			break
	return false

func probe_lobby_inner_click(outside: Vector2) -> bool:
	arena.cancel_command()
	arena.player.position = outside
	var centre := Vector2(1200,1632)
	for door in arena.doors.entries:
		if door.floor == 9 and door.rect.get_center() == centre:
			click_world(centre)
			for frame in range(720):
				await physics_frame
				if door.open:
					return true
			break
	return false

func verify_navigation():
	reference_only = true
	policy = "none"
	case_data = {"events":[]}
	await setup("hospital player navigation")
	arena.mode = "walk"
	var outside := Vector2(1980, 1644)
	var inside := Vector2(1980, 1620)
	arena.plan_hospital_player_route(outside, inside)
	var graph = arena.hospital_player_graphs[9]
	assert_invariant(not graph.graph.are_points_connected(graph.cell_id(Vector2i(82,68)), graph.cell_id(Vector2i(82,67))), "south wall removes the false neighbour link")
	var lobby_out := Vector2(1200, 1992)
	var lobby_in := Vector2(1200, 1938)
	assert_invariant(not arena.player_clear_path(lobby_out, lobby_in), "closed lobby door blocks the continuous segment")
	for i in range(arena.doors.entries.size()):
		var entry: Dictionary = arena.doors.entries[i]
		if entry.floor == 9 and entry.rect.get_center() == Vector2(1176,1968):
			arena.player.position = Vector2(1200,2064)
			assert_invariant(await wait_door(i), "door auto-approach reaches and opens the lobby door")
			break
	assert_invariant(await probe_ground_move(lobby_out, lobby_in, 4), "ground command crosses the open lobby threshold")
	assert_invariant(await probe_ground_move(lobby_in, lobby_out, 4), "ground command crosses the threshold in reverse")
	assert_invariant(await probe_lobby_inner_click(lobby_out), "click from outside approaches the reachable side of the inner door")
	assert_invariant(await probe_door(Vector2(1200,1656), Vector2(1200,1632), false), "close the inner lobby door after the click test")
	assert_invariant(await probe_door(lobby_out, Vector2(1176,1968), false), "normal timed closing restores the lobby barrier")
	arena.plan_hospital_player_route(lobby_out, lobby_in)
	assert_invariant(arena.hospital_route.is_empty(), "cached route cannot still go through the reclosed lobby")
	assert_invariant(await probe_door(Vector2(2856,1488), Vector2(2832,1488)), "normal timed opening creates the emergency entrance detour")
	assert_invariant(await probe_ground_move(outside, inside, 45), "one ground command circles the emergency south wall")
	arena.current_floor = 10
	arena.apply_floor()
	isolate_actors()
	assert_invariant(await probe_ground_move(Vector2(1056,1416), Vector2(960,1500), 8), "ground command rounds the second-floor narrow corner")
	assert_invariant(await probe_container_approach(), "container command stops within the original search reach, outside its collider")
	print("HOSPITAL PLAYER NAVIGATION: ", checks, " checks; failures=", invariant_failures)
	quit(1 if invariant_failures else 0)
