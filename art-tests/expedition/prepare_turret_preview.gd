extends SceneTree
func _initialize():call_deferred("render")
func render():
	var viewport:=SubViewport.new();viewport.size=Vector2i(64,64);viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
	var visual=load("res://expedition/turret_visual.gd").new();visual.position=Vector2(32,58);viewport.add_child(visual)
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	var image=viewport.get_texture().get_image();image.save_png("res://expedition/art/home/turret-runtime-v2.png");quit()
