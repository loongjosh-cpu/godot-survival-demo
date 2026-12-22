extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func frame_at(point: Vector2) -> Image:
	arena.player.position = point; arena._update_sprite(); arena.camera.force_update_scroll()
	for i in range(3): await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.deploy()
	arena.player.position = Vector2(432,340); arena.transition_portal(0); arena.set_physics_process(false); arena.ui.hide()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	check(not arena.camera.position_smoothing_enabled and arena.camera.process_callback == Camera2D.CAMERA2D_PROCESS_PHYSICS,"camera follows on physics ticks without fractional smoothing")
	check(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"),"pixel art transform snapping enabled")
	var reference: PackedByteArray
	var stable := true; var aligned := true
	for i in range(12):
		var frame: Image = await frame_at(Vector2(300.2+i*0.7,280.2+i*0.3))
		var transform: Transform2D = arena.get_global_transform_with_canvas()
		aligned = aligned and transform.origin.is_equal_approx(transform.origin.round())
		var point: Vector2 = transform*Vector2(96,288)
		var patch := frame.get_region(Rect2i(Vector2i(point.round()),Vector2i(36,12))).get_data()
		if i == 0: reference = patch
		else: stable = stable and patch == reference
		if i in [0,11]: frame.save_png("res://evidence/pixel-camera-%02d.png" % i)
	check(aligned,"fractional player movement produces integer canvas translations")
	check(stable,"same 101 floor patch remains pixel-identical through twelve camera positions")
	check(arena.player.position != arena.player.position.round(),"camera alignment preserves fractional physics position")
	print("PIXEL CAMERA CHECKS PASSED: ",checks); quit()
