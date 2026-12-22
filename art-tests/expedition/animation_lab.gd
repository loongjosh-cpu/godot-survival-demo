extends "res://expedition/run.gd"
## Safe interactive art validation. Never reads or writes the gameplay save.
func save_run() -> void: pass

func _ready() -> void:
	save_path = "res://saves/animation-lab-preview.json"
	super._ready()
	get_window().title = "主角动画验证 · 不写正式存档"
	set_phase("field")
	player.position = Vector2(190,240); health = 100; stamina = 100
	equipment = ["knife","club"]; active_slot = 1; weapon_index = 1
	var targets := [Vector2(190,210),Vector2(190,270),Vector2(160,240),Vector2(220,240)]
	for i in range(zombies.size()):
		zombies[i].position = targets[i] if i < targets.size() else Vector2(550,400+i*10)
		zombies[i].set_physics_process(false)
	ui.rebuild(); publish_presentation(); camera.reset_smoothing()
	message("动画验证：WASD / 右键或J攻击 / R恢复靶子；不写游戏存档")
	var args := OS.get_cmdline_user_args()
	if args.has("shot-up") or args.has("shot-down"):
		facing = Vector2.UP if args.has("shot-up") else Vector2.DOWN
		attack_direction = facing; attack_weapon = WEAPONS[1].duplicate()
		attack_time = 0.19; hit_targets.clear(); _update_attack(0.04)
		_update_sprite(); combat_feedback.update_attack()
		set_physics_process(false)
		publish_presentation()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene(); return
	super._unhandled_input(event)
