extends SceneTree
func _initialize() -> void: call_deferred("verify")
func verify() -> void:
	var arena = load("res://expedition/run.tscn").instantiate()
	arena.save_path = "res://saves/collision-test-unused.json"
	root.add_child(arena)
	arena.loaded = false
	arena.set_physics_process(false)
	arena.set_phase("field")
	for enemy in arena.zombies: enemy.set_physics_process(false)
	await physics_frame
	await physics_frame
	assert(arena.container_bodies.size() == arena.containers.size())
	var center: Vector2 = arena.container_position(0) + Vector2(0,-5)
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		arena.player.position = center + direction * 40
		var collision = arena.player.move_and_collide(-direction * 80)
		assert(collision != null and collision.get_collider() == arena.container_bodies[0], "Container must stop player from every side")
		arena.begin_search(0)
		assert(arena.searching == 0, "Collision must leave search within reach")
		arena.cancel_command()
	arena.set_phase("home")
	assert(arena.container_bodies[0].collision_layer == 0)
	print("PASS: container footprints, four-side movement/search and home disabling")
	quit()
