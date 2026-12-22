extends SceneTree
func _initialize(): call_deferred("capture")
func capture():
	var arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.player.position=Vector2(930,490)
	for i in range(30): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/starting-supplies-home.png")
	quit()

