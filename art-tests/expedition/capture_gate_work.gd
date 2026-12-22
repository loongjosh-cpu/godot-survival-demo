extends "res://expedition/verify_gate_work.gd"
func shot(id: String):
	arena._update_sprite();arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/gate-"+id+".png")
func verify():
	await setup();arena.camera.zoom=Vector2(1,1);fund();arena.gate_work.open();await shot("upgrade-menu")
	arena.gate_work.begin();arena.gate_work.advance_job(3.75);await shot("upgrade-progress")
	arena.gate_work.advance_job(3.75);await shot("reinforced")
	fund();arena.gate_work.begin();arena.gate_work.advance_job(15);await shot("armored")
	damage_gate(999);fund();arena.gate_work.open();await shot("rebuild-menu")
	arena.gate_work.begin();arena.gate_work.advance_job(5);arena.raids.begin_gate();arena.raids.advance_gate(1.5);await shot("rebuilt-wood")
	arena.free();paused=false;await process_frame;quit()
