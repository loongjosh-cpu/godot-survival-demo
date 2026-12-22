extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func key(code: int):
	for pressed in [true,false]:
		var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.set_physics_process(false)
	arena.deploy()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	await physics_frame
	check(arena.current_floor == 0 and arena.player.position == Vector2(168,408),"departure starts in school courtyard")
	check(arena.exits.size() == 2,"only courtyard provides extraction points")
	check(not arena.container_sprites[0].visible and arena.container_bodies[0].collision_layer == 0,"indoor containers hidden and noncolliding outside")
	check(arena.zombies[0].visible and not arena.zombies[2].visible and arena.zombies[2].collision_layer == 0,"off-floor enemies isolated from visibility and collision")
	check(not arena.transition_portal(0),"distant portal cannot teleport player")
	arena.player.position = Vector2(432,340); arena.map_elapsed = 123; arena.bag.add("wood",7)
	await key(KEY_E)
	check(arena.current_floor == 1 and arena.player.position == Vector2(768,912),"native E enters building at safe arrival")
	check(arena.map_elapsed == 123 and arena.bag.count("wood") == 7,"transition preserves expedition clock and backpack")
	check(arena.exits.is_empty(),"cannot extract from inside building")
	check(arena.container_sprites[0].visible and not arena.container_sprites[8].visible,"only current floor containers shown")
	check(arena.zombies[2].is_physics_processing() and not arena.zombies[0].is_physics_processing(),"only current floor live enemies simulate AI")
	await physics_frame
	var blocked: bool = arena.player.test_move(Transform2D(0,Vector2(402,120)),Vector2(50,0))
	check(blocked,"first floor partition has real player collision")
	# This pre-existing passage test covers an explicitly opened door.
	arena.doors.entries[0].open = true; arena.apply_geometry(); arena.refresh_information(); await physics_frame
	var open_door: bool = arena.player.test_move(Transform2D(0,Vector2(276,300)),Vector2(0,70))
	check(not open_door,"room doorway allows real player passage")
	check(arena.floor_bodies[0][0].collision_layer == 0 and arena.floor_bodies[1][0].collision_layer == 1,"floor walls activate exclusively")
	check(arena.navigation.is_point_solid(Vector2i(17,4)) and not arena.navigation.is_point_solid(Vector2i(11,13)),"navigation rebuilt with blocked partition and open doorway")
	arena.containers[0].progress = arena.containers[0].duration; arena.player.position = arena.container_position(0)+Vector2(0,20)
	arena.begin_search(0)
	check(arena.accessible_store(),"current floor searched container accessible")
	arena.ui.back(); arena.zombies[2].receive_hit(20,Vector2.ZERO,0)
	arena.player.position = Vector2(144,384); arena.searching = 0; arena.intent = "container"; arena.target_container = 0
	arena.extraction_elapsed = 3; arena.extraction_eligible = true
	await key(KEY_E)
	check(arena.current_floor == 2 and arena.player.position == Vector2(192,384),"native E climbs to second floor")
	check(arena.searching == -1 and arena.intent == "" and arena.ui.loot_container == -1 and arena.extraction_elapsed == 0,"transition clears search movement container and extraction contexts")
	check(not arena.accessible_store() and not arena.container_sprites[0].visible,"lower floor storage inaccessible upstairs")
	arena.player.position = arena.container_position(0)+Vector2(0,20); arena.begin_search(0)
	check(arena.searching == -1 and not arena.ui.menu_open,"same XY cannot search another floor container")
	arena.player.position = arena.zombies[2].position; arena.facing = Vector2.DOWN; arena.weapon_index = 2
	var previous: float = arena.zombies[2].health
	arena.request_attack(); arena._update_attack(0.4)
	check(arena.zombies[2].health == previous,"weapon cannot damage hidden lower floor enemy at same coordinates")
	arena.attack_time = -1; arena.buffered = false
	arena.player.position = Vector2(144,384); await key(KEY_E)
	check(arena.current_floor == 1 and arena.zombies[2].health == 40 and arena.containers[0].progress == arena.containers[0].duration,"return retains enemy damage and searched container progress")
	arena.zombies[2].receive_hit(100,Vector2.ZERO,0)
	arena.player.position = Vector2(144,384); await key(KEY_E)
	arena.player.position = Vector2(144,384); await key(KEY_E)
	check(not arena.zombies[2].visible and arena.zombies[2].collision_layer == 0,"dead enemy stays hidden after floor roundtrip")
	arena.player.position = Vector2(768,960); await key(KEY_E)
	check(arena.current_floor == 0 and arena.player.position == Vector2(432,380),"native E exits building into courtyard")
	arena.player.position = Vector2(432,400); arena.camera.reset_smoothing(); await process_frame; await process_frame
	var click := InputEventMouseButton.new(); click.button_index = MOUSE_BUTTON_LEFT; click.pressed = true
	var canvas_point: Vector2 = arena.get_global_transform_with_canvas()*Vector2(432,340)
	click.position = root.get_final_transform()*canvas_point; click.global_position = click.position
	Input.parse_input_event(click); Input.flush_buffered_events(); await process_frame
	check(arena.pending_portal == 0 and arena.intent == "move","native mouse click approaches building portal")
	arena.player.position = Vector2(432,360); arena._physics_process(0.01)
	check(arena.current_floor == 1 and arena.pending_portal == -1,"arrival at clicked portal enters once")
	arena.set_physics_process(false); arena.player.position = Vector2(768,960); await key(KEY_E)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	arena.player.position = Vector2(432,340); arena.attack_time = 0
	check(not arena.transition_portal(0),"attack cannot be canceled into portal escape")
	arena.attack_time = -1; arena.ui.toggle_character()
	check(not arena.transition_portal(0),"inventory blocks portal transition")
	arena.ui.back(); arena.player.position = Vector2(72,408); arena.update_extraction(5)
	check(arena.phase == "home" and arena.completed_trips == 1,"courtyard extraction completes normal run")
	check(not arena.persistence_enabled,"school prototype does not persist test saves")
	print("SCHOOL CHECKS PASSED: ",checks); quit()

