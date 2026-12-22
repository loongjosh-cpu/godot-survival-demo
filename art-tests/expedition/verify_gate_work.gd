extends "res://expedition/verify_home_raid.gd"
func fund():
	restore_body();arena.survival.hunger=70;arena.bag.entries.clear()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);near("gate")
	for id in arena.gate_work.next_spec().inputs:arena.bag.add(id,arena.gate_work.next_spec().inputs[id])
func damage_gate(amount: float):
	arena.home_durability.begin_battle();arena.raids.hit_facility("gate",amount);arena.home_durability.finish_battle(true,0,1)
func dropped(id: String) -> int:
	var count:=0
	for entry in arena.drops.entries.values():
		if entry.id==id:count+=entry.quantity
	return count
func verify():
	await setup();arena.raids.enabled=false;var work=arena.gate_work;var gate: Dictionary=arena.home_site.stations.gate
	var internal_before: int=arena.home_durability.ledger.internal_count()
	fund();work.open();await process_frame
	check(paused and arena.ui.page=="gate_work" and not arena.ui.is_character_page(),"gate construction opens its real paused page")
	var clock: float=arena.world_time;var energy: float=arena.survival.energy
	check(work.begin() and not paused and arena.bag.entries.is_empty(),"upgrade takes exact inputs and resumes world")
	work.advance_job(3.75);check(gate.max_health==250 and gate.health==250 and is_equal_approx(work.job.progress,0.5),"unfinished upgrade retains old durability")
	paused=true;var progress: float=work.job.progress;work.advance_job(10);check(work.job.progress==progress,"menu pause freezes gate project")
	paused=false;work.advance_job(3.75)
	check(gate.tier==1 and gate.health==400 and gate.max_health==400 and arena.home_durability.ledger.assets.gate.category=="reinforced_gate","first real upgrade applies approved reinforced durability")
	check(is_equal_approx(arena.world_time-clock,900) and is_equal_approx(energy-arena.survival.energy,2),"reinforced upgrade costs fifteen game minutes and two energy")
	damage_gate(350);fund();check(work.next_spec().id=="BUILD-051" and work.begin(),"damaged reinforced gate can upgrade only one next tier")
	work.advance_job(15)
	check(gate.tier==2 and gate.health==600 and not arena.raids.gate_open,"armor completion restores full approved health and preserves closed state")
	check(work.next_spec().is_empty() and not work.begin(),"highest tier has no extra invented upgrade")
	damage_gate(999);fund();check(gate.health==0 and work.next_spec().id=="BUILD-049" and work.begin(),"destroyed armor gate rebuild starts from wooden recipe")
	clock=arena.world_time;energy=arena.survival.energy
	work.advance_job(5)
	check(is_equal_approx(arena.world_time-clock,600) and is_equal_approx(energy-arena.survival.energy,2),"wooden rebuild costs ten game minutes and two energy")
	check(gate.tier==0 and gate.health==250 and gate.max_health==250 and arena.raids.gate_open,"rebuilt wood resets tier and preserves traversable opening until player closes it")
	arena.raids.begin_gate();arena.raids.advance_gate(1.5)
	check(not arena.raids.gate_open and not gate.no_collision,"rebuilt gate can safely close and block movement again")
	fund();var shared=arena.grid_for_store()
	for id in work.next_spec().inputs:shared.add(id,work.next_spec().inputs[id])
	arena.sync_store(-1)
	arena.bag.entries.clear();assert(work.begin());work.advance_job(1)
	clock=arena.world_time
	check(work.cancel() and shared.count("sheet")==1 and shared.count("fasteners")==1 and shared.count("plank")==1 and arena.world_time==clock,"cancel refunds original shared source while retaining spent time")
	assert(work.begin());arena.home_site.stations.storage.destroyed=true
	check(work.cancel() and arena.bag.count("sheet")==1 and arena.bag.count("fasteners")==1 and arena.bag.count("plank")==1,"destroyed original source refunds to backpack without losing escrow")
	arena.home_site.stations.storage.destroyed=false
	fund();assert(work.begin());arena.bag.entries.clear()
	for y in range(arena.bag.rows):
		for x in range(arena.bag.columns):arena.bag.add_at("paper",int(arena.Items.info("paper").stack),x,y)
	var inventory: Array=arena.bag.entries.duplicate(true)
	check(not work.cancel() and not work.job.is_empty() and arena.bag.entries==inventory,"full refund destinations preserve project and all escrow atomically")
	arena.bag.entries.clear();check(work.cancel() and arena.bag.count("sheet")==1,"clearing space allows exact refund without duplication")
	fund();assert(work.begin());arena.bag.add("repair_kit",1)
	check(not arena.repairs.begin("gate"),"repair and gate construction cannot reserve same gate simultaneously")
	arena.home_durability.begin_battle();progress=work.job.progress;clock=arena.world_time
	check(work.advance_job(15)==0 and work.job.progress==progress and arena.world_time==clock,"raid pauses gate upgrade without consuming time or progress")
	near("gate");arena.home_site.interact("gate")
	check(arena.raids.gate_action==0,"paused upgrade does not steal wartime gate interaction")
	arena.raids.hit_facility("gate",999)
	check(work.job.is_empty() and dropped("sheet")==1 and dropped("fasteners")==1 and dropped("plank")==1,"gate destruction scatters unfinished upgrade inputs exactly once")
	arena.raids.hit_facility("gate",999);check(dropped("sheet")==1,"repeated hits do not duplicate escrow drops")
	arena.home_durability.finish_battle(true,0,1);fund();assert(work.begin());work.advance_job(5);damage_gate(10)
	near("gate");arena.bag.add("repair_kit",1);assert(arena.repairs.begin("gate"));arena.repairs.advance_job("gate",1)
	arena.home_durability.begin_battle();near("gate");arena.home_site.interact("gate")
	check(arena.raids.gate_action==0,"paused repair does not steal wartime open and close input")
	arena.raids.hit_facility("gate",999)
	check(not arena.repairs.jobs.has("gate") and dropped("repair_kit")==1,"destroyed gate clears old repair task and scatters its locked kit")
	check(arena.repairs.advance_job("gate",5)==0 and gate.health==0,"old repair cannot resurrect destroyed gate")
	check(arena.home_durability.ledger.internal_count()==internal_before,"all gate tiers remain outside internal defeat assets")
	arena.free();paused=false;await process_frame;print("GATE WORK: ",checks," checks; failed=",failed);quit(1 if failed else 0)
