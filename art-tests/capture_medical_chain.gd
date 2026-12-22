extends "res://expedition/verify_home_raid.gd"
func shot(id: String):
	arena._update_sprite();arena.publish_presentation()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/medical-chain-"+id+".png")
func verify():
	await setup();make("small_battery",Vector2(1152,1200))
	var med:=make("medical_table",Vector2(600,1200));var still:=make("distiller",Vector2(720,1200));var nursery:=make("nursery",Vector2(1008,1200))
	arena.power.charge=1500;arena.world_time=12*3600
	var plant=arena.home_site.stations[nursery].plants[0];plant.sow(arena.homestead.crop("herb"));plant.growth=plant.target()
	arena.player.position=Vector2(816,1296);arena.camera.zoom=Vector2(.85,.85);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	near(med);var medical=arena.homestead.facilities[med];medical.open();await shot("medical-panel");medical.close()
	near(still);var distiller=arena.homestead.facilities[still];distiller.open();await shot("distiller-panel");distiller.close()
	arena.construction.open_catalog();arena.ui.construction_category="加工";arena.ui.construction_selection="medical_table";arena.ui.rebuild();await shot("catalogue");arena.ui.back()
	near(med);medical.choice=0;medical.batch_count=1
	for id in medical.RECIPES[0].inputs:arena.bag.add(id,int(medical.RECIPES[0].inputs[id]))
	medical.approve();medical.order.advance(3,arena.survival,arena.advance_calendar);await shot("work-progress")
	arena.free();paused=false;quit()
