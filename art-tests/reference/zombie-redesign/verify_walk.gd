extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var arena = load("res://combat/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.set_physics_process(false)
	for actor in arena.zombies:
		actor.set_physics_process(false)
	var enemy = arena.zombies[0]
	var seen: Dictionary = {}
	for facing in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		enemy.facing = facing
		enemy._update_visual(true)
		var first: Texture2D = enemy.visual.texture
		for index in range(9):
			enemy.animation_time = index / 8.0
			enemy._update_visual(true)
			var tex: Texture2D = enemy.visual.texture
			assert(tex != null and tex.get_size() == first.get_size(), "Shared canvas")
			var feet: float = enemy.visual.position.y + (tex.get_height() / 2.0 - 4) * enemy.visual.scale.y
			assert(absf(feet) < 0.01, "Foot anchor")
			seen[tex.resource_path] = true
		enemy.animation_time = 1.125
		enemy._update_visual(true)
		assert(enemy.visual.texture == first, "Loop wraps to first frame")
		enemy._update_visual(false)
		assert(enemy.visual.texture == first, "Idle stays in the same visual sequence")
	assert(seen.size() == 36, "All four direction sequences distinct and loadable")
	enemy.facing = Vector2.DOWN
	enemy.state = "attack"
	for phase in [0.0, 0.2, 0.42, 0.6, 0.95]:
		enemy.timer = phase
		enemy._update_visual(false)
		var expected := 1 if phase < 0.15 or phase >= 0.85 else (2 if phase < 0.4 else (3 if phase < 0.5 else 4))
		assert(enemy.visual.texture.resource_path.ends_with("frame_%02d.png" % expected), "Attack pose matches hit phase")
		assert(enemy.visual.texture.resource_path.contains("zombie-attack"), "Actual attack artwork")
	enemy.state = "idle"
	enemy.animation_time = 0.5
	enemy.facing = Vector2.LEFT
	enemy._update_visual(true)
	assert(enemy.animation_time == 0.5, "Turning does not restart the walk clock")
	print("PASS: attack windup/hit/recovery sprites and continuous turning clock")
	print("PASS: 36 zombie frames, 4 direction loops, fixed feet anchors and idle transitions")
	quit()
