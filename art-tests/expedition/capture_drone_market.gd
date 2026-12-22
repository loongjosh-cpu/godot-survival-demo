extends "res://expedition/verify_drone_market.gd"
func shot(label: String):
	arena.camera.global_position=Vector2(960,1248);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena._update_sprite();arena.publish_presentation()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/drone-"+label+".png")
