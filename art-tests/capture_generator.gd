extends "res://expedition/verify_generator.gd"
func shot(label: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/generator-v1-"+label+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var id:=make("small_generator",Vector2(720,1080)); var battery:=make("small_battery",Vector2(840,1080))
	near(id); arena.bag.entries.clear(); assert(arena.bag.add("charcoal",2)==0); assert(arena.power.load_fuel(id)); arena.power.toggle(id)
	arena.world_time=20*3600; arena.feedback_time=0; arena._update_sprite(); arena.camera.reset_smoothing(); arena.publish_presentation(); await shot("world")
	arena.power.open(id); await shot("loaded")
	arena.ui.back(); advance(1800); near(id); arena.power.open(id); await shot("partly-used")
	arena.ui.back(); advance(3*3600); near(id); arena.power.open(id); await shot("exhausted")
	arena.ui.back(); arena.construction.open_catalog(); arena.ui.construction_category="能源"; arena.ui.construction_selection="small_generator"; arena.ui.rebuild(); await shot("catalogue")
	print("GENERATOR: five rendered views captured"); arena.free(); paused=false; quit()
