extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(value: bool,title: String):
	checks+=1
	if not value:failures+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)
func set_place(zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.wall_art._physics_process(.18);arena.sample_art.update_visibility()
func faded() -> Array:
	var result: Array=[]
	for piece in arena.wall_art.pieces.get(arena.current_floor,[]):
		if piece.modulate.a<.99:result.append(piece)
	return result
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.field_pursuit.set_physics_process(false);arena.deploy()
	for enemy in arena.zombies:enemy.set_physics_process(false)
	var geometry: String=JSON.stringify(arena.Layout.DATA.data);var stock: Array=arena.containers.duplicate(true)
	set_place(1,Vector2(816,700))
	check(arena.wall_art.visible and arena.sample_art.visible,"sample and wall renderer activate on 1F")
	check(arena.sample_art.props.size()==6,"four old-scale beds, four-leaf planter and medical sign reuse existing footprint")
	var current: Array=faded()
	check(not current.is_empty(),"room foreground segments fade when inside atrium")
	var correct:=true
	for piece in current:correct=correct and is_equal_approx(piece.modulate.a,.25) and piece.get_meta("owners").has(arena.wall_art.inside)
	check(correct,"faded segments belong to current room and reach approved 25 percent")
	var before: Array=[]
	for piece in arena.wall_art.pieces[1]:before.append(piece.modulate.a)
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(1050,744);arena.wall_art._physics_process(1.0)
	var same:=true
	for i in range(before.size()):same=same and arena.wall_art.pieces[1][i].modulate.a==before[i]
	check(same,"inventory pauses fading even for explicit update calls")
	arena.ui.menu_open=false;arena.ui.sync_pause();set_place(1,Vector2(1050,744))
	check(faded().is_empty(),"leaving room restores opaque foreground")
	set_place(1,Vector2(1320,700))
	check(not faded().is_empty(),"medical room has its own foreground fade")
	check(not arena.clear_line(Vector2(1104,600),Vector2(1320,600)),"transparent wall still blocks physical attack and detection ray")
	check(not arena.can_observe(Vector2(1104,600)),"room fade does not reveal the far side of closed wall")
	set_place(1,Vector2(1104,528))
	var sign
	for prop in arena.sample_art.props:
		if prop.get_meta("kind")=="medical_sign":sign=prop
	check(sign!=null and sign.self_modulate.a==1,"medical sign is visible from real corridor approach without map label")
	set_place(1,Vector2(960,480))
	check(sign.self_modulate.a==0,"landmark does not leak through an intervening wall")
	set_place(1,Vector2(840,672))
	var planter
	for prop in arena.sample_art.props:
		if prop.get_meta("kind")=="planter":planter=prop
	check(planter.texture.get_size()==Vector2(192,152) and planter.get_meta("footprint").size==Vector2(192,120),"planter canvas and existing collision footprint keep specified scale")
	check(planter.offset==Vector2(-96,-152) and planter.self_modulate.a==1,"planter keeps bottom-center anchor and real visibility")
	var index: int=arena.sample_art.medical_index;var prop: Sprite2D=arena.container_sprites[index]
	var body_position: Vector2=prop.position;var scale_before: Vector2=prop.scale
	arena.containers[index].unlocked=true;arena.containers[index].progress=arena.containers[index].duration
	set_place(1,arena.container_position(index)+Vector2(0,18));arena.ui.menu_open=true;arena.ui.loot_container=index;arena.ui.sync_pause();arena.update_props()
	check(prop.texture.resource_path.contains("medical-open") and prop.position==body_position,"real medical container uses open art without jumping its base")
	check(prop.scale==scale_before,"medical open and closed states share one scale")
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
	arena.containers[index].progress=0.0;arena.containers[index].unlocked=false
	# Every generated piece is only a rendering subdivision of an existing wall.
	for zone in range(1,9):
		set_place(zone,Vector2(144,360))
		var contained:=true;var sources: Array=arena.Layout.architectural_walls(zone)
		for piece in arena.wall_art.pieces[zone]:
			var footprint: Rect2=piece.get_meta("footprint");var found:=false
			for source in sources:
				if source.grow(.01).encloses(footprint):found=true;break
			contained=contained and found
		check(contained,"visual wall pieces retain source geometric intervals zone "+str(zone))
	check(not arena.sample_art.visible,"sample assets do not leak onto other floors")
	set_place(0,Vector2(2496,1272))
	check(not arena.wall_art.visible and not arena.sample_art.visible,"campus does not inherit indoor foreground faces")
	check(JSON.stringify(arena.Layout.DATA.data)==geometry,"rendering and fading never rewrite navigation geometry")
	# Test changed only UI search flags, not any physical inventory contents.
	var old: Array=stock
	var quantities:=true
	for i in range(arena.containers.size()):quantities=quantities and arena.containers[i].loot==old[i].loot
	check(quantities,"sample does not add or remove any resources")
	arena.free();paused=false;await process_frame
	print("SCHOOL SAMPLE ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
