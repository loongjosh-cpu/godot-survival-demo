extends SceneTree
func _initialize(): call_deferred("capture")
func capture():
	var preview = load("res://expedition/weapon_art_preview.tscn").instantiate(); root.add_child(preview); preview.set_process(false)
	var directory: String = "res://evidence/%s-engine-frames" % preview.display_weapon.to_lower()
	DirAccess.make_dir_recursive_absolute(directory)
	for i in range(40):
		preview.show_time(i*0.04); await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directory+"/frame_%03d.png" % i)
	print("Captured 40 OpenGL frames: ",preview.display_weapon); quit()
