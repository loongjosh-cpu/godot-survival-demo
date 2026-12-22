extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func key(code: int):
	for pressed in [true,false]:
		var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func wait_frames(count: int):
	for i in range(count): await physics_frame
func snapshot() -> Array:
	var enemy = arena.zombies[0]
	return [arena.world_time,arena.map_elapsed,arena.health,arena.stamina,arena.extraction_elapsed,arena.attack_time,enemy.position,enemy.timer,enemy.animation_time,enemy.search_time]
func verify():
	arena = load("res://expedition/run.tscn").instantiate(); root.add_child(arena)
	arena.player.position=Vector2(1152,564); arena.home_site.interact("storage")
	check(paused,"home inventory pauses gameplay")
	arena.player.position=arena.home_site.ARRIVAL; arena.deploy(); check(not paused,"departure resumes gameplay")
	arena.player.position = Vector2(156,176); arena.containers[0].duration = 0.15
	arena.begin_search(0); await wait_frames(5)
	check(arena.containers[0].progress > 0 and not paused,"search progress before container opens remains real time")
	await wait_frames(20)
	check(paused and arena.ui.menu_open and arena.ui.loot_container == 0,"search completion opens loot and pauses")
	var before := snapshot(); await wait_frames(20)
	check(snapshot() == before,"loot UI freezes world map combat AI and extraction timers")
	arena.take_loot("paper")
	check(arena.bag.count("paper") == 12 and paused,"item transfer works while paused")
	await key(KEY_B)
	check(paused and arena.ui.is_character_page(),"B switches container to character without resuming")
	before = snapshot(); await wait_frames(20)
	check(snapshot() == before,"B inventory freezes gameplay")
	await key(KEY_B)
	check(not paused and not arena.ui.menu_open,"B closes paused inventory and resumes")
	await wait_frames(10); check(arena.map_elapsed > before[1],"clock resumes after closing B")
	await key(KEY_B); arena.ui.settings.toggle(); arena.ui.settings.toggle()
	check(paused and arena.ui.menu_open and not arena.ui.settings.opened,"closing settings preserves inventory pause")
	await key(KEY_ESCAPE)
	check(not paused and not arena.ui.menu_open and not arena.ui.settings.opened,"Esc closes inventory and resumes without opening settings")
	await key(KEY_ESCAPE); check(paused and arena.ui.settings.opened,"Esc settings independently pauses")
	await key(KEY_ESCAPE); check(not paused,"closing settings with no inventory resumes")
	arena.player.position = arena.exits[0]; arena.update_extraction(1)
	await key(KEY_B); before = snapshot(); await wait_frames(20)
	check(snapshot() == before and arena.phase == "field","inventory pauses incomplete extraction countdown")
	await key(KEY_B); await wait_frames(10)
	check(arena.extraction_elapsed > before[4],"extraction countdown resumes after B closes")
	check(not arena.persistence_enabled,"pause change keeps gameplay saves disabled")
	print("INVENTORY PAUSE CHECKS PASSED: ",checks); quit()
