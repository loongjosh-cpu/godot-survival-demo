extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func key(code: int):
	for pressed in [true,false]:
		var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	var arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame; arena.player.position=arena.home_site.ARRIVAL; arena.deploy()
	check(arena.phase=="field","session fixture departs through the real yard gate")
	arena.player.position = Vector2(432,340); arena.transition_portal(0)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	var file = arena.containers[1]; file.unlocked=true; file.progress = file.duration; arena.update_props()
	var closed = arena.container_appearance.textures["container-file-closed"]
	var opened = arena.container_appearance.textures["container-file-open"]
	check(arena.container_sprites[1].texture == closed,"searched container stays closed when not viewed")
	arena.player.position = arena.container_position(1)+Vector2(0,20); arena.bag.entries.clear(); arena.bag.add("wood",400); arena.refresh_information(); arena.update_props()
	await key(KEY_E)
	check(paused and arena.container_sprites[1].texture == opened,"E viewing session opens cabinet and pauses")
	var before: Dictionary = file.loot.duplicate()
	arena.take_loot("paper")
	check(file.loot == before and arena.container_sprites[1].texture == opened,"full bag leaves remaining loot and cabinet open")
	await key(KEY_ESCAPE)
	check(not paused and arena.container_sprites[1].texture == closed,"Esc closes cabinet and resumes")
	check(file.loot == before and file.progress == file.duration,"closing retains loot and search progress")
	arena.bag.entries.clear(); await key(KEY_E)
	check(arena.container_sprites[1].texture == opened and arena.searching == -1,"reopening searched cabinet needs no new search timer")
	arena.take_loot("paper")
	check(arena.bag.count("paper") == before.paper and file.loot.paper == 0,"reopening retrieves previously remaining items once")
	await key(KEY_B)
	check(paused and arena.ui.is_character_page() and arena.container_sprites[1].texture == closed,"B switches inventory and closes old container")
	await key(KEY_B); await key(KEY_E)
	check(arena.container_sprites[1].texture == opened,"container can be opened again after B session")
	arena.player.position += Vector2(100,0); arena.update_props()
	check(arena.container_sprites[1].texture == closed,"losing physical access closes visual container")
	arena.ui.back(); check(not arena.persistence_enabled,"session appearance keeps test saves disabled")
	print("CONTAINER OPEN SESSION CHECKS PASSED: ",checks); quit()
