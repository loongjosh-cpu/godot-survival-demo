extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func key(code: int, pressed:=true):
	var event:=InputEventKey.new(); event.physical_keycode=code; event.pressed=pressed
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func click(point: Vector2):
	var move:=InputEventMouseMotion.new(); move.position=root.get_final_transform()*point; move.global_position=move.position; Input.parse_input_event(move); Input.flush_buffered_events(); await process_frame
	var event:=InputEventMouseButton.new(); event.position=root.get_final_transform()*point; event.global_position=event.position; event.button_index=MOUSE_BUTTON_LEFT; event.pressed=true; event.ctrl_pressed=Input.is_physical_key_pressed(KEY_CTRL)
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
	event=event.duplicate(); event.pressed=false; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.set_physics_process(false); arena.home_site.set_physics_process(false)
	arena.player.position=Vector2(744,696); arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation()
	await key(KEY_G); assert(paused and arena.ui.page=="construction")
	await shot("construction-v1-catalog")
	await click(Vector2(143,83)); assert(arena.construction.placing=="")
	await click(Vector2(360,246)); assert(arena.construction.placing=="wood_box" and not paused)
	var world_point:=Vector2(744,600)
	var canvas_point: Vector2=arena.get_global_transform_with_canvas()*world_point
	var move:=InputEventMouseMotion.new(); move.position=root.get_final_transform()*canvas_point; move.global_position=move.position
	Input.parse_input_event(move); Input.flush_buffered_events()
	await shot("construction-v1-placement")
	await click(canvas_point); assert(arena.construction.projects.size()==1)
	var id: String=arena.construction.projects.keys()[0]
	arena.player.velocity=Vector2.ZERO; arena.player.position=Vector2(756,648); arena.camera.reset_smoothing(); arena._update_sprite()
	await key(KEY_E)
	assert(arena.construction.advance(2.5)>0)
	await key(KEY_E,false)
	arena.publish_presentation(); await shot("construction-v1-halfway")
	assert(arena.construction.advance(1)==0)
	arena.construction.advance_project(id,2.5)
	arena.home_site.interact(id)
	assert(arena.ui.menu_open and arena.current_grid().columns==4)
	await shot("construction-v1-wood-box")
	arena.ui.back(); arena.bag.entries.clear(); arena.bag.add("reinforced_plate",1); arena.bag.add("fasteners",4)
	arena.player.position=Vector2(744,696)
	assert(arena.construction.begin("heavy_shelf",Vector2(864,600)))
	id=arena.construction.projects.keys()[0]; var rect: Rect2=arena.home_site.stations[id].foot
	arena.player.position=Vector2(rect.get_center().x,rect.end.y+24); arena.camera.reset_smoothing(); arena._update_sprite()
	arena.construction.advance_project(id,15); arena.publish_presentation()
	await shot("construction-v1-finished-shelf")
	arena.home_site.interact(id)
	assert(arena.current_grid().columns==8 and arena.current_grid().rows==10)
	arena.bag.add("wood",10); arena.ui.rebuild()
	if DisplayServer.get_name()=="headless":
		await key(KEY_CTRL)
		var bag_point: Vector2=arena.ui.board.get_global_transform_with_canvas()*Vector2(8,8)
		await click(bag_point)
		assert(root.gui_is_dragging())
		await key(KEY_CTRL,false)
		var store_point: Vector2=arena.ui.store_board.get_global_transform_with_canvas()*Vector2(3*19+8,8*19+8)
		await click(store_point)
		assert(arena.current_grid().count("wood")==1 and arena.bag.count("wood")==9)
		assert(arena.current_grid().entries[0].x==3 and arena.current_grid().entries[0].y==8)
	else:
		assert(arena.transfer_from_bag(0,1,Vector2i(3,8)))
	await shot("construction-v1-heavy-shelf")
	print("PASS: native G/click placement/held E/release" + (" and scaled warehouse Ctrl-click placement" if DisplayServer.get_name()=="headless" else "; real rendered inventory captures"))
	arena.free(); paused=false; quit()
