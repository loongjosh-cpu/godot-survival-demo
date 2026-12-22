extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.deploy(); arena.player.position = Vector2(432,340); arena.transition_portal(0)
	arena.doors.set_physics_process(false); arena.container_appearance.set_physics_process(false)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	await physics_frame
	var door: Dictionary = arena.doors.entries[0]
	arena.player.position = Vector2(276,386)
	check(not arena.doors.accessible(0,arena.player),"latest 28-pixel player range rejects former 50-pixel interaction")
	arena.player.position = Vector2(276,400)
	check(not arena.doors.accessible(0,arena.player),"interaction still rejects beyond 56 pixels")
	var enemy = arena.zombies[2]
	door.open = true; arena.apply_geometry(); arena.player.position = Vector2(276,332); enemy.position = Vector2(276,328)
	var hp: float = arena.health; var enemy_hp: float = enemy.health
	arena.doors.begin(0,arena.player); arena.doors._physics_process(1.51)
	check(not door.open,"occupied door closes after timed action")
	check(arena.player.position.y>330 and enemy.position.y<330,"units pushed to their original respective sides")
	check(not door.rect.grow(8).has_point(arena.player.position) and not door.rect.grow(8).has_point(enemy.position),"both bodies clear new closed collision")
	check(arena.health==hp and enemy.health==enemy_hp,"squeeze does not deal damage")
	door.open = true; arena.apply_geometry(); arena.player.position = Vector2(276,332); enemy.position = Vector2(276,334)
	arena.doors.begin(0,arena.player); arena.doors._physics_process(1.51)
	check(not door.open and arena.player.position.distance_to(enemy.position)>=16,"same-side crowd receives separate nonoverlapping positions")
	# Constrain all exits: relocation must fail atomically and leave the door open.
	door.open = true; arena.apply_geometry(); arena.player.position = Vector2(276,332); enemy.position = Vector2(276,328)
	var obstruction := StaticBody2D.new(); obstruction.collision_layer = 1
	for y in [310,350]:
		var shape := RectangleShape2D.new(); shape.size = Vector2(72,8)
		var c := CollisionShape2D.new(); c.shape = shape; c.position = Vector2(276,y); obstruction.add_child(c)
	arena.add_child(obstruction); await physics_frame
	var before: Vector2 = arena.player.position; var enemy_before: Vector2 = enemy.position
	check(not arena.doors.clear_threshold(door),"no safe space rejects unsafe displacement")
	check(arena.player.position==before and enemy.position==enemy_before and door.open,"failed squeeze moves no units and leaves door open")
	obstruction.queue_free(); await physics_frame
	arena.player.position = Vector2(816,276); enemy.position = Vector2(336,264); arena.refresh_information(); arena.update_props()
	var cabinet = arena.container_sprites[1]
	arena.container_appearance._physics_process(0.2)
	check(is_equal_approx(cabinet.modulate.a,0.25),"file cabinet fades when projected artwork overlaps player behind it")
	check(arena.container_bodies[1].collision_layer == 1,"faded container keeps physical collision")
	arena.update_props(); check(is_equal_approx(cabinet.modulate.a,0.25),"normal prop refresh preserves fading")
	arena.player.position = Vector2(816,320); arena.container_appearance._physics_process(0.2)
	check(cabinet.modulate.a==1.0,"cabinet restores opacity once player is no longer behind it")
	check(arena.player.test_move(Transform2D(0,Vector2(840,310)),Vector2(0,-50)),"real movement still collides with cabinet footprint")
	check(not arena.persistence_enabled,"testing stays without saves")
	print("SQUEEZE/OCCLUSION CHECKS PASSED: ",checks); quit()
