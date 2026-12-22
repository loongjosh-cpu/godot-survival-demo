extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func step() -> void:
	await physics_frame
	await process_frame

func verify() -> void:
	var scene = load("res://playable.tscn").instantiate()
	root.add_child(scene)
	await step()
	for direction in ["front", "left", "right", "back"]:
		assert(scene.animations[direction].size() == 9, "Missing frames: " + direction)
	for entry in [[KEY_W, "back"], [KEY_A, "left"], [KEY_S, "front"], [KEY_D, "right"]]:
		var start: Vector2 = scene.character_position
		key(entry[0], true)
		await step()
		assert(scene.moving and scene.facing == entry[1], "Direction input failed")
		assert(scene.character_position.distance_to(start) > 0, "Movement failed")
		for i in range(15):
			await step()
		assert(scene.animation_time > 0.125, "Animation did not advance")
		key(entry[0], false)
		await step()
		var stopped: Vector2 = scene.character_position
		await step()
		assert(not scene.moving and scene.animation_time == 0 and stopped == scene.character_position, "Release did not stop")
	scene.character_position = Vector2(240, 160)
	key(KEY_D, true)
	await step()
	var start: Vector2 = scene.character_position
	await step()
	var straight: float = scene.character_position.distance_to(start)
	key(KEY_W, true)
	await step()
	start = scene.character_position
	await step()
	var diagonal: float = scene.character_position.distance_to(start)
	assert(absf(straight - diagonal) < 0.01, "Diagonal speed mismatch")
	key(KEY_D, false)
	key(KEY_W, false)
	print("PASS: 36 textures, WASD four directions, animation advances, release stops, diagonal speed normalized")
	quit()
