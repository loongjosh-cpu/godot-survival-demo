extends SceneTree
const OUTPUT="res://evidence/school-boundary-materials/"
var arena
var baseline:=false
var checks:=0
var failures:=0
func _initialize():call_deferred("capture")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func shot(label: String,point: Vector2):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	arena.wall_art._physics_process(1.0);arena.refresh_information();arena.room_visibility.tick();arena._update_sprite()
	for enemy in arena.zombies:enemy.hide()
	arena.ui.status_hud.update_state(arena.presentation_state())
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	check(root.get_texture().get_image().save_png(OUTPUT+("before-" if baseline else "after-")+label+".png")==OK,"saved "+label)
func capture():
	baseline=OS.get_cmdline_user_args().has("--before")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.weather.force("clear",false);arena.wall_art.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data);var inventory: Array=arena.containers.duplicate(true)
	await shot("court-west",Vector2(3414,2136))
	await shot("court-east",Vector2(4500,2136))
	await shot("court-north",Vector2(3960,1752))
	await shot("court-opening",Vector2(3996,2640))
	await shot("court-corner",Vector2(3516,2532))
	await shot("fractional-road",Vector2(3312,1452))
	await shot("workshop-dogleg",Vector2(1116,2508))
	await shot("guard-entry",Vector2(984,2664))
	await shot("main-junction",Vector2(2160,1560))
	if not baseline:
		var art=arena.ground_art
		var exposed:=true
		var on_road:=true
		for edge in art.curb_edges:
			# Independent dense probe of every emitted span, including fractional end points.
			var steps: int=ceili(edge.a.distance_to(edge.b)*2)
			for i in range(steps):
				var point: Vector2=edge.a.lerp(edge.b,(i+.5)/steps)
				exposed=exposed and not art.paved(point+edge.outward*.05)
				on_road=on_road and art.paved(point-edge.outward*.05)
		check(exposed,"no curb spans cross another road or entrance")
		check(on_road,"all curb spans follow the existing paving boundary")
		check(art.boundary_textures.size()==3,"three boundary textures are project resources")
		check(arena.campus_art.buildings.size()==5 and arena.campus_art.props.size()==7 and arena.ground_art.props.size()==5,"original architectural and prop counts retained")
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.containers==inventory,"source geometry patrols and inventory conserved")
	check(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"entity counts and disabled save retained")
	# An explicit review-only view, never assigned to the gameplay camera settings.
	root.size=Vector2i(1920,1080);await process_frame;await process_frame
	arena.player.position=Vector2(2304,1584);arena.apply_floor();arena.ui.hide()
	arena.ground_art.set_physics_process(false)
	for prop in arena.ground_art.props:prop.self_modulate.a=1.0;prop.material=null
	arena.camera.zoom=Vector2(.08,.08);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	arena._update_sprite();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	var overview:=root.get_texture().get_image()
	var bounds: Rect2=arena.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[0]))
	# Canvas coordinates exclude the window stretch; convert to actual captured pixels.
	var pixel_scale: Vector2=Vector2(overview.get_size())/arena.get_viewport_rect().size
	bounds=Rect2(bounds.position*pixel_scale,bounds.size*pixel_scale)
	var crop:=Rect2i(bounds).intersection(Rect2i(Vector2i.ZERO,overview.get_size()))
	check(crop.size.x>=1400 and crop.size.y>=1000,"overview captures the full campus at review resolution")
	check(overview.get_region(crop).save_png(OUTPUT+("before-" if baseline else "after-")+"overview.png")==OK,"saved actual campus review overview")
	var file:=FileAccess.open(OUTPUT+("before" if baseline else "after")+"-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"baseline":baseline,"overview_review_zoom":.08,"gameplay_camera_changed":false},"  "));file.close()
	arena.free();await process_frame
	print("BOUNDARY MATERIALS: ",checks," checks; failed=",failures);quit(1 if failures else 0)
