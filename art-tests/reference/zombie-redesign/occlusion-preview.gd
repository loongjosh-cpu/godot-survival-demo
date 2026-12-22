extends "res://combat/arena.gd"

func _ready() -> void:
	super._ready()
	set_physics_process(false)
	for enemy in zombies:
		remove_child(enemy)
		enemy.queue_free()
	zombies.clear()
	player.position = Vector2(560, 365)
	camera.position_smoothing_enabled = false
	camera.position = Vector2(0, -65)
	_update_sprite()
	for pos in [Vector2(515, 278), Vector2(570, 329)]:
		var enemy = spawn_zombie(pos)
		enemy.set_physics_process(false)
		enemy.facing = Vector2.DOWN
		enemy._update_visual(false)
		enemy.z_index = int(pos.y)
