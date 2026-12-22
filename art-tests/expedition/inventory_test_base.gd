extends "res://expedition/verify_home_raid.gd"
func inventory_page():
	arena.ui.page="character";arena.ui.menu_open=true;arena.ui.rebuild();await process_frame
func bag_point(id: String) -> Vector2:
	for widget in arena.ui.board.get_children():
		if widget is Button and widget.get("item_id")==id:return widget.get_global_rect().get_center()
	return Vector2.INF
func cell_point(x: int,y: int) -> Vector2:
	return arena.ui.board.get_global_transform()*Vector2(x*19+4,y*19+4)
func mouse(point: Vector2,pressed: bool,ctrl:=false,shift:=false,button:=MOUSE_BUTTON_LEFT):
	var event:=InputEventMouseButton.new();event.button_index=button;event.pressed=pressed;event.button_mask=(MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0;event.position=root.get_final_transform()*point;event.global_position=event.position;event.ctrl_pressed=ctrl;event.shift_pressed=shift;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func motion(point: Vector2,held:=true):
	var event:=InputEventMouseMotion.new();event.position=root.get_final_transform()*point;event.global_position=event.position;event.relative=Vector2(40,40);event.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func escape():
	for down in [true,false]:
		var event:=InputEventKey.new();event.physical_keycode=KEY_ESCAPE;event.keycode=KEY_ESCAPE;event.pressed=down;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func native_drag(source: Vector2,target: Vector2,ctrl:=false,shift:=false):
	await mouse(source,true,ctrl,shift);await motion(target);await motion(target+Vector2.ONE);await mouse(target,false);await process_frame
func finish_test(title: String):
	check(not arena.persistence_enabled,"test does not enable gameplay saving")
	arena.free();paused=false;await process_frame;print(title,": ",checks," checks; failed=",failed);quit(1 if failed else 0)
