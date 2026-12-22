extends SceneTree
func _initialize(): call_deferred("capture")
func capture():
	var arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	for i in range(12): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/power-shortcut-home.png")
	arena.ui.power_shortcut.pressed.emit()
	for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/power-shortcut-overview.png")
	quit()
