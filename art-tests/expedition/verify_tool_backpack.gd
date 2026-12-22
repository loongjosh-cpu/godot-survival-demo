extends SceneTree
var arena
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(ok: bool,title: String):
	if ok: checks+=1; print("PASS: ",title)
	else: failed=true; printerr("FAIL: ",title)
func index_of(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id: return i
	return -1
func button_named(title: String):
	for button in arena.ui.details.get_children():
		if button is Button and button.text==title: return button
	return null
func native_mouse(point: Vector2,pressed: bool):
	var event:=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0; event.position=root.get_final_transform()*point; event.global_position=event.position; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func drag(source: Vector2,target: Vector2):
	await native_mouse(source,true)
	for delta in [Vector2.ZERO,Vector2.ONE]:
		var event:=InputEventMouseMotion.new(); event.position=root.get_final_transform()*(target+delta); event.global_position=event.position; event.relative=Vector2(50,25); event.button_mask=MOUSE_BUTTON_MASK_LEFT; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
	await native_mouse(target,false); await process_frame
func slot(i: int): return arena.ui.panel.get_node("ToolSlot%d" % i)
func cargo(id: String) -> Vector2:
	for widget in arena.ui.board.get_children():
		if widget is Button and widget.get("item_id")==id: return widget.get_global_rect().get_center()
	return Vector2.INF
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var state=arena.backpacks
	check(arena.bag.columns==4 and arena.bag.rows==5 and state.equipped=="" and state.slots==["","","",""],"no equipped backpack still provides twenty base cells and four empty tool slots")
	check(arena.bag.count("cloth_bag")==1 and not arena.Items.DATA.data.has("starter_pack"),"initial cargo has one real cloth bag without an extra starter-pack item")
	check(arena.Items.info("cloth_bag").size==Vector2i(2,2) and arena.Items.info("canvas_pack").size==Vector2i(2,2),"all currently available backpack objects occupy two by two cells")
	arena.ui.toggle_character(); await process_frame
	check(not arena.ui.panel.has_node("BackpackSlot") and slot(3)!=null,"character page has four common tool slots and no dedicated backpack slot")
	await drag(cargo("cloth_bag"),slot(3).get_global_rect().get_center())
	check(state.pack_slot()==3 and arena.bag.columns==5 and arena.bag.count("cloth_bag")==0,"native drag equips starting cloth bag in fourth tool slot for five extra cells")
	var before: Array=arena.bag.entries.duplicate(true); var bag_identity=arena.bag
	var stale: Dictionary={"source":"tool","slot":3,"id":state.equipped,"slots":state.slots.duplicate(),"phase":arena.phase,"quantity":1}
	await drag(slot(3).get_global_rect().get_center(),slot(1).get_global_rect().get_center())
	check(state.pack_slot()==1 and state.slots[3]=="" and arena.bag.entries==before and arena.bag==bag_identity and arena.bag.columns==5,"native slot-to-slot move changes only the occupied tool slot, not capacity or cargo")
	check(not arena.ui.valid_drag(stale),"stale slot drag is rejected after moving equipped item")
	arena.bag.add("canvas_pack",1); arena.ui.rebuild(); await process_frame
	before=arena.bag.entries.duplicate(true); var previous_slots: Array=state.slots.duplicate()
	for i in range(5): state.plan(index_of("canvas_pack"),2)
	check(arena.bag.entries==before and state.slots==previous_slots,"repeated drop previews never consume backpacks or change equipment")
	await drag(cargo("canvas_pack"),slot(2).get_global_rect().get_center())
	check(state.pack_slot()==2 and state.slots[1]=="" and arena.bag.columns==6 and arena.bag.count("cloth_bag")==1,"dropping a second pack into another tool slot replaces old pack and gives thirty total cells")
	var equipped_count:=0
	for id in state.slots:
		if id!="": equipped_count+=1
	check(equipped_count==1 and arena.bag.count("canvas_pack")==0,"only one equipped pack exists and capacity bonuses never stack")
	arena.bag.add_at("gold",1,5,4); arena.ui.rebuild(); before=arena.bag.entries.duplicate(true)
	check(not state.unequip() and arena.bag.entries==before and arena.bag.columns==6 and state.equipped=="canvas_pack","out-of-bounds cargo rejects unequip with unchanged items and equipment")
	arena.ui.show_item("tool","canvas_pack",2); await process_frame
	check(button_named("卸下背包")!=null and arena.ui.details.get_children().any(func(node): return node is Label and node.text.contains("超界")),"selected tool pack exposes unequip action and visible capacity failure reason")
	arena.bag.entries.clear()
	for y in range(5):
		for x in range(4): arena.bag.add_at("paper",20,x,y)
	before=arena.bag.entries.duplicate(true)
	check(not state.unequip() and state.issue.contains("2×2") and arena.bag.entries==before and state.equipped=="canvas_pack","base inventory full rejects unequip when returned pack needs two by two space")
	arena.bag.entries.clear(); arena.bag.add_at("potato",2,3,3,arena.world_time+300); var food: Dictionary=arena.bag.entries[0].duplicate(true); arena.ui.rebuild(); await process_frame
	await drag(slot(2).get_global_rect().get_center(),arena.ui.board.get_global_transform()*Vector2(8,8))
	check(state.equipped=="" and arena.bag.columns==4 and arena.bag.count("canvas_pack")==1 and state.slots==["","","",""],"native drag back to item grid safely removes pack and restores base twenty cells")
	check(arena.bag.entries[index_of("potato")]==food and arena.bag==bag_identity,"unequip preserves remaining cargo coordinates and freshness and live bag identity")
	check(not state.unequip() and arena.bag.count("canvas_pack")==1,"repeated unequip cannot duplicate the returned pack")
	arena.ui.show_item("bag","canvas_pack",index_of("canvas_pack")); await process_frame
	var equip_button=button_named("装备背包"); await native_mouse(equip_button.get_global_rect().get_center(),true); await native_mouse(equip_button.get_global_rect().get_center(),false); await process_frame
	check(state.pack_slot()==0 and arena.bag.columns==6,"normal item action equips pack into first free common tool slot")
	await native_mouse(slot(0).get_global_rect().get_center(),true); await native_mouse(slot(0).get_global_rect().get_center(),false); await process_frame
	var remove_button=button_named("卸下背包"); await native_mouse(remove_button.get_global_rect().get_center(),true); await native_mouse(remove_button.get_global_rect().get_center(),false); await process_frame
	check(state.equipped=="" and arena.bag.columns==4 and arena.bag.count("canvas_pack")==1,"real tool-slot click and unequip button safely return backpack")
	check(paused and not arena.persistence_enabled,"equipment transactions preserve menu pause and do not enable saves")
	arena.free(); paused=false; print("TOOL BACKPACK CHECKS PASSED: ",checks); quit(1 if failed else 0)
