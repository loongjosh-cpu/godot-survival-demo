extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1
func verify():
	var arena = load("res://expedition/school.tscn").instantiate()
	root.add_child(arena); arena.deploy(); arena.set_physics_process(false)
	for enemy in arena.zombies: enemy.set_physics_process(false); enemy.collision_layer = 0
	arena.player.position = Vector2(168,400)
	arena.request_attack(); arena.buffered = true
	arena.receive_damage(10)
	check(arena.health == 90 and arena.hit_stun == 0.5,"damage starts half-second stun")
	check(arena.attack_time < 0 and not arena.buffered,"hit interrupts attack and cached attack")
	arena.destination = Vector2(220,400); arena.intent = "move"
	var start: Vector2 = arena.player.position
	for i in range(5): arena._physics_process(0.1)
	check(arena.player.position == start,"mouse movement cannot bypass stun")
	arena.request_attack(); check(arena.attack_time < 0,"cannot attack while stunned")
	arena.receive_damage(10)
	check(arena.health == 80 and arena.hit_stun == 0.5,"another enemy damages and refreshes stun without immunity")
	arena._physics_process(0.25)
	arena.receive_damage(0); check(is_equal_approx(arena.hit_stun,0.25),"zero damage does not refresh stun")
	arena._physics_process(0.25); arena._physics_process(0.01)
	arena.request_attack(); check(arena.attack_time >= 0,"attack returns after stun expires")
	arena.receive_damage(100); check(arena.phase == "ended" and arena.player.velocity == Vector2.ZERO,"lethal damage still ends run")
	print("HIT STUN CHECKS PASSED: ",checks); quit()
