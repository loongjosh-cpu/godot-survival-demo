extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1
func verify():
	var arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.deploy(); arena.set_physics_process(false)
	for enemy in arena.zombies: enemy.set_physics_process(false); enemy.collision_layer = 0
	var counts := {}; var floors := [0,0,0]
	for i in range(arena.zombies.size()):
		var enemy = arena.zombies[i]
		counts[enemy.kind] = counts.get(enemy.kind,0)+1; floors[arena.enemy_floors[i]] += 1
		check(enemy.health == enemy.max_health,"type health initialized")
	check(counts == {"normal":21,"swift":4,"brute":3} and floors == [2,11,15],"28 enemies and resource-floor distribution")
	check(not counts.has("lurker"),"no dormant type")
	var enemy = arena.zombies[0]
	for kind in ["normal","swift","brute"]:
		enemy.configure(kind); enemy.show(); enemy.position = Vector2(250,400); arena.player.position = Vector2(274,400)
		arena.health = 100; arena.hit_stun = 0; enemy.state = "attack"; enemy.timer = 0; enemy.hit_player = false; enemy.attack_direction = Vector2.RIGHT
		enemy._physics_process(float(enemy.stats.wind)-0.01)
		check(arena.health == 100,"no early hit "+kind)
		enemy._physics_process(0.02)
		var expected: float = 100-float(enemy.stats.damage)
		check(arena.health == expected,"single hit uses correct damage "+kind)
		enemy._physics_process(0.02); check(arena.health == expected,"attack cannot hit twice "+kind)
		enemy.configure(kind); enemy.state = "attack"; enemy.timer = 0; enemy.hit_player = false
		arena.health = 100; arena.player.position = Vector2(282,400)
		enemy._physics_process(float(enemy.stats.wind)+0.01)
		check(arena.health == (expected if kind == "swift" else 100),"only swift hits extended distance")
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			enemy.facing = direction; enemy.state = "idle"; enemy._update_visual(false)
			if kind != "normal":
				check(enemy.pose_frames.size() == 3 and enemy.visual.texture.get_size() == Vector2(96,64),"complete directional poses "+kind)
				check(enemy.visual.flip_h == (direction == Vector2.RIGHT),"only right direction mirrors unarmed side")
				enemy.state = "attack"; enemy.timer = 0; enemy._update_visual(false); var wind_texture = enemy.visual.texture
				enemy.timer = float(enemy.stats.wind)+0.01; enemy._update_visual(false)
				check(enemy.visual.texture != wind_texture,"attack changes from windup to contact pose")
		for frames in enemy.pose_frames.values():
			for frame in frames:
				var image: Image = frame.get_image(); var bounds: Rect2i = image.get_used_rect()
				check(bounds.end.y == 60 and bounds.position.x > 0 and bounds.end.x < 96,"variant feet alignment and unclipped canvas")
		enemy.configure(kind); enemy.position = Vector2(250,400); arena.player.position = Vector2(264,400)
		arena.walls.assign([Rect2(256,380,2,40)])
		arena.health = 100; enemy.state = "attack"; enemy.timer = 0; enemy.hit_player = false; enemy.attack_direction = Vector2.RIGHT
		enemy._physics_process(float(enemy.stats.wind)+0.01)
		check(arena.health == 100,"all type attacks blocked by wall")
		arena.walls.clear()
		enemy.receive_hit(1000,Vector2.ZERO,0)
		check(not enemy.visible and enemy.collision_layer == 0 and enemy.collision_mask == 0,"each type dies without visual or collision ghost")
	check(not arena.persistence_enabled,"no gameplay saves")
	print("ZOMBIE TYPE CHECKS PASSED: ",checks); quit()
