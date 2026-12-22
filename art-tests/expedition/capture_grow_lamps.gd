extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena._update_sprite();arena.publish_presentation();arena.power._process(0);await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/grow-lamps-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var small:=make("large_planter",Vector2(600,1104));var strong:=make("large_planter",Vector2(744,1104));make("small_battery",Vector2(888,1104))
	arena.power.mount(small,"small");arena.power.mount(strong,"strong");arena.power.charge=1000
	near(small);arena.camera.zoom=Vector2(2,2);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.world_time=20*3600
	arena.power.toggle(small);arena.power.toggle(strong);await shot("world")
	arena.ui.selected_lamp_kind="small";arena.homestead.open(small);await shot("planter");arena.ui.back()
	arena.ui.selected_lamp_kind="strong";arena.homestead.open(small);await shot("replace");arena.ui.back()
	arena.power.open(small);await shot("power")
	arena.free();paused=false;await process_frame;quit()
