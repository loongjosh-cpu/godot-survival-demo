extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func key(code: int):
	for pressed in [true,false]:
		var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = pressed
		Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func click(point: Vector2):
	var native_point: Vector2 = root.get_final_transform()*point
	for pressed in [true,false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = pressed; e.position = native_point; e.global_position = native_point
		Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.deploy(); arena.player.position = Vector2(432,340); arena.transition_portal(0)
	arena.doors.set_physics_process(false)
	check(arena.doors.ACTION_TIME == 1.5,"player and zombie share requested 1.5 second timing")
	for floor_index in [1,2]:
		arena.current_floor = floor_index; arena.apply_floor()
		for enemy in arena.zombies: enemy.set_physics_process(false)
		var inside_open := true; var inside_close := true
		for i in range(arena.doors.entries.size()):
			var entry: Dictionary = arena.doors.entries[i]
			if entry.floor != floor_index: continue
			entry.open = false; arena.apply_geometry(); arena.refresh_information()
			arena.player.position = arena.doors.approach(i,entry.room.rect.get_center())
			await key(KEY_E); inside_open = inside_open and arena.doors.operation(arena.player) == i
			arena.doors._physics_process(1.51); inside_open = inside_open and entry.open
			await key(KEY_E); inside_close = inside_close and arena.doors.operation(arena.player) == i
			arena.doors._physics_process(1.51); inside_close = inside_close and not entry.open
		check(inside_open,"all floor %d room doors open with native E from inside" % floor_index)
		check(inside_close,"all floor %d room doors close with native E from inside" % floor_index)
	arena.current_floor = 1; arena.apply_floor()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	var entry: Dictionary = arena.doors.entries[0]
	arena.player.position = Vector2(250,306)
	await key(KEY_E); arena.doors._physics_process(0.75); arena.publish_presentation(); arena.ui.status_hud._process(0)
	check(arena.doors.operation(arena.player) == 0,"interior jamb position can operate without standing on door center")
	check(arena.ui.status_hud.action_bar.visible and is_equal_approx(arena.ui.status_hud.action_bar.value,50),"opening has visible HUD progress bar at half duration")
	check(arena.ui.status_hud.action_label.text.contains("开门"),"opening bar clearly labels action")
	arena.doors._physics_process(0.76); arena.publish_presentation(); arena.ui.status_hud._process(0)
	check(entry.open and not arena.ui.status_hud.action_bar.visible,"completed opening hides action bar")
	await key(KEY_E); arena.doors._physics_process(0.75); arena.publish_presentation(); arena.ui.status_hud._process(0)
	check(arena.ui.status_hud.action_bar.visible and arena.ui.status_hud.action_label.text.contains("关门"),"closing uses same visible HUD progress bar")
	arena.cancel_command(); await key(KEY_B)
	check(paused and arena.ui.menu_open and arena.ui.is_character_page(),"B opens paused character inventory")
	await click(Vector2(226,245))
	check(arena.ui.menu_open,"click within character panel preserves page")
	arena.intent = ""; var attack_count: int = arena.attack_count
	await click(Vector2(10,150))
	check(not arena.ui.menu_open and not paused,"click outside B panel closes and resumes")
	check(arena.intent == "" and arena.attack_count == attack_count,"closing click does not move or attack in world")
	arena.player.position = arena.container_position(0)+Vector2(0,20); arena.containers[0].progress = arena.containers[0].duration; arena.begin_search(0)
	await click(Vector2(0,10))
	check(arena.ui.menu_open and arena.ui.loot_container == 0,"outside close is restricted to B character page, not loot page")
	arena.ui.back()
	print("DOOR/UI REVISION CHECKS PASSED: ",checks); quit()
