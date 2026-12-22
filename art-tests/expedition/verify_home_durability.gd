extends "res://expedition/verify_advanced_batch.gd"
func make(id: String,point: Vector2) -> String:
	var live: bool=arena.home_durability.ledger.live;arena.home_durability.ledger.live=false
	var result: String=super.make(id,point);arena.home_durability.ledger.live=live;return result
func ground_count(id: String) -> int:
	var total:=0
	for item in arena.drops.entries.values():
		if item.scope=="home" and item.id==id:total+=item.quantity
	return total
func broken(id: String):
	paused=false;arena.ui.menu_open=false
	return arena.home_durability.hit(id,10000)
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var d=arena.home_durability;var home=arena.home_site;d.begin_battle()
	check(d.ledger.assets.bed.maximum==100 and d.ledger.assets.workbench.maximum==150 and d.ledger.assets.storage.maximum==200,"existing home furniture registers approved category health")
	check(d.ledger.assets.gate.category not in d.State.RULES.data.internal_categories and not d.ledger.assets.has("stairs_up") and not d.ledger.assets.has("merchant"),"portals gate and temporary merchant excluded from internal assets")
	d.hit("storage",40);home.refresh();d.sync()
	check(home.stations.storage.health==160 and d.ledger.assets.storage.health==160,"scene refresh and registration preserve actual damage")
	paused=true;check(d.hit("storage",50).is_empty() and home.stations.storage.health==160,"paused inventory prevents world damage")
	paused=false;var store=arena.grid_for_store();store.entries.clear();store.add("wood",7);store.add("potato",2,arena.world_time+9000);arena.sync_store(-1)
	var result: Dictionary=broken("storage")
	check(result.destroyed and ground_count("wood")==7 and ground_count("potato")==2 and store.entries.is_empty() and int(arena.stash.get("wood",0))==0 and int(arena.stash.get("potato",0))==0,"destroyed storage transfers all contents once without returning building materials")
	var expiry:=0.0
	for item in arena.drops.entries.values():
		if item.id=="potato":expiry=item.expires_at
	check(expiry==arena.world_time+9000,"spilled food retains original expiry")
	check(not home.accessible("storage") and not home.interact("storage") and home.point_target(home.stations.storage.position)!="storage","destroyed storage loses E and mouse interaction")
	check(arena.construction.refund_to_source({"grid":store,"id":"wood","quantity":3})==3 and store.entries.is_empty(),"refund cannot put materials back into destroyed source")
	var sources=arena.construction.shared_sources();var destroyed_source:=false
	for source in sources:
		if source.grid==store:destroyed_source=true
	check(not destroyed_source,"destroyed cabinet is excluded while other real shared racks remain available")
	arena.bag.entries.clear();arena.bag.add("iron",3);arena.deposit_to_warehouse()
	check(arena.bag.count("iron")==3 and store.entries.is_empty(),"return cannot silently deposit into destroyed storage")
	home.refresh();var blocked:=false
	for body in home.bodies:
		if body.position==home.stations.storage.foot.get_center() and body.collision_layer!=0:blocked=true
	check(not blocked and not home.stations.storage.sprite.visible,"refresh does not resurrect collision or sprite")
	check(broken("storage").is_empty() and ground_count("wood")==7,"duplicate damage cannot duplicate spills")
	var planter:=make("small_planter",Vector2(600,1080));near(planter);arena.bag.entries.clear();arena.bag.add("seeds",1)
	arena.home_durability.ledger.live=false
	check(arena.homestead.start_action(planter,0,"sow","potato"),"real sowing task reserves its seed")
	arena.home_durability.ledger.live=true
	arena.power.mount(planter);check(arena.power.lamps.has(planter),"real attached grow lamp mounted")
	broken(planter)
	check(ground_count("seeds")==1 and not arena.homestead.jobs.has(arena.homestead.job_key(planter,0)),"destroyed planter spills unfinished job seed and removes job")
	check(not arena.power.lamps.has(planter) and home.stations[planter].plants[0].crop.is_empty(),"attached lamp removed and no ghost crop remains")
	var kitchen:=make("electric_kitchen",Vector2(744,1080));var panel=arena.homestead.facilities[kitchen]
	check(arena.power.workers.has(kitchen),"electric workplace initially registered")
	broken(kitchen)
	check(not arena.power.workers.has(kitchen) and not arena.homestead.facilities.has(kitchen),"destroyed workplace removes production and electricity consumer")
	var battery:=make("small_battery",Vector2(600,1080));arena.power.charge=1500;broken(battery)
	check(arena.power.capacity()==0 and arena.power.charge==0 and not arena.power.devices.has(battery),"destroyed battery loses stored charge and its capacity")
	var remote:=make("wood_box",Vector2(600,1080));home.stations[remote].grid.add("copper",2)
	arena.set_phase("field");var phase_before: String=arena.phase;broken(remote)
	check(arena.phase==phase_before and home.stations[remote].destroyed and home.stations[remote].grid.entries.is_empty(),"offscreen destruction updates same home state without teleporting player")
	var remote_drop: Dictionary={}
	for item in arena.drops.entries.values():
		if item.scope=="home" and item.id=="copper":remote_drop=item;break
	check(not remote_drop.is_empty() and not arena.drops.observable(remote_drop),"home spill remains invisible and unavailable on school map")
	arena.set_phase("home");check(arena.drops.observable(remote_drop),"return reveals existing spill without recreating it")
	arena.home_durability.ledger.live=false
	var panel2=arena.ui.workbench;prepare_fixture(panel2,"MAT-001");near("workbench")
	check(panel2.approve(),"real manufacturing order reserves materials")
	panel2.order.advance(5,arena.survival,arena.advance_calendar);panel2.left.add("paper",4)
	arena.home_durability.ledger.live=true
	var wood_before:=ground_count("wood");broken("workbench")
	check(ground_count("wood")==wood_before+3 and ground_count("paper")==4 and panel2.left.entries.is_empty(),"destroyed manufacturing spills both locked unfinished input and loose input exactly once")
	check(panel2.order.state=="idle" and not home.work_preview.visible,"destroyed workbench cannot finish former order or display product preview")
	var before: int=ground_count("wood");panel2.order.advance(30,arena.survival,arena.advance_calendar)
	check(ground_count("wood")==before and arena.bag.count("plank")==0,"no phantom completion after destruction")
	var uid: int=-1
	for item in arena.drops.entries.values():
		if item.id=="paper" and item.scope=="home":uid=item.uid;arena.player.position=item.position+Vector2(0,16);break
	check(uid>=0 and arena.drops.command(uid),"spilled item uses ordinary click-to-walk pickup command")
	arena.drops.movement()
	# Stack cap3 splits four paper into two real ground entries.
	for item in arena.drops.entries.values():
		if item.id=="paper" and item.scope=="home":arena.player.position=item.position+Vector2(0,16);arena.drops.command(item.uid);arena.drops.movement()
	check(arena.bag.count("paper")==4 and ground_count("paper")==0,"ordinary pickup conserves both split paper stacks")
	home.level=1;home.refresh();d.sync();check(home.stations.bed.health==100 and not home.stations.workbench.enabled,"floor change neither heals nor resurrects")
	home.level=0;home.refresh();broken("bed")
	for id in d.ledger.assets.keys():
		if d.ledger.assets[id].health>0 and d.ledger.assets[id].category in d.State.RULES.data.internal_categories:broken(id)
	check(arena.phase=="ended" and d.ledger.internal_count()==0,"last actual internal facility destruction ends run immediately")
	check(not arena.persistence_enabled,"facility damage does not enable test saves")
	arena.free();paused=false;await process_frame
	print("HOME DURABILITY: ",checks," checks; failed=",failed);quit(1 if failed else 0)
