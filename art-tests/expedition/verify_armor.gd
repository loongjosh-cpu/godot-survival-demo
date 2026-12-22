extends "res://expedition/verify_home_raid.gd"
const Armor=preload("res://expedition/armor_state.gd")
func item(id: String) -> Dictionary:
	var record: Dictionary={"id":id,"quantity":1};Armor.ensure(record);return record
func verify():
	await setup();arena.raids.enabled=false
	for id in ["cloth_armor","leather_armor","iron_armor","chain_armor","plate_armor","composite_armor","military_armor"]:
		var info: Dictionary=arena.Items.info(id);var record:=item(id)
		check(info.size==Vector2i(2,2) and info.stack==1 and record.armor.current==info.armor_durability,"confirmed instance properties "+id)
		var damage:=Armor.hit(record,20)
		check(is_equal_approx(damage,20*(1-info.armor_reduction)) and record.armor.current==info.armor_durability-10 and record.armor.maximum==info.armor_durability-2,"independent mitigation and raw-damage wear "+id)
	var record:=item("iron_armor");record.armor.current=1
	check(Armor.hit(record,20)==13 and record.armor.current==0 and is_equal_approx(record.armor.maximum,99.8),"breaking hit fully mitigates then caps actual wear to remaining current")
	check(Armor.hit(record,20)==20 and is_equal_approx(record.armor.maximum,99.8),"zero durability next hit has no mitigation or further wear")
	var bag=arena.Bag.new(6,6);bag.add("iron_armor",1,-1,record);bag.add("iron_armor",1)
	bag.organize();check(bag.entries[0].armor.current==0 and bag.entries[1].armor.current==100,"organize keeps distinct conditions of identical armor")
	check(bag.drag_entry(0,4,4) and bag.entries[0].armor.current==0,"moving grid cell preserves condition")
	var old: Dictionary=bag.entries[0].duplicate(true);var restored=arena.Bag.new(6,6);restored.restore(bag.entries)
	check(restored.entries[0].armor==old.armor,"grid snapshots preserve instance metadata")
	var invalid: Array=bag.entries.duplicate(true);invalid[0].armor.current=999
	check(not restored.restore(invalid) and restored.entries[0].armor==old.armor,"invalid armor metadata is rejected atomically rather than repaired for free")
	var id: String=make("sewing_table",Vector2(600,1104));near(id);var work=arena.armor_work
	arena.bag.entries.clear();arena.bag.add("iron_armor",1,-1,record);arena.bag.add("basic_armor_patch",2);arena.survival.hunger=50;arena.survival.sanity=50
	var before: float=arena.survival.energy
	check(work.start(id,0,"repair"),"repair reserves selected physical armor and one patch")
	check(arena.bag.count("iron_armor")==0 and work.records(id).size()==2,"working armor is absent from inventory and held exactly once")
	work.step(id,2.5);check(work.jobs[id].progress==0.5,"half work grants no premature repair")
	check(work.cancel(id),"cancel returns held armor and unused patch")
	check(arena.bag.entries.filter(func(e):return e.id=="iron_armor")[0].armor.current==0 and arena.bag.count("basic_armor_patch")==2,"cancel preserves wear and patch quantities")
	var index: int=-1
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="iron_armor":index=i
	work.start(id,index,"repair","basic_armor_patch",2);work.step(id,10)
	var repaired: Dictionary=arena.bag.entries.filter(func(e):return e.id=="iron_armor")[0]
	check(not work.jobs.has(id) and is_equal_approx(repaired.armor.current,99.8) and is_equal_approx(repaired.armor.maximum,99.8),"two selected patches clamp current to worn maximum without restoring permanent wear")
	check(arena.bag.count("basic_armor_patch")==0 and is_equal_approx(before-arena.survival.energy,5),"cancelled half-work retains spent energy and completed work consumes per-patch energy")
	arena.bag.entries.clear();record=item("military_armor");record.armor.current=0;record.armor.maximum=100;arena.bag.add(record.id,1,-1,record);arena.bag.add("basic_armor_patch",1)
	check(not work.start(id,0,"repair") and arena.bag.count("basic_armor_patch")==1,"high armor rejects basic patch atomically")
	arena.ui.close_notice(arena.ui.active_dialog);arena.bag.entries[0].armor.maximum=30;arena.bag.add("advanced_armor_patch",1)
	check(not work.start(id,0,"repair","advanced_armor_patch") and arena.bag.count("advanced_armor_patch")==1,"fixed thirty maximum blocks repair without consuming supplies")
	arena.ui.close_notice(arena.ui.active_dialog)
	check(work.start(id,0,"salvage"),"obsolete armor can enter salvage")
	work.step(id,5)
	check(not work.jobs.has(id) and arena.bag.count("military_armor")==0 and arena.bag.count("polymer")==2 and arena.bag.count("cloth")==1,"salvage consumes original instance and returns approved materials")
	arena.bag.entries.clear();record=item("cloth_armor");Armor.hit(record,20);arena.bag.add(record.id,1,-1,record)
	check(arena.drops.discard(0),"damaged armor can be discarded")
	var uid: int=arena.drops.entries.keys().back();var dropped: Dictionary=arena.drops.entries[uid]
	check(dropped.armor==record.armor,"ground drop retains current and maximum")
	arena.player.position=dropped.position;arena.drops.pick(uid)
	check(arena.bag.entries[0].armor==record.armor,"pickup cannot refresh damaged armor")
	var shelf: String=make("wood_box",Vector2(744,1104));near(shelf);arena.construction.selected_storage=shelf;arena.bag.entries.clear();arena.bag.add(record.id,1,-1,record)
	check(arena.transfer_from_bag(0) and arena.home_site.stations[shelf].grid.entries[0].armor==record.armor,"storage transfer retains condition")
	check(arena.transfer_from_store(record.id) and arena.bag.entries[0].armor==record.armor,"storage withdrawal retains condition")
	near(id);arena.ui.menu_open=false;arena.ui.rebuild();var panel=arena.homestead.facilities[id]
	check(panel.RECIPES.filter(func(r):return Armor.is_armor(r.outputs.keys()[0])).size()==6 and panel.RECIPES.filter(func(r):return str(r.outputs.keys()[0]).ends_with("armor_patch")).size()==2 and panel.RECIPES.filter(func(r):return r.outputs.has("military_armor")).is_empty(),"six armor and two repair material recipes added without military manufacturing")
	for recipe in panel.RECIPES:
		var output_id: String=recipe.outputs.keys()[0]
		if not Armor.is_armor(output_id) and not output_id.ends_with("armor_patch"):continue
		arena.bag.entries.clear();panel.left.entries.clear();panel.order=panel.create_order();panel.choice=panel.RECIPES.find(recipe)
		for ingredient in recipe.inputs:panel.left.add(ingredient,int(recipe.inputs[ingredient]))
		restore_body();arena.survival.hunger=50
		check(panel.approve(),"approved recipe can enter ordinary sewing order "+recipe.id)
		panel.order.advance(15,arena.survival,arena.advance_calendar)
		check(arena.bag.count(output_id)==1 and (not Armor.is_armor(output_id) or arena.bag.entries[0].armor.current==arena.Items.info(output_id).armor_durability),"crafted output has fresh individual condition "+recipe.id)
	arena.bag.entries.clear();record=item("cloth_armor");record.armor.current=30;arena.bag.add(record.id,1,-1,record);arena.bag.add("basic_armor_patch",1);near(id)
	work.start(id,0,"repair");var held: Array=work.records(id);arena.home_site.stations[id].maintenance=true
	check(work.step(id,5)==0 and work.jobs[id].progress==0,"facility maintenance freezes armor work")
	arena.home_site.stations[id].maintenance=false;work.step(id,2.5);var progress: float=work.jobs[id].progress
	paused=true;check(work.step(id,5)==0 and work.jobs[id].progress==progress,"global pause freezes held armor work")
	paused=false
	var payload: Array=arena.home_durability.payload(id)
	check(payload.filter(func(e):return e.id=="cloth_armor").size()==1 and payload.filter(func(e):return e.id=="basic_armor_patch").size()==1,"facility destruction payload contains held armor and patch once")
	work.cancel(id);arena.bag.entries.clear();record=item("cloth_armor");record.armor.current=20;arena.bag.add(record.id,1,-1,record);arena.bag.add("basic_armor_patch",1);work.start(id,0,"repair")
	while arena.bag.add("wood",1)==0:pass
	work.step(id,5)
	var ground: Array=arena.drops.entries.values().filter(func(e):return e.id=="cloth_armor")
	check(not work.jobs.has(id) and ground.size()==1 and ground[0].armor.current==70,"full backpack sends repaired original instance to safe ground")
	arena.bag.entries.clear();record=item("chain_armor");record.armor.current=77;record.armor.maximum=200;arena.bag.add(record.id,1,-1,record);arena.bag.add("basic_armor_patch",1);near(id);work.start(id,0,"repair")
	arena.raids.schedule.stage="battle";arena.home_durability.ledger.live=true
	arena.home_durability.hit(id,999)
	var lost: Array=arena.drops.entries.values().filter(func(e):return e.id=="chain_armor")
	check(not work.jobs.has(id) and lost.size()==1 and lost[0].armor.current==77 and lost[0].armor.maximum==200,"enemy destruction drops held original condition exactly once and cancels job")
	var current_grid=arena.Bag.new(4,5);current_grid.add("wood",3)
	check(current_grid.drag_entry(0,1,0,1) and current_grid.entries.size()==2 and current_grid.count("wood")==3,"current three-stack split conserves quantities")
	check(current_grid.drag_entry(1,0,0) and current_grid.entries.size()==1 and current_grid.entries[0].quantity==3,"current same-material merge still works")
	var no_slot: bool=arena.ui.panel.find_child("ClothingSlot",true,false)==null
	check(no_slot,"user choice leaves clothing equip slot unimplemented")
	check(not arena.persistence_enabled,"armor work does not enable saves or add unapproved clothing slot")
	arena.free();paused=false;await process_frame;print("ARMOR: ",checks," checks; failed=",failed);quit(1 if failed else 0)

