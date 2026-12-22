extends SceneTree
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var preview = load("res://expedition/animation_preview.tscn").instantiate()
	root.add_child(preview); preview.set_process(false)
	DirAccess.make_dir_recursive_absolute("res://evidence/survivor-engine-frames")
	for i in range(60):
		preview.show_time(i*0.05)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.save_png("res://evidence/survivor-engine-frames/frame_%03d.png" % i)
	print("Captured 60 real OpenGL frames, one 3-second idle/attack loop")
	quit()
