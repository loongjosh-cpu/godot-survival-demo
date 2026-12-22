extends "res://expedition/run.gd"

func _ready() -> void:
	save_path = "res://saves/preview-only.json"
	super._ready()
	loaded = false # Preview never writes a gameplay save.
	if OS.get_cmdline_user_args().has("club-preview"):
		set_phase("field")
		ui.menu_open = false
		player.position = Vector2(190, 240)
		health = 72; stamina = 45
		attack_weapon = WEAPONS[1].duplicate()
		weapon_index = 1; active_slot = 1
		attack_direction = Vector2.RIGHT; facing = Vector2.RIGHT
		attack_time = 0.19; hit_targets.clear()
		zombies[0].position = Vector2(216, 240)
		for i in range(1, zombies.size()): zombies[i].position = Vector2(550, 400 + i * 10)
		_update_attack(0.04)
	elif OS.get_cmdline_user_args().has("loot-preview") or OS.get_cmdline_user_args().has("field-preview"):
		set_phase("field")
		player.position = container_position(0) + Vector2(0, 20)
		containers[0].progress = containers[0].duration
		bag.add("wood", 12); bag.add("knife", 1); bag.add("bandage", 2)
		ui.loot_container = 0; ui.menu_open = true
		if OS.get_cmdline_user_args().has("field-preview"): ui.menu_open = false
	else:
		stash = {"wood": 18, "iron": 12, "paper": 12, "bandage": 2}
		bag.add("axe", 1); bag.add("wood", 7)
	set_physics_process(false)
	for enemy in zombies: enemy.set_physics_process(false)
	update_props(); _update_sprite(); ui.rebuild()
	if OS.get_cmdline_user_args().has("club-preview"): combat_feedback.update_attack()
	publish_presentation()
	if OS.get_cmdline_user_args().has("inventory-preview"): ui.show_item("bag", bag.entries[0].id, 0)
	if OS.get_cmdline_user_args().has("tooltip-preview"): call_deferred("hover_preview")
	if OS.get_cmdline_user_args().has("settings-preview"): ui.settings.toggle()
	if OS.get_cmdline_user_args().has("split-preview"):
		bag.entries.clear(); bag.add("cloth",7); ui.rebuild()
		ui.drop("bag",Vector2(38,0),ui.drag_data("bag","cloth",0,true))
	if OS.get_cmdline_user_args().has("home-hub-preview"): ui.back()
	if OS.get_cmdline_user_args().has("carry-preview"):
		bag.entries.clear(); bag.add("cloth",7); ui.rebuild(); call_deferred("carry_preview")
	if OS.get_cmdline_user_args().has("character-preview"):
		ui.page = "character"; ui.loot_container = -1; ui.menu_open = true
		bag.add("bandage",2); bag.add("can",2); bag.add("cloth",7); bag.add("iron",6)
		ui.rebuild(); ui.show_item("bag",bag.entries[0].id,0)
	camera.reset_smoothing()

func hover_preview() -> void:
	await get_tree().process_frame
	var event := InputEventMouseMotion.new()
	event.position = get_viewport().get_final_transform() * Vector2(30,125)
	event.global_position = event.position
	Input.parse_input_event(event); Input.flush_buffered_events()

func carry_preview() -> void:
	await get_tree().process_frame
	var event := InputEventMouseButton.new()
	event.position = get_viewport().get_final_transform() * Vector2(25,115); event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT; event.button_mask = MOUSE_BUTTON_MASK_LEFT; event.pressed = true; event.ctrl_pressed = true
	Input.parse_input_event(event); Input.flush_buffered_events(); await get_tree().process_frame
	event = event.duplicate(); event.pressed = false; event.button_mask = 0
	Input.parse_input_event(event); Input.flush_buffered_events(); await get_tree().process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = get_viewport().get_final_transform() * Vector2(80,200); motion.global_position = motion.position; motion.relative = Vector2(55,85)
	Input.parse_input_event(motion); Input.flush_buffered_events()
