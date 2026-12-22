extends "res://expedition/verify_home_raid.gd"
func shot(name: String):
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/defense-expansion-"+name+".png")
func verify():
	await setup();var raid=arena.raids;raid.gate_open=true;raid.apply_gate()
	make("small_battery",Vector2(1104,1080));arena.power.charge=1000
	var turret:=make("automatic_turret",Vector2(744,1488));var gun:=make("railgun",Vector2(960,1488))
	for point in [Vector2(768,1584),Vector2(816,1584),Vector2(864,1584),Vector2(912,1584),Vector2(960,1584),Vector2(1008,1584)]:make("barbed_wire",point)
	arena.player.position=Vector2(876,1512);arena.camera.zoom=Vector2(.75,.75);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await shot("world")
	arena.construction.open_catalog();arena.ui.construction_category="防御";arena.ui.construction_selection="railgun";arena.ui.rebuild();await shot("railgun-menu")
	arena.ui.construction_selection="barbed_wire";arena.ui.rebuild();await shot("wire-menu")
	arena.ui.back();raid.gate_open=false;raid.apply_gate();start_first()
	raid.actors[0].position=Vector2(792,1656);raid.actors[1].position=Vector2(996,1656)
	raid.prepare_turrets();arena.power.dispatch(arena.world_time);raid.advance_turrets(.01)
	await shot("firing")
	arena.free();paused=false;await process_frame;quit()
