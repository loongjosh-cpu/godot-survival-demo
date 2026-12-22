extends "res://expedition/verify_garage.gd"
func shot(label: String):
	close_notice();arena.camera.global_position=Vector2(1104,495);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/garage-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false;near("garage");arena.camera.zoom=Vector2(1.2,1.2);await shot("damaged")
	supply("repair");arena.garage.begin_recipe("repair");complete();await shot("repaired")
	make("large_battery",Vector2(720,1104));arena.power.charge=1000;supply("gas_car");arena.garage.begin_recipe("gas_car");complete();supply("bicycle");arena.garage.begin_recipe("bicycle");complete()
	near("garage");arena.garage.selection="gas_car";arena.garage.open();await shot("menu");arena.ui.back()
	supply("trunk1");arena.garage.begin_recipe("trunk1","gas_car");arena.garage.advance_job(3);await shot("working");arena.garage.open();await shot("job");arena.ui.back();arena.garage.cancel()
	arena.garage.choose("bicycle");arena.player.position=arena.home_site.ARRIVAL;arena.ui.page="departure";arena.ui.menu_open=true;arena.ui.rebuild();await shot("departure");arena.ui.back()
	arena.free();paused=false;await process_frame;quit()
