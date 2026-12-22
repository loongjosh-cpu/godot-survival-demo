extends SceneTree
var arena
var checks := 0

func _initialize() -> void:
	call_deferred("verify")

func check(condition: bool, label: String) -> void:
	if not condition:
		printerr("FAIL: "+label)
		quit(1)
		assert(condition,label)
	checks += 1

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func step() -> void:
	await physics_frame
	await process_frame

func clear_enemies() -> void:
	for z in arena.zombies:
		arena.remove_child(z)
		z.queue_free()
	arena.zombies.clear()

func verify() -> void:
	arena = load("res://combat/arena.tscn").instantiate()
	root.add_child(arena)
	await step()
	for z in arena.zombies: z.set_physics_process(false)
	key(KEY_SHIFT,true)
	await step()
	key(KEY_SHIFT,false)
	check(arena.mode=="run","Shift toggles run")
	key(KEY_CAPSLOCK,true)
	await step()
	key(KEY_CAPSLOCK,false)
	check(arena.mode=="sneak","Caps switches run directly to sneak")
	key(KEY_SHIFT,true)
	await step()
	key(KEY_SHIFT,false)
	check(arena.mode=="run","Shift switches sneak to run")
	arena.stamina = 0.1
	key(KEY_D,true)
	await step()
	key(KEY_D,false)
	check(arena.exhausted and arena.mode=="walk","Run exhaustion falls back to walk")
	arena.toggle_mode("run")
	check(arena.mode=="walk","Exhausted cannot restart running")
	arena.set_physics_process(false)
	clear_enemies()
	arena.player.position = Vector2(168,240)
	arena.facing = Vector2.RIGHT
	arena.stamina = 100
	var nearest = arena.spawn_zombie(Vector2(184,240))
	var farther = arena.spawn_zombie(Vector2(189,240))
	nearest.set_physics_process(false)
	farther.set_physics_process(false)
	arena.request_attack()
	arena._update_attack(0.13)
	arena._update_attack(0.01)
	check(nearest.health==40 and farther.health==60,"Knife hits nearest once")
	check(arena.exposure==6 and arena.exposure_time>0,"Only successful hit raises exposure")
	arena._update_attack(1)
	arena.player.position = Vector2(100,100)
	arena.exposure = 0
	arena.request_attack()
	arena._update_attack(0.13)
	check(arena.exposure==0,"Miss does not raise exposure")
	var locked: Vector2 = arena.attack_direction
	key(KEY_W,true)
	arena._physics_process(0.01)
	key(KEY_W,false)
	check(arena.facing==locked,"Attack locks facing while movement remains possible")
	arena._update_attack(0.2)
	arena.request_attack()
	check(arena.buffered,"Late recovery accepts one buffer")
	var count: int = arena.attack_count
	arena._update_attack(0.2)
	check(arena.attack_count==count+1,"Buffer starts next attack")
	arena._update_attack(1)
	arena.stamina = 0
	count = arena.attack_count
	arena.request_attack()
	check(arena.attack_count==count and arena.attack_time<0,"Insufficient stamina blocks attack")
	check(not arena.clear_line(Vector2(280,240),Vector2(320,240)),"Wall blocks line")
	check(arena.path_direction(Vector2(260,240),Vector2(340,240))!=Vector2.ZERO,"Navigation finds route around wall")
	clear_enemies()
	arena.player.position = Vector2(280,240)
	arena.facing = Vector2.RIGHT
	arena.weapon_index = 2
	arena.stamina = 100
	var hidden = arena.spawn_zombie(Vector2(313,240))
	hidden.set_physics_process(false)
	arena.request_attack()
	arena._update_attack(0.36)
	check(hidden.health==60,"Weapon cannot hit through wall")
	check(not hidden.sees_player(),"Wall blocks aggro")
	arena._update_attack(1)
	arena.player.position = Vector2(200,400)
	clear_enemies()
	for pos in [Vector2(217,395),Vector2(222,400),Vector2(225,408),Vector2(229,400)]:
		var z = arena.spawn_zombie(pos)
		z.set_physics_process(false)
	arena.stamina = 100
	arena.request_attack()
	arena._update_attack(0.36)
	var hurt := 0
	for z in arena.zombies:
		if z.health<60: hurt+=1
	check(hurt==3,"Axe caps targets at three")
	clear_enemies()
	arena.player.position = Vector2(200,200)
	var enemy = arena.spawn_zombie(Vector2(218,200))
	enemy.set_physics_process(false)
	enemy._physics_process(0.01)
	check(enemy.state=="attack","Enemy starts attack in range")
	arena.player.position = Vector2(200,230)
	enemy._physics_process(0.41)
	check(arena.health==100,"Moving out of locked attack dodges damage")
	arena.player.position = Vector2(320,240)
	enemy.position = Vector2(260,240)
	enemy.state = "chase"
	enemy.last_seen = Vector2(260,240)
	enemy._physics_process(0.1)
	check(enemy.state=="search" and enemy.last_seen==Vector2(260,240),"Occlusion searches last known position, not current player")
	enemy._physics_process(8.1)
	check(enemy.state=="return","Search expires and returns")
	arena.receive_damage(100)
	check(arena.health==0 and arena.attack_time<0,"Death ends player action")
	print("PASS: %d combat checks" % checks)
	quit(0)
