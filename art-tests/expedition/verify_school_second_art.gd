extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(value: bool,title: String):
	checks+=1
	if not value:failures+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)
func place(zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.second_floor_art.update_visibility()
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	var art=arena.second_floor_art
	var data: String=JSON.stringify(arena.Layout.DATA.data)
	var stock: Array=arena.containers.duplicate(true)
	place(2,Vector2(792,600))
	check(art.visible and not arena.sample_art.visible,"2F renderer replaces only its own floor")
	check(art.decorated.size()==7 and art.props.size()==9,"seven existing bases and two nonblocking signs")
	for prop in art.props:
		check(prop.get_child_count()==0 and prop.offset==Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()),"bottom anchor and no new collision: "+str(prop.get_meta("kind")))
		if prop.has_meta("footprint"):
			var foot: Rect2=prop.get_meta("footprint")
			check(is_equal_approx(prop.position.y,foot.end.y) and prop.texture.get_width()==foot.size.x,"visual base retains existing bounds: "+str(prop.get_meta("kind")))
	var pc_sign=art.props[-2];var lab_sign=art.props[-1]
	place(2,Vector2(384,336))
	check(pc_sign.self_modulate.a==1,"computer sign visible on actual corridor approach")
	place(2,Vector2(1248,336))
	check(lab_sign.self_modulate.a==1,"laboratory sign visible on actual corridor approach")
	place(2,Vector2(792,600))
	check(pc_sign.self_modulate.a==0 and lab_sign.self_modulate.a==0,"closed walls hide both corridor signs from reading room")
	check(not arena.clear_line(Vector2(1248,336),Vector2(1248,216)),"laboratory closed door retains LOS blocker")
	var before: Array=[]
	for prop in art.props:before.append(prop.self_modulate.a)
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(384,336);art._physics_process(1)
	var same:=true
	for i in range(before.size()):same=same and before[i]==art.props[i].self_modulate.a
	check(same,"menu guard freezes visual perception even on explicit update")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	for zone in [0,1,3,4,5,6,7,8]:
		place(zone,Vector2(144,360));check(not art.visible,"second floor props hidden in zone "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"presentation preserves geometry and all container state")
	check(arena.zombies.size()==71 and arena.containers.size()==22,"enemy and container population unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL SECOND ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
