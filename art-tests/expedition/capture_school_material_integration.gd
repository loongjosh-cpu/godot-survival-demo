extends SceneTree
const OUTPUT="res://evidence/school-material-integration/"
var arena
var failures:=0
var checks:=0
var baseline:=false
func _initialize():call_deferred("capture")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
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
	var geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var inventory: Array=arena.containers.duplicate(true)
	await shot("entrance",Vector2(2496,1224))
	await shot("service",Vector2(1560,1944))
	await shot("plaza",Vector2(2448,2640))
	await shot("sports",Vector2(3336,1680))
	await shot("south",Vector2(2520,3024))
	await shot("west-end",Vector2(1800,1224))
	if not baseline:
		await shot("court",Vector2(3960,2196))
		await shot("northwest",Vector2(168,168))
		await shot("northeast",Vector2(4440,168))
		await shot("southwest",Vector2(168,3000))
		await shot("southeast",Vector2(4440,3000))
		check(arena.ground_art.get_script().resource_path=="res://expedition/school_demo_material_ground.gd","default scene uses project terrain renderer")
		check(arena.campus_art.get_script().resource_path=="res://expedition/school_demo_material_campus.gd","default scene uses project facade renderer")
		for texture in arena.ground_art.samples.values():check(texture.resource_path.begins_with("res://"),"terrain texture is project-local")
		for prop in arena.campus_art.props:
			if prop.get_meta("kind")=="campus-clock":
				check(prop.texture.resource_path.begins_with("res://") and prop.texture.get_size()*prop.scale==Vector2(240,96),"entrance is local with original world size")
		for i in range(arena.portals.size()):
			var entry: Dictionary=arena.portals[i]
			if entry.floor==0 and entry.to==1:
				arena.player.position=entry.position
				check(arena.transition_portal(i) and arena.current_floor==1,"actual building entry still works")
				break
		for i in range(arena.portals.size()):
			var entry: Dictionary=arena.portals[i]
			if entry.floor==1 and entry.to==0:
				arena.player.position=entry.position
				check(arena.transition_portal(i) and arena.current_floor==0,"actual building return still works")
				break
		for zone in range(1,9):
			arena.current_floor=zone;arena.apply_floor()
			check(not arena.ground_art.visible and not arena.campus_art.visible,"indoor isolation "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.containers==inventory,"source geometry patrols and inventory unchanged")
	check(arena.containers.size()==22 and arena.zombies.size()==71 and not arena.persistence_enabled,"entity counts and disabled save preserved")
	var file:=FileAccess.open(OUTPUT+("before" if baseline else "after")+"-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"baseline":baseline,"default_scene_changed":not baseline},"  "));file.close()
	arena.free();await process_frame
	print("MATERIAL INTEGRATION: ",checks," checks; failed=",failures);quit(1 if failures else 0)
