extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	arena = load("res://expedition/run.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); arena.deploy()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	arena.player.position = Vector2(190,240)
	var fx = arena.combat_feedback
	check(fx.weapon_poses.size()==2,"both PixelSprite weapon sequences loaded")
	for index in [0,2]:
		var weapon: Dictionary = arena.WEAPONS[index]
		var valid_frames := true
		for direction in ["front","back","left","right"]:
			var frames: Array = fx.weapon_poses[weapon.name][direction]
			valid_frames = valid_frames and frames.size()==9
			for texture in frames:
				var im: Image = texture.get_image(); var rect: Rect2i = im.get_used_rect()
				valid_frames = valid_frames and im.get_size()==Vector2i(128,88) and rect.end.y>=79 and rect.end.y<=81 and im.get_pixel(0,0).a==0
		check(valid_frames,"%s 36 transparent frames have consistent canvas and ground baseline" % weapon.name)
		for direction in [Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT]:
			arena.attack_weapon = weapon; arena.attack_direction = direction
			for t in [weapon.wind*0.5,weapon.wind+weapon.active*0.5,weapon.wind+weapon.active+weapon.recover*0.5]:
				arena.attack_time = t; fx.tick(0)
				check(fx.pose_frame>=0 and arena.sprite.texture==fx.weapon_poses[weapon.name][fx.pose_direction][fx.pose_frame],"%s %s stage %s selects its own pose" % [weapon.name,direction,t])
			check(arena.sprite.position==Vector2(0,-36) and arena.sprite.scale==Vector2.ONE and not arena.sprite.flip_h,"%s %s preserves feet anchor without mirroring opposite weapon hand" % [weapon.name,direction])
		arena.attack_time = -1; arena.locomotion_moving = false; arena._update_sprite(); fx.tick(0)
		check(not fx.swish.visible and arena.sprite.texture.resource_path.contains("survivor-idle/"),"%s completion returns normal idle" % weapon.name)
	check(fx.poses.front.size()==9 and arena.WEAPONS[0].damage==20 and arena.WEAPONS[2].damage==40,"club sequences and gameplay weapon damage remain intact")
	check(not arena.persistence_enabled,"weapon preview tests do not save")
	print("WEAPON ART CHECKS PASSED: ",checks); quit()
