extends "res://expedition/inventory_test_base.gd"
const Widget=preload("res://expedition/item_widget.gd")
func first_widget(source: String,id: String):
	var board=arena.ui.board if source=="bag" else arena.ui.store_board
	for node in board.get_children():
		if node is Widget and node.item_id==id:return node
	return null
func widget_click(widget,button: int):
	var event:=InputEventMouseButton.new();event.button_index=button;event.pressed=true;widget._gui_input(event)
	if button==MOUSE_BUTTON_LEFT:event.pressed=false;widget._gui_input(event)
func verify():
	await setup();arena.raids.enabled=false;near("storage");arena.bag.entries.clear();arena.bag.add("wood",3)
	var store=arena.grid_for_store();store.entries.clear();store.add("medicine",2);store.add("paper",3);arena.sync_store(-1)
	arena.construction.selected_storage="storage";arena.ui.page="storage";arena.ui.menu_open=true;arena.ui.rebuild();await process_frame
	var widget=first_widget("bag","wood");check(widget!=null,"current cabinet page exposes native bag widget")
	var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true;widget._gui_input(press)
	check(arena.ui.selected_id=="","mouse-down does not inspect")
	var motion:=InputEventMouseMotion.new();motion.position=Vector2(12,0);widget._gui_input(motion);press.pressed=false;widget._gui_input(press)
	check(arena.ui.selected_id=="","drag release does not inspect")
	widget_click(widget,MOUSE_BUTTON_LEFT)
	check(arena.ui.selected_id=="wood" and arena.bag.count("wood")==3 and store.count("wood")==0,"left click selects without transfer")
	var tooltip=widget._make_custom_tooltip("");check(tooltip.get_child(0).get_child_count()==3 and not arena.ui.confirm.visible,"name icon description and size share compact tooltip");tooltip.free()
	widget_click(widget,MOUSE_BUTTON_RIGHT)
	check(arena.bag.count("wood")==0 and store.count("wood")==3,"right click transfers selected current stack to warehouse")
	widget=first_widget("store","medicine");widget_click(widget,MOUSE_BUTTON_LEFT)
	check(arena.ui.selected_id=="medicine" and arena.bag.count("medicine")==0,"store left click only inspects")
	widget_click(widget,MOUSE_BUTTON_RIGHT);check(arena.bag.count("medicine")==2 and store.count("medicine")==0,"store right click returns stack to bag")
	var data: Dictionary=arena.ui.drag_data("bag","medicine",0);data.grab_cell=Vector2i.ZERO
	check(arena.ui.can_drop("bag",Vector2(3*19+2,4*19+2),data),"valid live empty cell accepts drag")
	arena.ui.drop("bag",Vector2(3*19+2,4*19+2),data)
	check(arena.bag.entries[0].x==3 and arena.bag.entries[0].y==4 and arena.bag.count("medicine")==2,"grid drag moves current footprint without changing amount")
	check(not arena.ui.valid_drag(data),"moved source invalidates old drag snapshot")
	arena.bag.add("axe",1);data=arena.ui.drag_data("bag","axe",1);data.grab_cell=Vector2i.ZERO
	check(not arena.ui.can_drop("bag",Vector2(4*19+1,5*19+1),data),"large item cannot cross actual bag bounds")
	check(not arena.ui.can_drop("bag",Vector2(3*19+1,4*19+1),data),"large item cannot overlap medicine")
	arena.ui.drop("store",Vector2(2*19+2,2*19+2),data)
	check(arena.bag.count("axe")==0 and store.count("axe")==1,"bag-to-store drag conserves item")
	data=arena.ui.drag_data("store","paper",-1);data.grab_cell=Vector2i.ZERO;arena.ui.drop("bag",Vector2(19+1,19+1),data)
	check(arena.bag.count("paper")==3 and arena.bag.entries[1].x==1 and arena.bag.entries[1].y==1,"store drag places current stack at selected cell")
	arena.bag.remove(1,1);store.add("paper",3);arena.sync_store(-1);data=arena.ui.drag_data("store","paper",-1);data.grab_cell=Vector2i.ZERO;arena.ui.drop("bag",Vector2(20,20),data)
	check(arena.bag.count("paper")==3 and store.count("paper")==2,"cross-grid merge moves only remaining stack capacity")
	var grid=arena.Bag.new();grid.add("wood",5);grid.add("axe",1)
	check(grid.organize() and grid.count("wood")==5 and grid.count("axe")==1 and grid.entries.size()==3,"organize preserves multi-stack totals at current cap")
	var sorted: Array=grid.entries.duplicate(true);check(grid.organize() and grid.entries==sorted,"organize remains deterministic and idempotent")
	arena.bag.entries.clear()
	while arena.bag.add("wood",1)==0:pass
	store.add("medicine",3);arena.sync_store(-1);var count: int=arena.bag.count("wood")
	check(not arena.transfer_from_store("medicine") and store.count("medicine")==3 and arena.bag.count("wood")==count,"full bag retains original source")
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	arena.ui.back();paused=false;arena.set_phase("field");arena.current_floor=int(arena.containers[0].floor);arena.apply_floor();arena.player.position=arena.container_position(0)+Vector2(0,20);arena.refresh_information();arena.ui.loot_container=0;arena.containers[0].progress=arena.containers[0].duration
	var field_store=arena.current_grid();field_store.entries.clear();arena.sync_current_store();arena.bag.entries.clear();arena.bag.add("iron",3)
	check(arena.transfer_from_bag(0) and field_store.count("iron")==3,"searched field container accepts returned items")
	arena.organize_inventory("store");check(field_store.count("iron")==3,"field grid organize preserves content")
	data=arena.ui.drag_data("store","iron",-1);arena.player.position+=Vector2(150,0)
	check(not arena.ui.valid_drag(data) and not arena.transfer_from_store("iron"),"moving away invalidates transfer and drag")
	arena.ui.loot_container=-1;check(not arena.accessible_store(),"ordinary field backpack cannot deposit remotely")
	arena.set_phase("home");arena.bag.entries.clear();arena.bag.add("cloth",3);await inventory_page()
	await native_drag(bag_point("cloth"),cell_point(3,4))
	check(arena.bag.entries[0].x==3 and arena.bag.entries[0].y==4 and arena.bag.count("cloth")==3,"native drag resolves target from current board transform")
	var snapshot: Array=arena.bag.entries.duplicate(true);arena.save_run();check(arena.bag.entries==snapshot and not arena.persistence_enabled,"save request remains disabled and does not mutate inventory")
	await finish_test("INVENTORY")
