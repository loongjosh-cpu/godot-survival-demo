extends "res://expedition/capture_home_raid.gd"
func shot(id: String):
	arena._update_sprite();arena.combat_feedback.tick(0);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation();arena.raids.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/raid-"+id+".png")
func verify():
	await setup();var battery:=make("small_battery",Vector2(600,1080));arena.power.charge=500
	arena.raids.gate_open=true;arena.raids.apply_gate()
	var turret:=make("automatic_turret",Vector2(936,1296))
	arena.raids.gate_open=false;arena.raids.apply_gate();arena.player.position=Vector2(876,1200)
	arena.camera.zoom=Vector2(0.8,0.8);start_first()
	arena.raids.actors[0].position=Vector2(960,1392);arena.raids.actors[1].position=Vector2(1008,1440)
	arena.advance_calendar(1.2);arena.player.position=Vector2(876,1296);await shot("turret-exterior")
	arena.player.position=Vector2(876,1296);arena.attack_weapon=arena.WEAPONS[1].duplicate();arena.attack_direction=Vector2.RIGHT;arena.attack_time=float(arena.attack_weapon.wind)+0.08
	arena._update_sprite();arena.combat_feedback.tick(0);await shot("home-club-animation")
	arena.attack_time=-1;arena.combat_feedback.tick(0)
	arena.raids.cleanup();arena.home_durability.ledger.live=false;arena.raids.schedule.stage="warning"
	arena.ui.construction_category="防御";arena.construction.open_catalog();await shot("turret-catalogue")
	arena.free();paused=false;await process_frame;quit()
