extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	var arena = load("res://expedition/run.tscn").instantiate(); root.add_child(arena); arena.deploy(); arena.set_physics_process(false)
	for z in arena.zombies: z.set_physics_process(false); z.collision_layer = 0
	var enemy = arena.zombies[0]; enemy.collision_layer = 4
	for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		for side in [-1,1]:
			arena.player.position = Vector2(168,400); enemy.position = arena.player.position+direction.rotated(PI/4*side)*14.2
			enemy.health = 60; enemy.show(); arena.attack_time = -1; arena.stamina = 100; arena.facing = direction; arena.weapon_index = 0
			arena.request_attack(); arena._update_attack(0.13)
			check(enemy.health == 40,"knife hits touching diagonal body facing %s side %d" % [direction,side])
	check(not arena.in_sector(Vector2.ZERO,Vector2(-14,0),Vector2.RIGHT,22,60,7),"close rear target stays outside forward attack")
	check(not arena.in_sector(Vector2.ZERO,Vector2(40,0),Vector2.RIGHT,22,60,7),"body radius does not grant excessive reach")
	check(arena.player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING and enemy.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING,"both actors use top-down floating collision")
	check(arena.player.platform_floor_layers == 0 and enemy.platform_floor_layers == 0 and arena.player.platform_wall_layers == 0 and enemy.platform_wall_layers == 0,"actors cannot carry each other as moving platforms")
	arena.player.position = Vector2(168,400); enemy.position = Vector2(182.2,400); arena.attack_time = -1
	await physics_frame
	var start: Vector2 = enemy.position
	for i in range(20): arena.player.velocity = Vector2(90,0); arena.player.move_and_slide(); await physics_frame
	check(enemy.position.distance_to(start)<0.01,"walking into stationary enemy does not push it")
	var separation: float = arena.player.position.distance_to(enemy.position)
	for i in range(15): arena.player.velocity = Vector2(-90,0); arena.player.move_and_slide(); await physics_frame
	check(arena.player.position.distance_to(enemy.position)>separation+10,"player can back away after contact")
	arena.player.position = Vector2(168,400); enemy.position = Vector2(182.2,400); enemy.health = 60; enemy.state = "chase"; enemy.timer = 0
	await physics_frame
	var player_start: Vector2 = arena.player.position
	for i in range(60):
		enemy._physics_process(1.0/60)
		arena.player.velocity = Vector2.ZERO; arena.player.move_and_slide(); await physics_frame
	check(arena.player.position.distance_to(player_start)<0.2,"active zombie AI contact cannot drag a stationary player")
	separation = arena.player.position.distance_to(enemy.position)
	for i in range(20):
		arena.player.velocity = Vector2(-90,0); arena.player.move_and_slide()
		enemy._physics_process(1.0/60); await physics_frame
	check(arena.player.position.distance_to(enemy.position)>separation+2,"player can separate while enemy continues pursuing")
	print("MELEE CONTACT CHECKS PASSED: ",checks); quit()

