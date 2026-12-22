extends "res://expedition/verify_home_raid.gd"
func shot(id: String):
	arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation();arena.raids.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/raid-"+id+".png")
func verify():
	await setup();arena.player.position=Vector2(1104,1080);arena.camera.zoom=Vector2(0.75,0.75);start_first();arena.advance_calendar(5*36)
	arena.player.position=Vector2(876,1176);await shot("gate-under-attack")
	arena.player.position=Vector2(1104,1080);arena.advance_calendar(10*36)
	arena.player.position=Vector2(876,1176);await shot("gate-breached")
	arena.player.position=Vector2(1104,1080)
	for actor in arena.raids.actors:actor.receive_hit(999,Vector2.ZERO,0)
	arena.advance_calendar(15*36)
	arena.player.position=Vector2(876,1250);await shot("second-batch")
	for actor in arena.raids.actors:actor.receive_hit(999,Vector2.ZERO,0)
	arena.advance_calendar(1);await shot("cleared")
	arena.free();paused=false;await process_frame
	await setup();arena.set_phase("field");start_first();arena.advance_calendar(25*36)
	arena.set_phase("home");arena.player.position=Vector2(900,650);arena.camera.zoom=Vector2(0.6,0.6);await shot("internal-assault")
	arena.free();paused=false;await process_frame;quit()
