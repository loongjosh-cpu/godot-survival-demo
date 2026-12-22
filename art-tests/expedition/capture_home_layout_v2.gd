extends "res://expedition/verify_home_raid.gd"
func shot(name: String,point: Vector2):
	arena.player.position=point;arena._update_sprite();arena.camera.zoom=Vector2(0.75,0.75);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/layout-v2-"+name+".png")
func verify():
	arena=load("res://expedition/raid_test.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	await shot("house-front",Vector2(876,960))
	await shot("courtyard",Vector2(876,1200))
	await shot("gate",arena.home_site.GATE_POINT-Vector2(0,44))
	await shot("deployment",Vector2(876,1872))
	await shot("northwest",Vector2(48,48))
	await shot("northeast",Vector2(1680,48))
	await shot("southwest",Vector2(48,2256))
	await shot("southeast",Vector2(1680,2256))
	arena.free();paused=false;await process_frame;quit()
