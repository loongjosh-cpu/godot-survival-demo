extends SceneTree
const OUTPUT="res://evidence/school-annex-materials/"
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
	if baseline:
		for kind in ["canteen","loading","gym","vents"]:
			var texture: Texture2D=load("res://expedition/art/school/demo-campus-"+kind+".svg")
			check(texture.get_image().save_png(OUTPUT+"original-"+kind+".png")==OK,"export original "+kind)
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.weather.force("clear",false);arena.wall_art.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var inventory: Array=arena.containers.duplicate(true)
	await shot("canteen",Vector2(864,1188))
	await shot("loading",Vector2(1332,648))
	await shot("gym-west",Vector2(3420,864))
	await shot("gym-south",Vector2(3960,1404))
	await shot("canteen-edge",Vector2(300,1188))
	await shot("gym-windows",Vector2(3420,480))
	await shot("canteen-north",Vector2(540,180))
	if not baseline:
		for prop in arena.campus_art.props:
			var bounds: Rect2=prop.transform*prop.get_rect()
			check(arena.campus_art.buildings[int(prop.get_meta("building"))].encloses(bounds),"landmark remains within source building: "+str(prop.get_meta("kind")))
			var kind: String=str(prop.get_meta("kind"))
			if kind in ["campus-gym","campus-loading"]:
				var local_frame:=Rect2(6,60,36,72) if kind=="campus-gym" else Rect2(78,60,36,72)
				var expected:=Rect2(3462,828,36,72) if kind=="campus-gym" else Rect2(1254,612,36,72)
				var frame: Rect2=prop.transform*Rect2(local_frame.position*3+prop.offset,local_frame.size*3)
				check(frame.is_equal_approx(expected),"new door frame aligns original portal facade: "+kind)
		for i in range(arena.portals.size()):
			var entry: Dictionary=arena.portals[i]
			if entry.floor!=0 or entry.to not in [5,6]:continue
			arena.current_floor=0;arena.player.position=entry.position;arena.apply_floor()
			check(arena.transition_portal(i) and arena.current_floor==entry.to,"real entry "+str(entry.name))
			var nearest:=-1;var distance:=INF
			for j in range(arena.portals.size()):
				var back: Dictionary=arena.portals[j]
				if back.floor!=arena.current_floor or back.to!=0:continue
				var d: float=arena.player.position.distance_to(back.position)
				if d<distance:nearest=j;distance=d
			check(nearest>=0 and distance<=30,"arrival remains near matching return")
			if nearest>=0:
				arena.player.position=arena.portals[nearest].position
				check(arena.transition_portal(nearest) and arena.current_floor==0,"real return "+str(entry.name))
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.containers==inventory,"source geometry patrols and inventories conserved")
	check(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"counts and save restriction preserved")
	var file:=FileAccess.open(OUTPUT+("before" if baseline else "after")+"-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"baseline":baseline},"  "));file.close()
	arena.free();await process_frame
	print("ANNEX MATERIALS: ",checks," checks; failed=",failures);quit(1 if failures else 0)
