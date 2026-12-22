extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var scene = load("res://expedition/school.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.player.position = Vector2(1056,564)
	scene.camera.reset_smoothing()
	scene._update_sprite()
	scene.publish_presentation()
	scene.ui.status_hud._process(0)
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/hud-labels-small-map.png")
	scene.ui.workbench.open()
	scene.ui.workbench.select_recipe(scene.ui.workbench.RECIPES[0])
	scene.ui.workbench.approve()
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/hud-world-crafting.png")
	scene.free()
	quit()
