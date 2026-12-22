extends SceneTree
var arena
var variant:="before"
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():variant=args[0]
	assert(variant in ["before","after"]);call_deferred("capture")
func shot(label: String,point: Vector2):
	arena.player.position=point;arena.apply_floor();arena.refresh_information()
	arena.wall_art._physics_process(1.0)
	arena.ground_art.update_visibility();arena._update_sprite();arena.room_visibility.tick()
	for actor in arena.zombies:actor.hide()
	arena.ui.show();arena.ui.status_hud.update_state(arena.presentation_state())
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	var path: String="res://evidence/school-wayfinding-"+variant+"-"+label+".png"
	assert(root.get_texture().get_image().save_png(path)==OK)
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for actor in arena.zombies:actor.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.current_floor=0
	arena.wall_art.set_physics_process(false)
	await shot("entry",Vector2(2520,3024))
	await shot("main-axis",Vector2(2448,2640))
	await shot("junction",Vector2(2448,2880))
	await shot("sports-road",Vector2(3336,1680))
	await shot("service-road",Vector2(1560,1944))
	await shot("workshop",Vector2(1116,2484))
	await shot("school-gate",Vector2(2496,1272))
	arena.ui.hide();arena.player.position=Vector2(2304,1584);arena.apply_floor()
	for actor in arena.zombies:actor.hide()
	for prop in arena.ground_art.props:prop.self_modulate.a=1.0;prop.material=null
	arena.ground_art.set_physics_process(false)
	arena.camera.zoom=Vector2(.08,.08);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await process_frame;await process_frame;await process_frame
	assert(root.get_texture().get_image().save_png("res://evidence/school-wayfinding-"+variant+"-overview.png")==OK)
	arena.free();await process_frame;print("WAYFINDING CAPTURE: ",variant," 7 normal-camera + 1 review overview");quit()
