extends SceneTree
const OUTPUT="res://evidence/school-garden-materials/"
var arena
var checks:=0
var failures:=0
var baseline:=false
func _initialize():call_deferred("capture")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func shot(label: String,point: Vector2):
	arena.current_floor=0;arena.player.position=point;arena.apply_floor()
	arena.ground_art.update_visibility();arena.wall_art._physics_process(1);arena.refresh_information();arena.room_visibility.tick();arena._update_sprite()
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
	await shot("planter-south",Vector2(1944,1692))
	await shot("planter-north",Vector2(1944,1476))
	await shot("planter-west",Vector2(1764,1584))
	await shot("planter-east",Vector2(2124,1584))
	await shot("planter-ne",Vector2(3132,1584))
	await shot("planter-sw",Vector2(1944,2340))
	await shot("planter-se",Vector2(2952,2340))
	await shot("shelter-east",Vector2(1416,2124))
	await shot("shelter-west",Vector2(1104,2124))
	await shot("shelter-north",Vector2(1260,1872))
	await shot("shelter-south",Vector2(1260,2376))
	if not baseline:
		check(arena.ground_art.props.size()==5,"same five original props")
		for i in range(5):
			var prop=arena.ground_art.props[i]
			check(prop.get_meta("footprint")==arena.Layout.furniture(0)[i].rect and prop.get_child_count()==0,"footprint and no new child/collision: "+str(i))
			check(prop.material==arena.ground_art.visibility_material,"same pixel visibility material: "+str(i))
		check(arena.ground_art.planter_textures.size()==4 and arena.ground_art.planter_textures[0].get_size()==Vector2(864,492),"four planter variants retain 3 source pixels per world pixel")
		check(arena.ground_art.shelter_texture.get_size()==Vector2(648,1176),"shelter retains original world canvas at 3x density")
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.containers==inventory,"all geometry patrols and inventories unchanged")
	check(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"counts and save restriction preserved")
	var f:=FileAccess.open(OUTPUT+("before" if baseline else "after")+"-validation.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failed":failures,"baseline":baseline},"  "));f.close()
	arena.free();await process_frame
	print("GARDEN MATERIALS: ",checks," checks; failed=",failures);quit(1 if failures else 0)
