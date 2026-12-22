extends SceneTree
func _initialize(): call_deferred("capture")
func capture():
	var preview = load("res://expedition/zombie_art_preview.tscn").instantiate(); root.add_child(preview); preview.set_process(false)
	var directory := "res://evidence/zombie-engine-frames"
	DirAccess.make_dir_recursive_absolute(directory)
	for i in range(80):
		preview.show_time(i*0.05); await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directory+"/frame_%03d.png" % i)
	print("Captured 80 OpenGL zombie frames"); quit()
