extends SceneTree
func _initialize(): call_deferred("verify")
func verify():
	var arena = load("res://expedition/run.tscn").instantiate()
	arena.save_path = "res://saves/shortcuts-unused.json"
	root.add_child(arena)
	arena.set_physics_process(false)
	assert(not arena.persistence_enabled and arena.phase == "home")
	arena.save_run()
	assert(not FileAccess.file_exists(arena.save_path))
	arena.stash = {"wood":9}
	arena.ui.transfer_item("store","wood",-1,true)
	assert(arena.bag.count("wood") == 1 and arena.stash.wood == 8)
	arena.ui.transfer_item("store","wood",-1,false,true)
	assert(arena.bag.count("wood") == 5 and arena.stash.wood == 4)
	arena.ui.transfer_item("bag","wood",0,true)
	assert(arena.bag.count("wood") == 4 and arena.stash.wood == 5)
	arena.ui.category_filter = "医疗"
	assert(arena.ui.matches_category("medicine") and not arena.ui.matches_category("wood"))
	arena.ui.rebuild()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_CTRL; key.location = KEY_LOCATION_LEFT; key.pressed = true
	arena._unhandled_input(key)
	assert(arena.mode == "walk", "Inventory Ctrl must not toggle sneak")
	arena.set_phase("field"); arena.ui.menu_open = false
	for enemy in arena.zombies: enemy.set_physics_process(false)
	arena._unhandled_input(key)
	assert(arena.mode == "sneak")
	arena._unhandled_input(key)
	assert(arena.mode == "walk")
	print("PASS: no save, single/half transfer, category and left Ctrl context")
	quit()
