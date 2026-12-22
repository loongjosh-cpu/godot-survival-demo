extends "res://expedition/verify_defense_finish.gd"
func shot(label: String):
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	arena.camera.global_position=Vector2(668,1130);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/defense-finish-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	make("acoustic_panel",Vector2(744,720));var id:=make("flamethrower",Vector2(600,1104));var fire=arena.fire_defense
	fire.set_direction(id,3);enemy(Vector2(680,1128));arena.player.position=Vector2(680,1200);prime(id);fire.advance(.8);arena.camera.zoom=Vector2(1.2,1.2);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	near(id);fire.open(id);await shot("menu");arena.ui.back();fire.end_battle();arena.home_durability.ledger.live=false;arena.raids.schedule.stage="peace"
	arena.ui.construction_category="防御";arena.ui.construction_selection="acoustic_panel";arena.construction.open_catalog();await shot("catalogue");arena.ui.back()
	arena.free();paused=false;await process_frame;quit()


