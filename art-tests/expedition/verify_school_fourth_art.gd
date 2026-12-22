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
	arena.fourth_floor_art.update_visibility()
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	var art=arena.fourth_floor_art
	var data: String=JSON.stringify(arena.Layout.DATA.data)
	var stock: Array=arena.containers.duplicate(true)
	place(4,Vector2(768,936))
	check(art.visible and not arena.sample_art.visible,"4F renderer replaces only its own floor")
	check(art.decorated.size()==2 and art.props.size()==8,"two existing bases, four portraits, history panel and archive sign")
	for prop in art.props:
		check(prop.get_child_count()==0 and prop.offset==Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()),"bottom anchor and no new collision: "+str(prop.get_meta("kind")))
		if prop.has_meta("footprint"):
			var foot: Rect2=prop.get_meta("footprint")
			check(is_equal_approx(prop.position.y,foot.end.y) and prop.texture.get_width()==foot.size.x,"visual base retains existing bounds: "+str(prop.get_meta("kind")))
	var sign=art.props[-1];var history=art.props[-2]
	place(4,Vector2(1248,336))
	check(sign.self_modulate.a==1,"archive folder sign visible from real corridor")
	check(not arena.clear_line(Vector2(1248,336),Vector2(1248,216)),"archive door retains closed LOS blocker")
	place(4,Vector2(768,960))
	check(history.self_modulate.a==1,"history panel visible from actual gallery floor")
	place(4,Vector2(696,888))
	check(art.props[2].self_modulate.a==1 and art.props[3].self_modulate.a==1,"west portraits visible from gallery")
	place(4,Vector2(864,888))
	check(art.props[4].self_modulate.a==1 and art.props[5].self_modulate.a==1,"east portraits visible from gallery")
	place(4,Vector2(768,768))
	check(history.self_modulate.a==0 and art.props[3].self_modulate.a==0,"gallery exhibits hidden behind closed north wall and door")
	var doors_clear:=true
	for prop in art.props:
		if not str(prop.get_meta("kind")).begins_with("portrait-"):continue
		var bounds:=Rect2(prop.position+prop.offset,prop.texture.get_size())
		doors_clear=doors_clear and not bounds.intersects(Rect2(732,762,72,72))
	check(doors_clear,"wall portraits leave the existing north gallery door opening clear")
	var before: Array=[]
	for prop in art.props:before.append(prop.self_modulate.a)
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(1248,336);art._physics_process(1)
	var same:=true
	for i in range(before.size()):same=same and before[i]==art.props[i].self_modulate.a
	check(same,"menu guard freezes visual perception even on explicit update")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	for zone in [0,1,2,3,5,6,7,8]:
		place(zone,Vector2(144,360));check(not art.visible,"fourth floor props hidden in zone "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"presentation preserves geometry and all container state")
	check(arena.zombies.size()==71 and arena.containers.size()==22,"enemy and container population unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL FOURTH ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
