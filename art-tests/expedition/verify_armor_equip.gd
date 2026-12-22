extends "res://expedition/verify_home_raid.gd"
const Armor=preload("res://expedition/armor_state.gd")
func index_of(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:return i
	return -1
func native_mouse(point: Vector2,pressed: bool):
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0;event.position=root.get_final_transform()*point;event.global_position=event.position;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func drag(source: Vector2,target: Vector2):
	await native_mouse(source,true)
	for delta in [Vector2.ZERO,Vector2.ONE]:
		var event:=InputEventMouseMotion.new();event.position=root.get_final_transform()*(target+delta);event.global_position=event.position;event.relative=Vector2(50,25);event.button_mask=MOUSE_BUTTON_MASK_LEFT;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
	await native_mouse(target,false);await process_frame
func verify():
	await setup();arena.raids.enabled=false;arena.bag.entries.clear()
	var state=arena.backpacks
	arena.bag.add("cloth_bag",1);check(state.equip(0,0),"backpack equips in existing first tool slot")
	arena.bag.add("iron_armor",1);check(state.equip(0,2) and state.slots[2]=="iron_armor" and arena.bag.count("iron_armor")==0,"armor occupies existing tool slot without inventory footprint")
	check(state.slots.size()==4 and state.pack_slot()==0 and state.armor_slot()==2 and arena.bag.columns==5,"one backpack and one armor coexist without adding slots")
	arena.health=100;arena.receive_zombie_hit(20,"normal")
	check(is_equal_approx(arena.health,87) and state.armor_entry.armor.current==90 and state.armor_entry.armor.maximum==98,"actual zombie hit applies thirty-five percent reduction and independent wear")
	check(arena.hit_stun==0.5,"armor leaves existing hit-stun in force")
	var before: Dictionary=state.armor_entry.armor.duplicate(true)
	arena.survival.hunger=0;arena.survival.water=100;arena.advance_calendar(60)
	check(state.armor_entry.armor==before and arena.health<87,"starvation bypasses armor without wear")
	arena.survival.hunger=50;arena.health=100;state.armor_entry.armor.current=1;var maximum: float=state.armor_entry.armor.maximum
	arena.receive_zombie_hit(20,"normal");check(arena.health==87 and state.armor_entry.armor.current==0 and is_equal_approx(state.armor_entry.armor.maximum,maximum-.2),"breaking actual hit fully mitigates and caps permanent wear")
	arena.health=100;arena.receive_zombie_hit(20,"normal");check(arena.health==80,"next actual hit against broken armor receives full damage")
	check(state.move(2,1) and state.armor_slot()==1 and state.armor_entry.armor.current==0,"equipped broken armor can move between empty tool slots without reset")
	check(state.unequip(Vector2i(0,0),1) and arena.bag.entries[0].armor.current==0 and state.armor_slot()==-1,"drag-style unequip returns exact damaged instance")
	check(not state.equip(0,1) and state.armor_slot()==-1,"zero-durability armor cannot be re-equipped for mitigation")
	arena.ui.close_notice(arena.ui.active_dialog);arena.bag.entries.clear();arena.bag.add("cloth_armor",1);state.equip(0,1)
	arena.bag.add("military_armor",1);check(state.equip(0,3) and state.slots[1]=="" and state.armor_slot()==3 and arena.bag.count("cloth_armor")==1,"second armor replaces first rather than stacking reductions")
	check(state.armor_entry.armor.current==300,"replacing armor preserves new instance factory state")
	arena.attack_time=.2;var snapshot: Array=arena.bag.entries.duplicate(true);check(not state.equip(index_of("cloth_armor"),1) and arena.bag.entries==snapshot,"active attack retains existing equip lock without consuming item")
	arena.ui.close_notice(arena.ui.active_dialog);arena.attack_time=-1
	while arena.bag.add("wood",1)==0:pass
	var worn: Dictionary=state.armor_entry.duplicate(true);snapshot=arena.bag.entries.duplicate(true)
	check(not state.unequip(Vector2i(-1,-1),3) and arena.bag.entries==snapshot and state.armor_entry==worn,"full backpack unequip rolls back entire instance transaction")
	arena.ui.close_notice(arena.ui.active_dialog)
	check(not state.equip(index_of("cloth_armor"),0) and state.pack_slot()==0 and state.armor_slot()==3,"armor cannot displace backpack from occupied target slot")
	arena.ui.close_notice(arena.ui.active_dialog);arena.bag.entries.clear();arena.bag.add("cloth_armor",1)
	state.armor_entry.armor.current=200;state.armor_entry.armor.maximum=270
	check(state.equip(0) and arena.bag.entries[0].id=="military_armor" and arena.bag.entries[0].armor.current==200 and arena.bag.entries[0].armor.maximum==270,"auto replacement returns worn previous armor with permanent state intact")
	var slot: int=state.armor_slot();arena.ui.toggle_character();arena.ui.show_item("tool",state.slots[slot],slot)
	check(arena.ui.details.get_children().any(func(n):return n is Button and n.text=="卸下护甲"),"existing character page exposes armor unequip action")
	var widget=arena.ui.panel.get_node("ToolSlot%d" % slot);var data: Dictionary={"source":"tool","slot":slot,"id":state.slots[slot],"slots":state.slots.duplicate(),"phase":arena.phase,"quantity":1,"armor":state.armor_entry.duplicate(true)}
	check(data.source=="tool" and arena.ui.valid_drag(data),"armor uses native existing tool drag payload")
	state.armor_entry.armor.current-=1;check(not arena.ui.valid_drag(data),"stale condition drag payload is rejected")
	var tooltip=widget._make_custom_tooltip("");check(tooltip!=null,"equipped armor exposes actual-condition tooltip");tooltip.free()
	arena.ui.back();paused=false
	var id: String=make("sewing_table",Vector2(600,1104));near(id);arena.bag.entries.clear()
	state.armor_entry.armor.current=20;var original_max: float=state.armor_entry.armor.maximum
	state.unequip(Vector2i(-1,-1),state.armor_slot());arena.bag.add("basic_armor_patch",1);arena.armor_work.start(id,0,"repair");arena.armor_work.step(id,5)
	check(state.equip(index_of("cloth_armor")) and state.armor_entry.armor.current==70 and state.armor_entry.armor.maximum==original_max,"repair then re-equip preserves permanent maximum and restored current")
	arena.set_phase("field");arena.health=100;arena.receive_zombie_hit(20,"normal")
	check(arena.health==83 and state.armor_entry.armor.current==60,"school field combat shares equipped armor effects")
	# Real native drag routes, not only model-level transaction calls.
	arena.set_phase("home");arena.attack_time=-1;arena.bag.entries.clear();arena.ui.toggle_character();await process_frame
	var equipped_slot: int=state.armor_slot();var condition: Dictionary=state.armor_entry.armor.duplicate(true)
	await drag(arena.ui.panel.get_node("ToolSlot%d" % equipped_slot).get_global_rect().get_center(),arena.ui.board.global_position+Vector2(4,4))
	check(state.armor_slot()==-1 and arena.bag.entries[0].armor==condition,"native tool-to-bag drag unequips exact worn armor")
	var source:=Vector2.ZERO
	for node in arena.ui.board.get_children():
		if node is Button and node.get("item_id")=="cloth_armor":source=node.get_global_rect().get_center()
	await drag(source,arena.ui.panel.get_node("ToolSlot2").get_global_rect().get_center())
	check(state.armor_slot()==2 and state.armor_entry.armor==condition and arena.bag.entries.is_empty(),"native bag-to-tool drag equips worn armor without duplication")
	arena.ui.back();paused=false
	check(not arena.persistence_enabled,"equipped armor does not enable saves")
	arena.free();paused=false;await process_frame;print("ARMOR EQUIP: ",checks," checks; failed=",failed);quit(1 if failed else 0)
