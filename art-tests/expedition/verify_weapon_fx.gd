extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	arena = load("res://expedition/run.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); arena.deploy()
	for enemy in arena.zombies: enemy.set_physics_process(false); enemy.position = Vector2(780,450)
	var fx = arena.combat_feedback
	arena.player.position = Vector2(190,240)
	for index in [0,2]:
		var weapon: Dictionary = arena.WEAPONS[index]
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			arena.attack_weapon = weapon; arena.attack_direction = direction; arena.attack_time = weapon.wind/2
			fx.tick(0); check(not fx.swish.visible,"%s %s anticipation has no early trail" % [weapon.name,direction])
			arena.attack_time = weapon.wind+weapon.active/2; fx.tick(0)
			check(fx.swish.visible and is_equal_approx(fx.swish.rotation,direction.angle()),"%s %s has facing-aligned active trail" % [weapon.name,direction])
		var enemy = arena.zombies[0]; enemy.position = Vector2(210,240); enemy.health = 60; enemy.show()
		arena.attack_direction = Vector2.RIGHT; arena.attack_time = weapon.wind+weapon.active/2; arena.hit_targets.clear()
		var before: int = fx.total_impacts
		arena._update_attack(0)
		check(fx.total_impacts==before+1 and enemy.health==60-weapon.damage,"%s real damage generates one impact" % weapon.name)
		arena._update_attack(0); check(fx.total_impacts==before+1,"%s repeated active ticks cannot duplicate impact" % weapon.name)
		fx.tick(0.21); check(fx.bursts.is_empty(),"%s impact expires" % weapon.name)
		enemy.position = Vector2(780,450)
	check(fx.FX_PROFILES.Knife.trail_scale != fx.FX_PROFILES.Axe.trail_scale,"knife and axe use distinct visual proportions")
	arena.player.position = Vector2(274,200); arena.attack_direction = Vector2.RIGHT; arena.attack_time = 0.4; arena.attack_weapon = arena.WEAPONS[2]; fx.tick(0)
	check(not fx.swish.visible,"wall blocks axe trail")
	arena.attack_time = -1; fx.tick(0); check(not fx.swish.visible,"ending clears trail")
	arena.set_phase("home"); fx.tick(0); check(fx.bursts.is_empty(),"home clears transient effects")
	print("WEAPON FX CHECKS PASSED: ",checks); quit()
