extends "res://expedition/school_run.gd"
func _ready():
	super._ready(); deploy(); loaded = false; set_physics_process(false)
	var index := 2 if OS.get_cmdline_user_args().has("axe-preview") else 0
	weapon_index = index; active_slot = 0; equipment[0] = "axe" if index == 2 else "knife"
	player.position = Vector2(190,400); facing = Vector2.RIGHT
	attack_weapon = WEAPONS[index].duplicate(); attack_direction = facing
	attack_time = float(attack_weapon.wind)+float(attack_weapon.active)*0.5; hit_targets.clear()
	for enemy in zombies: enemy.set_physics_process(false); enemy.hide()
	var enemy = zombies[0]; enemy.show(); enemy.position = player.position+Vector2(26,0); enemy.health = 60
	enemy.facing = Vector2.LEFT; enemy._update_visual(false)
	_update_attack(0); _update_sprite(); combat_feedback.tick(0.06)
	update_props(); ui.rebuild(); publish_presentation(); camera.reset_smoothing()
