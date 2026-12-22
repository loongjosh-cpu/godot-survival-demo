extends "res://expedition/verify_large_hunting.gd"
func shot(label: String):
	arena.camera.force_update_scroll();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/large-hunting-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false;arena.raids.gate_open=true;arena.raids.apply_gate();arena.hunting.random_value=supply_roll
	var trap: String=make("large_hunting_trap",Vector2(600,1464));var butcher: String=make("butcher_table",Vector2(744,1104))
	near(trap);arena.camera.zoom=Vector2(.55,.55);arena.camera.global_position=Vector2(840,1428);arena.camera.reset_smoothing();await shot("empty")
	arena.construction.choose("large_hunting_trap");arena.construction.set_process(false);arena.construction.preview=Vector2(648,1464);arena.construction.preview_valid=arena.construction.placement_issue(arena.construction.spec("large_hunting_trap"),Vector2(648,1464))=="";arena.construction.queue_redraw();await shot("placement");arena.construction.placing="";arena.construction.set_process(true)
	capture(trap,.99);near(trap);arena.camera.zoom=Vector2(1.25,1.25);arena.camera.global_position=arena.home_site.stations[trap].position+Vector2(48,-12);arena.camera.reset_smoothing();await shot("ready");arena.hunting.open(trap);await shot("inspect");arena.ui.back();clear_ui()
	arena.survival.calendar=arena.world_time;arena.survival.resolve_time();restore_body();arena.bag.entries.clear();arena.hunting.collect(trap);arena.ui.toggle_character();await shot("inventory");arena.ui.back();clear_ui()
	near(butcher);arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();var panel=arena.homestead.facilities[butcher];panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="HUNT-013")[0]);await shot("butcher")
	arena.free();paused=false;await process_frame;quit()
