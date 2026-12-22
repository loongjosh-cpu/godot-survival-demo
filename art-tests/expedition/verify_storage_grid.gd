extends SceneTree
var arena
var checks := 0
var failed:=false
func _initialize(): call_deferred("verify")
func check(value: bool, message: String):
	if value:
		checks+=1;print("PASS: "+message)
	else:
		failed=true;printerr("FAIL: "+message);quit(1)

func click(point: Vector2, ctrl := false, shift := false):
	for pressed in [true,false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed; event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = root.get_final_transform()*point; event.global_position = event.position
		event.ctrl_pressed = ctrl; event.shift_pressed = shift
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func move(point: Vector2):
	var event := InputEventMouseMotion.new(); event.position = root.get_final_transform()*point
	event.global_position = event.position; event.relative = Vector2(38,38)
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func store_point(cell: Vector2i) -> Vector2:
	return arena.ui.store_board.get_global_transform_with_canvas()*(Vector2(cell)*19+Vector2(9,9))
func verify():
	arena = load("res://expedition/run.tscn").instantiate(); arena.save_path = "res://saves/storage-unused.json"
	root.add_child(arena); arena.set_physics_process(false);await process_frame
	arena.player.position=Vector2(1152,564); arena.home_site.interact("storage")
	for enemy in arena.zombies: enemy.set_physics_process(false)
	check(arena.grid_for_store().columns == 4 and arena.grid_for_store().rows == 6,"warehouse has finite 4x6 shared-cabinet capacity")
	for i in range(5):
		var grid = arena.grid_for_store(i)
		check(grid.columns == arena.STORAGE_SIZES[i].x and grid.totals() == arena.containers[i].loot,"container contents fit declared grid")
	var fixture_grid=arena.grid_for_store();fixture_grid.entries.clear();fixture_grid.add("cloth",3);arena.sync_store(-1);arena.ui.rebuild();await process_frame
	check(arena.ui.store_board.get_children().size() == 2,"storage uses an item widget and quantity on grid")
	await click(store_point(Vector2i.ZERO),true)
	check(root.gui_is_dragging() and root.gui_get_drag_data().source == "store" and root.gui_get_drag_data().quantity == 1,"native Ctrl click picks up one from grid container")
	await move(store_point(Vector2i(2,2))); await click(store_point(Vector2i(2,2)))
	var grid = arena.current_grid()
	check(grid.entries.size() == 2 and grid.entries[0].quantity == 2 and grid.entries[1].quantity == 1 and grid.entries[1].x == 2 and grid.entries[1].y == 2,"click places one into chosen container slot")
	await click(store_point(Vector2i.ZERO),false,true); await move(store_point(Vector2i(2,2))); await click(store_point(Vector2i(2,2)))
	check(grid.entries[0].quantity == 1 and grid.entries[1].quantity == 2 and grid.count("cloth") == 3,"Shift half pickup merges within container")
	arena.bag.entries.clear() # Dedicated destination fixture; initial cargo now includes a 2x2 cloth bag.
	var data = arena.ui.drag_data("store","cloth",1)
	arena.ui.drop("bag",Vector2(38,38),data)
	check(arena.bag.count("cloth") == 2 and grid.count("cloth") == 1,"specific container stack transfers without consuming other stack")
	var before_sort: Dictionary = arena.current_grid().totals()
	arena.organize_inventory("store")
	check(arena.current_grid().totals() == before_sort,"warehouse organization preserves all grid stacks")
	var saved: Dictionary = arena.save_data()
	arena.restore_run(saved)
	check(arena.current_grid().entries == saved.storage_layouts["-1"],"optional state roundtrip retains storage positions")
	var bad: Dictionary = saved.duplicate(true); bad.storage_layouts["-1"][0].x = 10
	check(not arena.valid_save(bad),"storage bounds validated in optional serialization")
	arena.set_phase("field"); arena.ui.loot_container = 0; arena.containers[0].progress = arena.containers[0].duration
	arena.player.position = arena.container_position(0)+Vector2(0,20)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	var container_capacity: int=arena.container_size(0).x*arena.container_size(0).y*int(arena.Items.info("wood").stack)
	arena.containers[0].loot = {"wood":container_capacity}; arena.storage_grids.erase(0)
	arena.bag.entries.clear(); arena.bag.add("iron",2)
	check(not arena.transfer_from_bag(0) and arena.bag.count("iron") == 2 and arena.grid_for_store(0).count("wood") == container_capacity,"full finite container refuses transfer without losing items")
	arena.containers[0].loot = {"wood":2}; arena.storage_grids.erase(0); arena.bag.entries.clear(); arena.bag.add("wood",2)
	data = arena.ui.drag_data("bag","wood",0)
	arena.ui.drop("store",Vector2(2,2),data)
	check(arena.grid_for_store(0).count("wood") == 3 and arena.bag.count("wood") == 1,"dropping onto partial stack moves only available capacity")
	arena.bag.entries.clear(); arena.bag.add("axe",1); data = arena.ui.drag_data("bag","axe",0)
	check(not arena.ui.can_drop("store",Vector2((arena.container_size(0).x-1)*19,0),data),"large item cannot cross container edge")
	check(not arena.ui.can_drop("store",Vector2.ZERO,data),"large item cannot overlap different-kind contents")
	arena.ui.drop("store",Vector2(2*19,0),data)
	check(arena.bag.count("axe") == 0 and arena.grid_for_store(0).count("axe") == 1,"large item uses its actual multi-cell footprint in container")
	arena.organize_inventory("store")
	check(arena.grid_for_store(0).count("wood") == 3 and arena.grid_for_store(0).count("axe") == 1,"container organization conserves contents")
	var home_capacity: int=arena.grid_for_store().columns*arena.grid_for_store().rows*int(arena.Items.info("wood").stack)
	arena.stash = {"wood":home_capacity}; arena.storage_grids.erase(-1); arena.bag.entries.clear(); arena.bag.add("gold",2)
	arena.extract()
	check(arena.phase == "home" and arena.bag.count("gold") == 2 and arena.grid_for_store().count("wood") == home_capacity,"successful extraction retains overflow in bag when warehouse is full")
	check(not FileAccess.file_exists(arena.save_path),"test gameplay still creates no save")
	print("STORAGE GRID: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
