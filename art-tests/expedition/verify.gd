extends SceneTree
const Bag = preload("res://expedition/bag.gd")
const Store = preload("res://expedition/save_store.gd")
var arena
var checks := 0
const PATH := "res://saves/verification.json"

func _initialize() -> void:
	call_deferred("verify")

func check(value: bool, label: String) -> void:
	if not value:
		printerr("FAIL: " + label)
		quit(1)
		assert(value, label)
	checks += 1
	print("PASS: " + label)

func freeze() -> void:
	arena.set_physics_process(false)
	for enemy in arena.zombies: enemy.set_physics_process(false)

func verify() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)
	arena = load("res://expedition/run.tscn").instantiate()
	arena.persistence_enabled = true
	arena.save_path = PATH
	root.add_child(arena)
	freeze()
	await process_frame
	var bag = Bag.new()
	check(bag.add("wood", 405) == 5 and bag.entries.size() == 40, "40 cells, finite stacks and partial transfer")
	check(bag.add("axe", 1) == 1, "large weapon rejected when full")
	var old: Array = bag.entries.duplicate(true)
	check(not bag.restore([{"id":"wood","quantity":1,"x":5,"y":0}]) and bag.entries == old, "invalid grid restore rolls back")
	bag.entries.clear()
	check(bag.add("axe", 1) == 0 and not bag.fits("wood", 1, 2) and bag.fits("wood", 2, 2), "2x3 weapon occupies six cells")
	var initial: float = arena.world_time
	arena._physics_process(1)
	check(arena.world_time == initial, "home inventory pauses world clock")
	arena.deploy(); freeze()
	check(arena.world_time == initial + 10800 and arena.phase == "field", "outbound three hours")
	arena.player.position = arena.container_position(0) + Vector2(0, 20)
	arena.ui.loot_container = 0
	arena.take_loot("paper")
	check(arena.bag.count("paper") == 0, "cannot loot unsearched container")
	arena.begin_search(0)
	arena._physics_process(0.5)
	check(is_equal_approx(float(arena.containers[0].progress), 0.5), "search advances while stationary")
	arena.receive_damage(1)
	check(arena.searching == -1 and float(arena.containers[0].progress) == 0.5, "damage interrupts without losing progress")
	arena.begin_search(0); arena._physics_process(1.5)
	check(arena.searching == -1 and arena.ui.menu_open and float(arena.containers[0].progress) == 2, "search resumes and opens loot")
	arena.take_loot("paper")
	check(arena.bag.count("paper") == 12 and int(arena.containers[0].loot.paper) == 0, "loot moves once from source")
	arena.take_loot("paper")
	check(arena.bag.count("paper") == 12, "empty container cannot duplicate loot")
	var before: float = arena.map_elapsed
	arena._physics_process(1)
	check(arena.map_elapsed == before, "field inventory pauses")
	arena.ui.back()
	arena.map_elapsed = 500
	arena.player.position = arena.container_position(1) + Vector2(0, 20)
	arena.begin_search(1)
	check(arena.searching == -1, "five-hour cutoff prevents new search")
	arena.player.position = Vector2(276, 156)
	arena.containers[1].position = [324, 156]
	arena.begin_search(1)
	check(arena.searching == -1, "distant or blocked container cannot search")
	arena.containers[1].position = [240, 360]
	arena.map_elapsed = 10
	arena.attack_time = 0.1
	arena.switch_weapon()
	check(arena.active_slot == 0, "F cannot switch during attack")
	arena.attack_time = -1; arena.switch_weapon()
	check(arena.active_slot == 1 and arena.weapon_index == 1, "F selects second equipped weapon")
	arena.map_elapsed = 10
	arena.containers[1].position = [313, 156]; arena.player.position = Vector2(287, 156)
	arena.begin_search(1)
	check(arena.searching == -1 and not arena.clear_line(arena.player.position, arena.container_position(1)), "wall blocks search even within distance")
	arena.containers[1].position = [240, 360]
	arena.player.position = arena.container_position(0) + Vector2(0, 20)
	var event := InputEventKey.new(); event.physical_keycode = KEY_E; event.pressed = true
	arena._unhandled_input(event)
	check(arena.ui.loot_container == 0 and arena.ui.menu_open, "E reopens nearest searched container")
	arena.ui.back()
	arena.player.position = Vector2(190, 320)
	arena.target_enemy = arena.zombies[0]; arena.intent = "enemy"; arena.stamina = 100
	var count: int = arena.attack_count
	arena.motion_input()
	check(arena.attack_count == count + 1 and arena.intent == "", "automatic approach attacks once at weapon reach")
	for i in range(120): arena._update_attack(1.0 / 60)
	arena.motion_input()
	check(arena.attack_count == count + 1, "automatic attack does not become continuous")
	arena.intent = "move"; arena.searching = 1
	event = InputEventKey.new(); event.physical_keycode = KEY_D; event.keycode = KEY_D; event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	arena.motion_input()
	check(arena.intent == "" and arena.searching == -1, "manual movement cancels automatic intent and search")
	event = event.duplicate(); event.pressed = false; Input.parse_input_event(event); Input.flush_buffered_events()
	arena.equipment = ["axe", "club"]; arena.active_slot = 0; arena.weapon_index = 2
	arena.bag.entries.clear(); arena.bag.add("knife", 1); arena.bag.add("wood", 380)
	old = arena.bag.entries.duplicate(true)
	arena.equip_item(0, 0)
	check(arena.equipment[0] == "axe" and arena.bag.entries == old, "replacement rolls back if old axe cannot fit")
	arena.bag.entries.clear(); arena.bag.add("bandage", 1); arena.health = 40
	arena.use_item(0)
	check(arena.health == 65 and arena.bag.count("bandage") == 0, "healing consumes one item")
	arena.bag.add("can", 1); arena.stamina = 100; arena.use_item(0)
	check(arena.bag.count("can") == 1, "full stamina does not waste food")
	arena.bag.entries.clear(); arena.bag.add("wood", 7)
	arena.map_elapsed = 599; arena.player.position = arena.exits[0]
	arena.update_extraction(0.5)
	check(arena.extraction_eligible and arena.extraction_elapsed == 0.5, "enter before deadline earns countdown grace")
	arena.map_elapsed = 602; arena.update_extraction(4.5)
	check(arena.phase == "home" and arena.completed_trips == 1 and int(arena.stash.wood) == 7 and arena.bag.entries.is_empty(), "grace completes and deposits once")
	arena.extract()
	check(arena.completed_trips == 1 and int(arena.stash.wood) == 7, "repeat extraction cannot duplicate settlement")
	arena.withdraw("wood")
	check(arena.bag.count("wood") == 7 and int(arena.stash.wood) == 0, "warehouse transfer conserves items")
	before = arena.world_time
	arena.deploy(); freeze(); arena._physics_process(10)
	arena.extract()
	check(is_equal_approx(arena.world_time - before, 21960), "early extraction charges actual field time plus both journeys")
	check(int(arena.containers[0].loot.paper) == 0, "redeploy preserves depleted container")
	arena.deploy(); freeze()
	arena.map_elapsed = 599; arena.player.position = arena.exits[0]; arena.extraction_zone = -1
	arena.update_extraction(1); arena.player.position += Vector2(60, 0); arena.map_elapsed = 601; arena.update_extraction(0.1)
	check(arena.phase == "ended", "leaving grace zone after deadline ends run")
	arena.set_phase("field"); freeze(); arena.health = 50; arena.map_elapsed = 600; arena.extraction_zone = -1; arena.player.position = arena.exits[0]; arena.update_extraction(0.1)
	check(arena.phase == "ended", "entry at deadline is too late")
	arena.set_phase("field"); freeze(); arena.health = 50; arena.map_elapsed = 100; arena.extraction_zone = -1; arena.player.position = Vector2(168, 240)
	arena.attack_weapon = arena.WEAPONS[0].duplicate(); arena.attack_time = 0.18; arena.hit_targets = [arena.zombies[0]]; arena.buffered = true
	arena.zombies[0].health = 0; arena.zombies[0].state = "dead"
	arena.bag.add("gold", 2); arena.save_run()
	var saved: Dictionary = Store.read(PATH, arena.valid_save)
	check(not saved.is_empty(), "complete save validates")
	arena.bag.entries.clear(); arena.health = 1; arena.restore_run(saved)
	check(arena.health == 50 and arena.bag.count("gold") == 2 and arena.hit_targets.has(arena.zombies[0]) and arena.buffered and arena.zombies[0].health == 0, "load preserves inventory, death and attack hit guards")
	arena.save_run()
	var file := FileAccess.open(PATH, FileAccess.WRITE); file.store_string('{"version":1,"bag":[]}'); file.close()
	check(not Store.read(PATH, arena.valid_save).is_empty(), "invalid main save falls back to backup")
	arena.receive_damage(100)
	check(arena.phase == "ended", "death ends entire survival")
	arena.loaded = false
	root.remove_child(arena); arena.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix): DirAccess.remove_absolute(PATH + suffix)
	print("EXPEDITION CHECKS PASSED: %d" % checks)
	quit(0)
