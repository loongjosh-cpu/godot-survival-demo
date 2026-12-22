extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func key(code: int):
	for pressed in [true,false]:
		var event := InputEventKey.new(); event.keycode = code; event.physical_keycode = code; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func frames(count: int):
	for i in range(count): await physics_frame
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.set_physics_process(false); arena.wall_art.set_physics_process(false); arena.doors.set_physics_process(false)
	check(arena.doors.entries.size() == 14,"seven functional room doors per floor, public passages stay open")
	check(not arena.room_visibility.visible,"no indoor fog at home")
	arena.deploy(); arena.player.position = Vector2(432,340); arena.transition_portal(0)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	var door: Dictionary = arena.doors.entries[0]
	arena.player.position = Vector2(276,360); arena.refresh_information()
	check(door.body.collision_layer == 1 and not door.open,"closed door has real world collision")
	check(not arena.clear_line(Vector2(276,360),Vector2(276,292)),"closed door blocks combat and zombie detection LOS")
	check(arena.navigation.is_point_solid(Vector2i(11,13)),"closed door blocks navigation cells")
	check(not arena.can_observe(Vector2(276,292)),"closed door conceals contents directly behind it")
	check(arena.zombies[2].is_visible() and arena.zombies[2].collision_layer == 4 and arena.zombies[2].visual.self_modulate.a == 0,"hidden enemy retains active floor and collision")
	arena.zombies[2].set_physics_process(true); arena.zombies[2].patrol = true
	var animation_before: float = arena.zombies[2].patrol_time; await frames(3)
	check(arena.zombies[2].patrol_time > animation_before,"unseen zombie still simulates")
	arena.zombies[2].set_physics_process(false); arena.zombies[2].position = Vector2(336,264)
	await key(KEY_E)
	check(arena.doors.operation(arena.player) == 0,"native E starts player door operation")
	arena.doors._physics_process(1.0)
	check(not door.open,"door remains closed before 1.5 seconds")
	await key(KEY_B); var elapsed: float = door.elapsed
	arena.doors.set_physics_process(true); await frames(8)
	check(door.elapsed == elapsed and paused,"inventory pauses door timer")
	await key(KEY_B); arena.doors.set_physics_process(false)
	arena.doors._physics_process(0.51)
	check(door.open and door.body.collision_layer == 0,"1.5 second operation opens visual and collision together")
	check(arena.clear_line(Vector2(276,360),Vector2(276,292)) and not arena.navigation.is_point_solid(Vector2i(11,13)),"opening restores LOS and navigation")
	check(arena.can_observe(Vector2(276,292)) and not arena.can_observe(Vector2(360,292)),"open door reveals through doorway but not around its corner")
	check(not arena.can_observe(arena.container_position(1)),"adjacent closed room remains hidden")
	arena.player.position = Vector2(276,292); arena.refresh_information(); arena.wall_art._physics_process(0.3)
	var faded := true
	for piece in arena.wall_art.pieces[1]:
		var room: Dictionary = piece.get_meta("room")
		if room.get("name","") == "101 教室" and piece.get_meta("side") == "S": faded = faded and is_equal_approx(piece.modulate.a,0.25)
	check(faded,"inside room fades foreground wall faces")
	arena.player.position = Vector2(276,360); arena.wall_art._physics_process(0.3)
	var restored := true
	for piece in arena.wall_art.pieces[1]: restored = restored and piece.modulate.a == 1.0
	check(restored,"leaving room restores wall opacity")
	arena.player.position = door.rect.get_center(); arena.doors.begin(0,arena.player)
	check(arena.doors.operation(arena.player) == 0 and door.open,"closing can begin on occupied threshold")
	arena.doors._physics_process(1.51)
	check(not door.open and not door.rect.grow(8).has_point(arena.player.position),"closing pushes player safely clear of threshold")
	door.open = true; arena.apply_geometry(); arena.refresh_information()
	arena.player.position = Vector2(276,360); arena.doors.begin(0,arena.player); arena.doors._physics_process(1)
	await key(KEY_J)
	check(door.open and arena.doors.operation(arena.player) == -1,"attack interrupts player's closing operation")
	arena.attack_time = -1; arena.doors.begin(0,arena.player); arena.doors._physics_process(1.51)
	check(not door.open,"player can close door with same duration")
	var enemy = arena.zombies[2]; enemy.position = Vector2(276,304); enemy.state = "chase"; enemy.last_seen = Vector2(276,360)
	check(arena.enemy_path_direction(enemy,enemy.last_seen) == Vector2.ZERO and arena.doors.operation(enemy) == 0,"pursuing zombie begins timed opening from inside")
	arena.doors._physics_process(1.0); check(not door.open,"zombie cannot open instantly")
	arena.doors._physics_process(0.51); check(door.open,"zombie opens after same 1.5 seconds")
	enemy.position = Vector2(276,360); arena.doors._physics_process(0.01)
	check(arena.doors.operation(enemy) == 0 and door.closing,"zombie can start closing after passing through")
	arena.player.position = Vector2(400,384); arena.doors._physics_process(1.51)
	check(not door.open,"zombie closing also takes time")
	enemy.position = Vector2(336,264)
	arena.player.position = Vector2(276,360); arena.doors.begin(0,arena.player)
	var move := InputEventKey.new(); move.physical_keycode = KEY_D; move.pressed = true; Input.parse_input_event(move); Input.flush_buffered_events()
	arena.motion_input(); move.pressed = false; Input.parse_input_event(move); Input.flush_buffered_events()
	check(arena.doors.operation(arena.player) == -1 and not door.open,"manual movement cancels opening")
	var door_state: bool = door.open
	arena.player.position = Vector2(144,384); arena.transition_portal(2)
	check(door.body.collision_layer == 0 and not door.art.visible,"other floor door collision and rendering disabled")
	arena.player.position = Vector2(144,384); arena.transition_portal(3)
	check(door.open == door_state and door.body.collision_layer == 1,"door state survives floor roundtrip")
	check(arena.minimap_walls().size() == arena.Layout.architectural_walls(1).size(),"minimap remains architectural walls only")
	check(not arena.persistence_enabled,"test game still disables saves")
	# Actual physical passage in all door orientations, independent of sprite visibility.
	for floor_index in [1,2]:
		arena.current_floor = floor_index; arena.apply_floor()
		for enemy_actor in arena.zombies: enemy_actor.set_physics_process(false); enemy_actor.collision_layer = 0
		var blocked := true; var passable := true
		for entry in arena.doors.entries:
			if entry.floor != floor_index: continue
			var normal := Vector2.DOWN if entry.rect.size.x > entry.rect.size.y else Vector2.RIGHT
			var a: Vector2 = entry.rect.get_center()+normal*24
			entry.open = false; arena.apply_geometry(); await physics_frame
			blocked = blocked and arena.player.test_move(Transform2D(0,a),-normal*48)
			entry.open = true; arena.apply_geometry(); await physics_frame
			passable = passable and not arena.player.test_move(Transform2D(0,a),-normal*48)
		check(blocked,"every floor %d closed door physically blocks passage" % floor_index)
		check(passable,"every floor %d open door physically permits passage" % floor_index)
	arena.current_floor = 1; arena.doors.entries[0].open = false; arena.apply_floor()
	for enemy_actor in arena.zombies: enemy_actor.set_physics_process(false); enemy_actor.collision_layer = 0
	arena.player.position = Vector2(190,400); arena._update_sprite(); arena.camera.reset_smoothing(); await process_frame; await process_frame
	var point: Vector2 = root.get_final_transform()*(arena.get_global_transform_with_canvas()*Vector2(276,318))
	for pressed in [true,false]:
		var click := InputEventMouseButton.new(); click.button_index = MOUSE_BUTTON_LEFT; click.pressed = pressed; click.position = point; click.global_position = point
		Input.parse_input_event(click); Input.flush_buffered_events(); await process_frame
	check(arena.pending_door == 0 and arena.intent == "move","native click on visible door face queues approach")
	for i in range(90):
		arena._physics_process(1.0/60); await physics_frame
		if arena.doors.operation(arena.player) == 0: break
	check(arena.doors.operation(arena.player) == 0 and not door.open,"mouse approach begins one timed operation without teleporting")
	arena.doors.set_physics_process(true); Engine.time_scale = 8
	for i in range(40):
		await physics_frame
		if door.open: break
	Engine.time_scale = 1; arena.doors.set_physics_process(false)
	check(door.open and arena.doors.operation(arena.player) == -1,"native mouse operation completes through real physics frames")
	# Real melee must honor the closed door, without making unseen actors invulnerable.
	door.open = false; arena.apply_geometry(); arena.refresh_information()
	arena.player.position = Vector2(276,343); enemy.position = Vector2(276,317); enemy.health = 60; enemy.show()
	arena.weapon_index = 0; arena.facing = Vector2.UP; arena.attack_time = -1; arena.stamina = 100
	arena.request_attack(); arena._update_attack(0.13)
	check(enemy.health == 60,"actual melee cannot hit through closed door")
	door.open = true; arena.apply_geometry(); arena.refresh_information(); arena.attack_time = -1; arena.buffered = false
	arena.request_attack(); arena._update_attack(0.13)
	check(enemy.health == 40,"same melee can hit active enemy after opening")
	arena.attack_time = -1; arena.player.position = Vector2(276,360)
	arena.doors.begin(0,arena.player); arena.doors._physics_process(1.0); arena.health -= 1; arena.doors._physics_process(0.01)
	check(door.open and arena.doors.operation(arena.player) == -1,"taking damage interrupts operation and keeps previous door state")
	# Run full zombie AI, so opening isn't merely a direct controller test.
	door.open = false; arena.apply_geometry(); arena.refresh_information(); enemy.position = Vector2(276,304)
	enemy.state = "chase"; enemy.last_seen = Vector2(276,360); enemy.search_time = 8
	arena.player.position = Vector2(276,390); arena.doors.set_physics_process(true); enemy.set_physics_process(true); enemy.collision_layer = 4
	Engine.time_scale = 8
	for i in range(40):
		await physics_frame
		if door.open: break
	Engine.time_scale = 1; enemy.set_physics_process(false); arena.doors.set_physics_process(false)
	check(door.open and enemy.search_time > 0,"full zombie AI opens blocking door during retained pursuit")
	print("DOOR/VISIBILITY CHECKS PASSED: ",checks); quit()
