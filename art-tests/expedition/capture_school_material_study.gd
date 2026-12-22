extends SceneTree
var arena
func _initialize():call_deferred("capture")
func texture(id: String) -> Texture2D:
	var image:=Image.load_from_file("res://expedition/art/school/material-study/"+id+".svg")
	assert(image!=null);return ImageTexture.create_from_image(image)
func shot(id: String,zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for enemy in arena.zombies:enemy.hide();enemy.set_physics_process(false)
	arena.ui.hide();arena._update_sprite();arena.room_visibility.tick()
	arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.queue_redraw()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/material-study-"+id+".png")
func capture():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	arena.ui.menu_open=false;arena.ui.sync_pause()
	await shot("classroom-current",1,Vector2(216,216))
	await shot("blackboard-current",1,Vector2(216,72))
	var original: Array=[]
	for prop in arena.common_art.props:
		var kind: String=prop.get_meta("kind")
		if kind=="common-desk-96-34" or kind=="common-blackboard":
			original.append([prop,prop.texture]);prop.texture=texture("desk" if kind=="common-desk-96-34" else "blackboard")
	var floor_art:=Node2D.new();floor_art.z_index=1
	var tiles: Array[Texture2D]=[]
	for variant in range(8):tiles.append(texture("floor-"+str(variant)))
	var original_floor: Texture2D=load("res://expedition/art/school/floor-v1.png")
	var floor_rect:=Rect2()
	for room in arena.Layout.rooms(1):
		if room.rect.has_point(Vector2(216,216)):floor_rect=room.rect.grow(-6);break
	floor_art.draw.connect(func():
		for y in range(int(floor_rect.position.y),int(floor_rect.end.y),48):
			for x in range(int(floor_rect.position.x),int(floor_rect.end.x),48):
				var size:=Vector2(minf(48,floor_rect.end.x-x),minf(48,floor_rect.end.y-y))
				var index: int=posmod((x/48 as int)*73+(y/48 as int)*151+((x/48 as int)*(y/48 as int))*19,tiles.size())
				if size.x>0 and size.y>0:
					var target:=Rect2(Vector2(x,y),size);var source:=Rect2(Vector2.ZERO,size)
					floor_art.draw_texture_rect_region(original_floor,target,source,Color(.95,.97,.90))
					floor_art.draw_texture_rect_region(tiles[index],target,source,Color(1,1,1,.45)))
	arena.add_child(floor_art)
	await shot("classroom-candidate",1,Vector2(216,216))
	await shot("blackboard-candidate",1,Vector2(216,72))
	floor_art.free()
	for entry in original:entry[0].texture=entry[1]
	await shot("planter-current",0,Vector2(2136,1608))
	arena.ground_art.set_physics_process(false)
	var old: Node2D=arena.ground_art.props[0];old.hide()
	var foot: Rect2=old.get_meta("footprint")
	var prop:=Sprite2D.new();prop.texture=texture("planter");prop.centered=false
	prop.offset=Vector2(-144,-164);prop.position=Vector2(foot.get_center().x,foot.end.y)
	prop.z_index=int(foot.end.y);prop.material=arena.ground_art.visibility_material
	arena.add_child(prop)
	await shot("planter-candidate",0,Vector2(2136,1608))
	arena.free();await process_frame;print("MATERIAL STUDY: six matched-position screenshots, candidate only in capture fixture");quit()
