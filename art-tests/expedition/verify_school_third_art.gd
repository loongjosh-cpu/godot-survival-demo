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
	arena.third_floor_art.update_visibility()
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	var art=arena.third_floor_art
	var data: String=JSON.stringify(arena.Layout.DATA.data)
	var stock: Array=arena.containers.duplicate(true)
	place(3,Vector2(312,564))
	check(art.visible and not arena.sample_art.visible,"3F renderer replaces only its own floor")
	check(art.decorated.size()==2 and art.props.size()==4,"two existing bases, wall book end and static clock")
	for prop in art.props:
		check(prop.get_child_count()==0 and prop.offset==Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()),"bottom anchor and no new collision: "+str(prop.get_meta("kind")))
		if prop.has_meta("footprint"):
			var foot: Rect2=prop.get_meta("footprint")
			check(is_equal_approx(prop.position.y,foot.end.y) and prop.texture.get_width()==foot.size.x,"visual base retains existing bounds: "+str(prop.get_meta("kind")))
	var book_end=art.props[2];var clock=art.props[3]
	place(3,Vector2(480,504))
	check(book_end.self_modulate.a==1,"wall book end visible from real east corridor")
	check(not arena.clear_line(Vector2(480,504),Vector2(384,504)),"north library door remains closed LOS blocker")
	place(3,Vector2(480,648))
	check(not arena.clear_line(Vector2(480,648),Vector2(384,648)),"south library door remains closed LOS blocker")
	place(3,Vector2(312,564))
	check(clock.self_modulate.a==1,"static library clock visible from actual room")
	place(3,Vector2(768,768))
	check(book_end.self_modulate.a==0 and clock.self_modulate.a==0,"unobserved library props do not reveal hidden room")
	var before: Array=[]
	for prop in art.props:before.append(prop.self_modulate.a)
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(480,504);art._physics_process(1)
	var same:=true
	for i in range(before.size()):same=same and before[i]==art.props[i].self_modulate.a
	check(same,"menu guard freezes visual perception even on explicit update")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	for zone in [0,1,2,4,5,6,7,8]:
		place(zone,Vector2(144,360));check(not art.visible,"third floor props hidden in zone "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"presentation preserves geometry and all container state")
	check(arena.zombies.size()==71 and arena.containers.size()==22,"enemy and container population unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL THIRD ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
