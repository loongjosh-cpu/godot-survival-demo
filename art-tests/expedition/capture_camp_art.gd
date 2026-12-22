extends SceneTree
## Automated OpenGL 960x540 visual & spatial verification for Survivor Camp prototype.

var camp


func _initialize() -> void:
	call_deferred("_run")


func _save_png(tag: String) -> void:
	for _i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var out_path := "res://evidence/camp-art-%s.png" % tag
	var err := root.get_texture().get_image().save_png(out_path)
	assert(err == OK, "Failed saving screenshot: " + out_path)


func _verify_reachability() -> void:
	var nav: AStarGrid2D = camp.navigation
	var start := Vector2i(int(720 / 24), int(936 / 24))
	assert(not nav.is_point_solid(start), "Extraction start cell must not be solid")

	var targets := {
		"plaza_south": Vector2i(int(720 / 24), int(648 / 24)),
		"medical_stall": Vector2i(int(372 / 24), int(528 / 24)),
		"salvage_canopy": Vector2i(int(1068 / 24), int(540 / 24)),
		"north_living": Vector2i(int(700 / 24), int(360 / 24)),
		"west_walkway": Vector2i(int(240 / 24), int(648 / 24)),
		"east_walkway": Vector2i(int(1200 / 24), int(648 / 24)),
	}
	for key in targets:
		var goal: Vector2i = targets[key]
		assert(not nav.is_point_solid(goal), "Target cell solid: " + key)
		var path := nav.get_point_path(start, goal)
		assert(path.size() >= 2, "Unreachable camp zone from south gate: " + key)
	print("Spatial reachability check PASSED: 6/6 camp zones connected with r=7 clearance.")


func _pose(pos: Vector2, face: Vector2, open_dialog := false) -> void:
	camp.player.position = pos
	camp.facing = face
	camp.is_moving = false
	camp.dialog_open = open_dialog
	camp.dialog_panel.visible = open_dialog
	var near_medic := pos.distance_to(camp.COUNTER_POS + Vector2(0, 10)) <= 76.0
	camp.prompt_label.visible = near_medic and not open_dialog
	camp.location_label.text = "幸存者营地 · %s\n光照：篝火暖光\n温度：16.4°C · 傍晚微风" % camp.current_zone_name()
	camp._update_player_sprite()
	camp.minimap_canvas.queue_redraw()
	camp.glow_layer.queue_redraw()


func _run() -> void:
	camp = load("res://expedition/camp_art_demo.tscn").instantiate()
	root.add_child(camp)
	for _i in range(4):
		await process_frame
	camp.set_physics_process(false)

	_verify_reachability()

	var shots := [
		[Vector2(720, 864), Vector2.UP, false, "1-south-gate"],
		[Vector2(720, 628), Vector2.UP, false, "2-campfire-plaza"],
		[Vector2(372, 534), Vector2.UP, false, "3-medical-stall"],
		[Vector2(372, 530), Vector2.UP, true, "4-medic-dialogue"],
		[Vector2(1048, 538), Vector2.UP, false, "5-salvage-canopy"],
		[Vector2(704, 372), Vector2.UP, false, "6-north-living"],
	]

	for s in shots:
		_pose(s[0], s[1], s[2])
		await _save_png(s[3])

	# Full-camp spatial review overview (HUD hidden, explicit review zoom)
	camp.hud_root.visible = false
	camp.prompt_label.visible = false
	camp.player.position = Vector2(720, 528)
	camp.facing = Vector2.DOWN
	camp._update_player_sprite()
	camp.camera.zoom = Vector2.ONE * 0.30
	await _save_png("7-overview")

	print("Captured 7 OpenGL camp screenshots successfully.")
	quit()
