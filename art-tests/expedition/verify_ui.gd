extends SceneTree
var arena
var checks := 0
func _initialize() -> void: call_deferred("verify")
func check(value: bool, message: String) -> void:
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks += 1; print("PASS: "+message)
func verify() -> void:
	arena = load("res://expedition/run.tscn").instantiate()
	arena.save_path = "res://saves/ui-test-unused.json"
	root.add_child(arena); arena.loaded = false; arena.set_physics_process(false)
	arena.set_phase("field")
	check(arena.zombies[0].is_physics_processing(),"normal expedition enables zombie AI")
	var enemy = arena.zombies[0]
	enemy.position = arena.player.position + Vector2(60,0)
	var old_position: Vector2 = enemy.position
	enemy._physics_process(0.1)
	check(enemy.position != old_position,"zombie actually pursues in normal expedition")
	for zombie in arena.zombies: zombie.set_physics_process(false)
	arena.ui.menu_open = false
	var key := InputEventKey.new(); key.physical_keycode = KEY_B; key.pressed = true
	arena._unhandled_input(key)
	check(arena.ui.menu_open,"B opens backpack")
	arena._unhandled_input(key)
	check(not arena.ui.menu_open,"B closes backpack")
	var escape := InputEventKey.new(); escape.physical_keycode = KEY_ESCAPE; escape.pressed = true
	arena.ui.settings._unhandled_input(escape)
	check(arena.ui.settings.opened and paused and not arena.ui.menu_open,"Esc opens settings and pauses without opening bag")
	arena.ui.settings._unhandled_input(escape)
	check(not paused and not arena.ui.settings.opened,"Esc closes settings and resumes")
	await process_frame
	check(arena.ui.settings.size == arena.ui.size and arena.ui.size.x > 0,"settings shade covers entire HUD and intercepts background")
	var native_escape := InputEventKey.new(); native_escape.physical_keycode = KEY_ESCAPE; native_escape.keycode = KEY_ESCAPE; native_escape.pressed = true
	Input.parse_input_event(native_escape); Input.flush_buffered_events()
	await process_frame
	check(paused and arena.ui.settings.opened,"native Esc reaches settings")
	var released = native_escape.duplicate(); released.pressed = false; Input.parse_input_event(released); Input.flush_buffered_events()
	var next_escape = native_escape.duplicate(); Input.parse_input_event(next_escape); Input.flush_buffered_events()
	await process_frame
	check(not paused and not arena.ui.settings.opened,"native Esc remains responsive while paused")
	check(arena.ui.status_hud.weapon_row.position.y + arena.ui.status_hud.weapon_row.size.y <= 251,"weapon slots do not overlap feedback strip")
	var tool = load("res://expedition/item_widget.gd").new()
	tool.inventory_ui = arena.ui; tool.item_id = "axe"
	var tooltip = tool._make_custom_tooltip(""); root.add_child(tooltip)
	await process_frame
	check(tooltip.size.x <= 190 and tooltip.size.y <= 120,"combined details remain compact")
	tooltip.queue_free(); tool.free()
	print("UI CHECKS PASSED: ",checks); quit()
