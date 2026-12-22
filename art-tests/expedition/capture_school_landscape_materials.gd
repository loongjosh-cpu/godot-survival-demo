extends SceneTree
const OUTPUT="res://evidence/school-landscape-materials/"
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
	await shot("school-north",Vector2(2496,108))
	await shot("canteen-north",Vector2(540,180))
	await shot("gym-north",Vector2(3960,180))
	await shot("workshop-west",Vector2(324,2100))
	await shot("grass-field",Vector2(3000,2400))
	await shot("service-road",Vector2(1560,1944))
	await shot("south-gate",Vector2(2520,3024))
	await shot("school-entry",Vector2(2496,1224))
	if not baseline:
		check(arena.ground_art.samples["grass"].get_size()==Vector2(2048,2048),"larger grass atlas uses actual 2048 source pixels")
		check(is_equal_approx(arena.ground_art.GRASS_PERIOD,768),"grass density remains 2048/768 texels per world unit")
		check(arena.campus_art.roof_flat.resource_path.begins_with("res://") and arena.campus_art.roof_metal.resource_path.begins_with("res://"),"roof textures are project resources")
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
	print("LANDSCAPE MATERIALS: ",checks," checks; failed=",failures);quit(1 if failures else 0)
