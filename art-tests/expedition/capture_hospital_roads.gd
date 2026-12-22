extends SceneTree
## Normal camera, HUD/actors hidden for surface inspection; not a gameplay recording.
var arena
var label:="v2"
var views=[
	[Vector2(1200,2100),"entrance"],
	[Vector2(2940,1488),"ambulance"],
	[Vector2(2136,2280),"south"],
	[Vector2(360,2496),"southwest"],
	[Vector2(720,864),"service"],
	[Vector2(1320,384),"north"],
	[Vector2(3288,1800),"east"],
]
func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg=="v1":label="v1"
	call_deferred("capture")
func freeze():
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false);enemy.visible=false
func shot(id: String):
	arena._update_sprite();arena.player.reset_physics_interpolation();arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/hospital-road-"+label+"-"+id+".png")
func capture():
	arena=load("res://expedition/expedition_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;arena.ui.menu_open=false;arena.ui.sync_pause();arena.select_field_map("hospital");arena.deploy();freeze()
	arena.weather.force("clear",false)
	arena.ui.hide()
	for spec in views:
		arena.current_floor=9;arena.player.position=spec[0];arena.apply_floor();freeze()
		arena.hospital_art.update_visibility();await shot(spec[1])
	arena.player.position=Vector2(1728,1344);arena.apply_floor();freeze();arena.ui.hide()
	arena.camera.zoom=Vector2.ONE*.095;arena.room_visibility.visible=false;arena.hospital_art.set_review(true)
	await shot("overview")
	quit()
