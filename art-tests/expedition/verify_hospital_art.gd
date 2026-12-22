extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func freeze():
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	for e in arena.zombies:e.set_physics_process(false)
func image_for(view: SubViewport) -> Image:
	for i in range(3):await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()
func verify():
	arena=load("res://expedition/expedition_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;freeze();arena.ui.menu_open=false;arena.ui.sync_pause()
	arena.select_field_map("hospital");arena.deploy();freeze()
	var art=arena.hospital_art
	check(art!=null and art.grounds.size()==3,"three hospital-only presentation layers exist")
	if art==null:quit(1);return
	var count:=0
	for zone in range(9,12):
		var layer: TileMapLayer=art.grounds[zone]
		check(not layer.collision_enabled and not layer.navigation_enabled,"art tiles add no collision or navigation on floor "+str(zone))
		check(layer.get_used_cells().size()>100,"floor terrain populated from approved surfaces "+str(zone))
		for item in arena.Layout.furniture(zone):
			var found:=false
			for prop in art.props:
				if prop.get_meta("floor")==zone and prop.get_meta("footprint")==item.rect:found=true;break
			if found:count+=1
	check(count==101,"all 101 original furniture footprints have art")
	check(art.props.size()==102,"only the approved entrance awning adds a decorative node")
	var polished_kinds: Array=[]
	for item in art.props:
		if art.is_ward_polish(item):polished_kinds.append(item.get_meta("kind"))
	check(polished_kinds.size()==3 and "病床202A" in polished_kinds and "病床202B" in polished_kinds,"material refinement is limited to two original 202 beds and its bag")
	check(art.container_props.size()==38,"all 38 hospital containers are associated with their actual furniture")
	var hidden:=0
	for i in range(22,60):
		if arena.container_sprites[i].texture==arena.container_appearance.proxy_texture:hidden+=1
	check(hidden==38,"all hospital interaction proxies retain floor activation with transparent drawing")
	var road: TileMapLayer=art.grounds[9].get_node("HospitalRoadDisplay")
	check(not road.collision_enabled and not road.navigation_enabled and road.global_scale==Vector2.ONE*.5,"dual-grid road is a half-cell-offset visual layer only")
	check(road.tile_set.get_source(0).get_tiles_count()==1024,"road atlas uses sixteen connection masks with sixty-four continuous phases")
	check(not road.paving_layer.collision_enabled and not road.paving_layer.navigation_enabled,"entrance paving remains a visual layer")
	check(road.get_cell_atlas_coords(Vector2i(50,90)).x==15,"road and entrance paving join without a curb across the threshold")
	check(not road.overlay_layer.is_processing() and not road.overlay_layer.is_physics_processing(),"surface wear has no timer, interaction or physics processing")
	arena.current_floor=9;arena.player.position=Vector2(1176,2000);arena.apply_floor();freeze()
	var entrance
	for door in arena.doors.entries:
		if door.floor==9 and door.room.kind=="lobby" and door.side=="S":entrance=door;break
	entrance.open=false;arena.apply_floor();freeze()
	check(not arena.can_observe(Vector2(1176,1930)),"new opaque entrance glass retains closed-door information blocking")
	entrance.open=true;arena.apply_floor();freeze()
	check(arena.can_observe(Vector2(1176,1930)),"opening the same entrance restores real information through the doorway")
	var lab_index:=-1
	for i in range(arena.containers.size()):
		if arena.containers[i].floor==9 and arena.Layout.rect(arena.containers[i].source_rect)==Rect2(1128,552,48,144):lab_index=i;break
	arena.player.position=Vector2(1224,744)
	for door in arena.doors.entries:
		if door.floor==9:door.open=false
	arena.apply_floor();freeze()
	check(lab_index>=0 and arena.container_hit(lab_index,Vector2(1170,680)),"visible end of the new long laboratory bench selects its original inventory")
	arena.player.position=Vector2(1224,840);arena.apply_floor();freeze()
	check(not arena.container_hit(lab_index,Vector2(1170,680)),"closed laboratory boundary prevents selecting the new bench from the public hall")
	var snapshot:=JSON.stringify(arena.containers)
	for zone in [10,11,9]:arena.current_floor=zone;arena.apply_floor();freeze()
	check(JSON.stringify(arena.containers)==snapshot,"art refresh and floor changes do not generate or alter inventories")
	check(arena.zombies.size()==143 and arena.doors.entries.size()>52,"populations and shared door controllers remain intact")
	var all_static:=true
	for prop in art.props:
		if prop is CollisionObject2D or prop.find_children("*","CollisionObject2D",true,false).size()>0:all_static=false
	check(all_static,"furniture presentation has no second set of physics bodies")
	arena.current_floor=9;arena.player.position=Vector2(720,1320);arena.apply_floor();freeze()
	check(arena.container_hit(22,Vector2(672,1308)),"clicking the visible long cabinet selects its original interaction point")
	arena.current_floor=10;arena.player.position=Vector2(1896,520);arena.apply_floor();freeze()
	check(not road.is_visible_in_tree(),"road display is isolated to the outdoor hospital floor")
	check(not arena.can_observe(Vector2(1896,420)),"closed ward door blocks information at the new bag art")
	check(not arena.container_hit(48,Vector2(1896,420)),"expanded furniture hit area cannot select hidden container pixels")
	for door in arena.doors.entries:
		if door.floor==10 and door.rect.grow(2).has_point(Vector2(1896,480)):door.open=true
	arena.apply_floor();freeze();art.update_visibility()
	check(arena.can_observe(Vector2(1896,420)),"opening the real ward door restores observation")
	check(arena.container_hit(48,Vector2(1896,420)),"visible bag body remains clickable after opening the real door")
	check(art.visibility_material.get_shader_parameter("blocker_count")==arena.room_visibility.blockers.size(),"prop shader follows actual walls and current closed doors")
	var prop=art.container_props[48] # H27, after the school's 22 and H01..H26.
	var before: float=prop.modulate.a
	paused=true
	for i in range(3):await process_frame
	check(prop.modulate.a==before,"backpack-style pause freezes furniture fade")
	paused=false
	arena.current_floor=1;arena.apply_floor();freeze()
	check(not art.visible and not art.grounds[9].visible,"hospital art disappears when returning to school")
	arena.current_floor=10;arena.apply_floor();freeze()
	var view:=SubViewport.new();view.size=Vector2i(64,64);view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(view)
	var rect:=ColorRect.new();rect.size=Vector2(64,64);rect.color=Color("77aa88");view.add_child(rect)
	var material: ShaderMaterial=art.visibility_material.duplicate();rect.material=material
	var blocks:=PackedVector4Array();blocks.resize(128);blocks[0]=Vector4(28,0,32,64)
	material.set_shader_parameter("observer",Vector2(8,32));material.set_shader_parameter("sight_radius",240.0)
	material.set_shader_parameter("blockers",blocks);material.set_shader_parameter("blocker_count",1)
	var image: Image=await image_for(view)
	check(image.get_pixel(52,32).a<.05 and image.get_pixel(12,32).a>.9,"GPU clips far pixels while keeping the near portion of one large prop")
	material.set_shader_parameter("blocker_count",0);image=await image_for(view)
	check(image.get_pixel(52,32).a>.9,"GPU restores pixels when the door-sized obstruction is removed")
	material.set_shader_parameter("sight_radius",20.0);image=await image_for(view)
	check(image.get_pixel(52,32).a<.05,"GPU distance clipping remains active independently of wall clipping")
	rect.hide()
	var proxy:=Sprite2D.new();proxy.texture=arena.container_appearance.proxy_texture
	proxy.position=Vector2(32,32);view.add_child(proxy)
	load("res://expedition/prop_grounding.gd").contact(proxy,24)
	image=await image_for(view)
	check(image.get_pixel(32,33).a>.05,"GPU retains contact shadows for ordinary transparent sprites")
	proxy.set_meta("suppress_contact_shadow",true);proxy.queue_redraw();image=await image_for(view)
	check(image.get_pixel(32,33).a<.01,"GPU removes the hospital interaction proxy's orphan shadow")
	proxy.hide()
	var door_face:=Node2D.new();door_face.position=Vector2(4,28);door_face.scale=Vector2.ONE*.5
	var door_state:=[false]
	door_face.draw.connect(func():arena.doors.draw_entrance(door_face,Vector2(96,6),door_state[0]))
	view.add_child(door_face);image=await image_for(view)
	check(image.get_pixel(28,21).a>.9,"GPU draws closed entrance glass as an opaque panel")
	door_state[0]=true;door_face.queue_redraw();image=await image_for(view)
	check(image.get_pixel(28,21).a<.01,"GPU leaves the open entrance centre clear instead of a painted wall")
	var ward_door: Dictionary = arena.doors.ward_entry
	check(not ward_door.is_empty() and ward_door.floor == 10 and ward_door.rect == Rect2(2184,477,72,6),"202 frame uses the original corridor-owned opening")
	if not ward_door.is_empty():
		door_face.hide()
		var ward_face := Node2D.new()
		ward_face.position = Vector2(4,28)
		ward_face.scale = Vector2.ONE * .5
		var ward_preview := ward_door.duplicate()
		ward_preview.open = false
		ward_face.draw.connect(func():arena.doors.draw_door(ward_face,ward_preview))
		view.add_child(ward_face)
		image = await image_for(view)
		check(image.get_pixel(22,20).a > .9,"closed ward leaves are opaque at the opening centre")
		ward_preview.open = true
		ward_face.queue_redraw()
		image = await image_for(view)
		check(image.get_pixel(22,20).a < .01 and image.get_pixel(5,20).a > .9,"open ward frame keeps its jamb but leaves the passage clear")
	view.queue_free()
	var report={"checks":checks,"failures":failures,"mapped_furniture":count,"container_props":art.container_props.size(),"scope":"hospital art, no gameplay or map migration"}
	var f:=FileAccess.open("res://evidence/hospital-art-verification.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close()
	print("HOSPITAL ART: %d checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
