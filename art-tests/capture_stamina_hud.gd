extends SceneTree
func _initialize(): call_deferred("capture")
func capture():
	var scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene)
	scene.set_physics_process(false); scene.player.position=Vector2(1056,564); scene._update_sprite()
	scene.camera.reset_smoothing(); scene.stamina=45; scene.publish_presentation()
	for i in range(12): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/stamina-below-player.png")
	scene.stamina=scene.stamina_limit(); scene.publish_presentation()
	for i in range(3): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/stamina-full-hidden.png")
	scene.free(); quit()
