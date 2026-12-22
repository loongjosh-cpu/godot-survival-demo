extends "res://expedition/verify_home_power.gd"
func shot(label: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/large-battery-v2-"+label+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var small:=make("small_battery",Vector2(672,1080)); var large:=make("large_battery",Vector2(792,1080))
	arena.player.position=Vector2(768,1160); arena.camera.reset_smoothing(); arena.feedback_time=0; arena._update_sprite(); arena.publish_presentation(); await shot("world")
	near(large); arena.power.open(large); await shot("empty")
	arena.ui.back(); arena.power.charge=5000; arena.power.open(large); await shot("half-full")
	arena.ui.back(); arena.construction.open_catalog(); arena.ui.construction_category="能源"; arena.ui.construction_selection="large_battery"; arena.ui.rebuild(); await shot("catalogue")
	print("LARGE BATTERY: four real rendered views, half-full is explicit charge fixture"); arena.free(); paused=false; quit()

