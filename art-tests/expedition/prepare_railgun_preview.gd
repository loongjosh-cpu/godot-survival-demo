extends SceneTree
func _initialize():call_deferred("render")
func render():
	var viewport:=SubViewport.new();viewport.size=Vector2i(96,96);viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
	var visual=load("res://expedition/railgun_visual.gd").new();visual.position=Vector2(48,82);viewport.add_child(visual)
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://expedition/art/home/railgun-runtime-v1.png");quit()
