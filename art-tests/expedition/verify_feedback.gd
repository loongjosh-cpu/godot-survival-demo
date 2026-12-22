extends SceneTree
var arena
var checks := 0
func _initialize() -> void: call_deferred("verify")
func check(value: bool, label: String) -> void:
	if not value:
		printerr("FAIL: " + label); quit(1); assert(value, label)
	checks += 1
	print("PASS: " + label)
func verify() -> void:
	arena = load("res://expedition/preview.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.set_phase("field"); arena.ui.menu_open = false
	arena.player.position = Vector2(190,240)
	for enemy in arena.zombies: enemy.position = Vector2(550,400)
	arena.attack_weapon = arena.WEAPONS[1].duplicate()
	arena.attack_direction = Vector2.RIGHT
	arena.attack_time = 0.15
	var fx = arena.combat_feedback
	fx.tick(0)
	check(fx.pose_frame >= 0 and not fx.swish.visible, "windup pose without early trail")
	arena.attack_time = 0.23; fx.tick(0)
	check(fx.swish.visible and fx.total_impacts == 0, "empty swing has trail without false hit")
	arena.zombies[0].position = Vector2(216,240)
	arena.hit_targets.clear(); arena._update_attack(0)
	check(fx.total_impacts == 1 and fx.bursts.size() == 1, "actual hit creates one impact")
	arena._update_attack(0)
	check(fx.total_impacts == 1, "same attack does not repeat impact")
	fx.tick(0.21)
	check(fx.bursts.is_empty(), "impact expires")
	arena.attack_direction = Vector2.LEFT; fx.tick(0)
	check(fx.pose_direction == "left" and arena.sprite.texture == fx.poses.left[fx.pose_frame], "left attack selects prepared left sequence")
	arena.attack_time = -1; arena._update_sprite(); fx.tick(0)
	check(not fx.swish.visible and not arena.sprite.flip_h and arena.sprite.position == Vector2(0,-36), "finished stationary attack restores idle sprite")
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		arena.attack_direction = direction; arena.attack_time = 0.25
		fx.tick(0)
		check(fx.pose_frame >= 0 and arena.sprite.texture != null and arena.sprite.texture.resource_path.contains("survivor-club/"), "held club attack visible for " + str(direction))
	arena.attack_time = -1; arena.locomotion_moving = false
	arena.idle_time = 0; arena._update_sprite()
	var resting_texture = arena.sprite.texture
	arena.idle_time = 0.26; arena._update_sprite()
	check(arena.sprite.texture != resting_texture and arena.sprite.texture.resource_path.contains("survivor-idle/"), "stationary survivor cycles independent idle frames")
	arena.locomotion_moving = true; arena.animation_time = 0.4; arena._update_sprite()
	check(arena.sprite.texture in arena.animations.values().reduce(func(all_frames, frames): return all_frames + frames, []), "actual movement switches to walk sequence")
	arena.locomotion_moving = false
	arena.attack_weapon = arena.WEAPONS[0].duplicate(); arena.attack_time = 0.15
	fx.tick(0)
	check(fx.swish.visible and fx.swish.scale == Vector2(0.36,0.24) and (fx.pose_frame >= 0 if fx.weapon_poses.has("Knife") else fx.pose_frame == -1), "knife uses compact trail and its own available pose sequence")
	arena.health = 72; arena.stamina = 45; arena.publish_presentation()
	var hud = arena.ui.status_hud
	hud._process(0)
	check(hud.health_bar.value == 72 and hud.near_stamina.value == 45, "health and character stamina follow published state")
	check(hud.survival_bars.size() == 4 and hud.get("stamina_bar") == null, "corner HUD contains five states without a stamina bar")
	check(hud.near_stamina.visible and hud.near_stamina.position == arena.player.get_global_transform_with_canvas().origin+Vector2(-15,10), "depleted stamina appears directly below player")
	arena.ui.menu_open = true; hud._process(0)
	check(not hud.near_stamina.visible, "stamina indicator hides behind open inventory")
	arena.ui.menu_open = false
	var limited = arena.presentation_state(); limited.stamina_max = 70; limited.stamina = 70
	hud.update_state(limited); hud._process(0)
	check(hud.near_stamina.max_value == 70 and not hud.near_stamina.visible, "full reduced stamina maximum hides indicator")
	limited.stamina = 35; hud.update_state(limited); hud._process(0)
	check(hud.near_stamina.visible and hud.near_stamina.value/hud.near_stamina.max_value == 0.5, "depleted reduced stamina uses actual maximum")
	arena.stamina = arena.stamina_limit(); arena.publish_presentation(); hud._process(0)
	check(not hud.near_stamina.visible, "recovering to full hides character stamina")
	arena.health = 0; fx.tick(0)
	check(not fx.swish.visible and fx.bursts.is_empty(), "death clears effects")
	check(arena.ui.status_hud.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HUD decoration does not capture movement clicks")
	arena.health = 100; arena.attack_time = -1; arena.animation_time = 0.57
	arena.cancel_command(); arena.loaded = true; arena._physics_process(0.016)
	check(arena.animation_time == 0, "stopping resets movement phase instead of freezing last frame")
	var key := InputEventKey.new(); key.physical_keycode = KEY_D; key.pressed = true
	Input.parse_input_event(key); Input.flush_buffered_events()
	arena._physics_process(0.1)
	check(arena.locomotion_moving and arena.sprite.texture in arena.animations.values().reduce(func(all_frames, frames): return all_frames + frames, []), "physical WASD input enters walk")
	var key_release = key.duplicate(); key_release.pressed = false
	Input.parse_input_event(key_release); Input.flush_buffered_events()
	arena._physics_process(0.016)
	check(not arena.locomotion_moving and arena.sprite.texture.resource_path.contains("survivor-idle/"), "physical key release immediately enters independent idle")
	print("FEEDBACK CHECKS PASSED: ", checks)
	quit()
