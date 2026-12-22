extends "res://expedition/verify_advanced_batch.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame;restore_body()
	var bench=arena.ui.workbench;prepare_fixture(bench,"GEAR-025");near("workbench");assert(bench.approve());bench.order.advance(15,arena.survival,arena.advance_calendar)
	check(bench.order.state=="done" and arena.bag.count("repair_kit")==1,"actual workbench crafts one repair kit")
	check(bench.category(bench.spec())=="工具" and arena.ui.icon("repair_kit")!=null,"repair kit has tool preset category and real runtime icon")
	check(arena.Items.info("repair_kit").size==Vector2i.ONE and arena.Items.info("repair_kit").stack==5 and arena.Items.category("repair_kit")=="工具","repair kit uses approved footprint stack and category")
	arena.bag.add("repair_kit",3)
	var count_before: int=arena.bag.count("repair_kit")
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="repair_kit":arena.use_item(i);break
	check(arena.ui.page=="repairs" and paused and arena.bag.count("repair_kit")==count_before,"inventory use opens target selection without prematurely consuming kit")
	arena.ui.back()
	var durability=arena.home_durability;durability.begin_battle()
	arena.raids.hit_facility("gate",100);durability.hit("workbench",30)
	arena.power.register_load("workbench",100);arena.power.devices["test_battery"]={"id":"test_battery","type":"battery","capacity":100.0,"enabled":true,"watts":0.0,"sequence":1};arena.power.charge=100
	arena.power.devices["test_generator"]={"id":"test_generator","type":"generator","capacity":0.0,"enabled":true,"watts":0.0,"fuel_left":10.0,"heat_per_hour":4.0,"sequence":2}
	arena.advance_calendar(36);var result: Dictionary=durability.finish_battle(true,0,1)
	var report: Dictionary=durability.last_report
	check(result.outcome=="cleared" and report.before.facilities.gate.health==250 and report.after.facilities.gate.health==150,"report records actual before and after gate damage")
	check(report.after.facilities.workbench.health==120 and is_equal_approx(report.after.consumed-report.before.consumed,1),"report records facility and measured electric use")
	check(is_equal_approx(report.after.fuel_heat-report.before.fuel_heat,0.04),"report records actual generator fuel consumption independently of electric use")
	var sanity: float=arena.survival.sanity;arena.ui.open_raid_report();await process_frame
	check(paused and arena.ui.panel.has_node("RaidFacilityLosses") and not arena.ui.is_character_page(),"report opens real paused UI without being mistaken for backpack")
	arena.ui.back();check(not paused and arena.survival.sanity==sanity,"closing report resumes without charging losses again")
	check(durability.finish_battle(true,0,1).is_empty() and durability.last_report==report,"settlement is idempotent and retains immutable report")
	var repairs=arena.repairs;near("gate");var kits: int=arena.bag.count("repair_kit");var clock: float=arena.world_time;var energy: float=arena.survival.energy
	check(repairs.begin("gate") and arena.bag.count("repair_kit")==kits-1,"starting repair locks exactly one backpack kit")
	repairs.advance_job("gate",2.5)
	check(is_equal_approx(repairs.jobs.gate.progress,0.5) and arena.home_site.stations.gate.health==150,"partial repair keeps progress without granting early health")
	paused=true;var progress: float=repairs.jobs.gate.progress;repairs.advance_job("gate",5);check(repairs.jobs.gate.progress==progress,"inventory pause freezes repair")
	paused=false;repairs.advance_job("gate",2.5)
	check(not repairs.jobs.has("gate") and arena.home_site.stations.gate.health==250,"repair restores fixed one hundred health")
	check(is_equal_approx(arena.world_time-clock,600) and is_equal_approx(energy-arena.survival.energy,1),"repair spends ten game minutes and one energy")
	check(not repairs.begin("gate") and arena.bag.count("repair_kit")==kits-1,"full durability rejects without consuming a kit")
	check(report.after.facilities.gate.health==150,"repairing later cannot rewrite previous battle report")
	near("workbench");check(repairs.begin("workbench"),"partially damaged production facility accepts kit")
	repairs.advance_job("workbench",5);check(arena.home_site.stations.workbench.health==150,"less than one hundred missing clamps to maximum")
	durability.begin_battle();durability.hit("workbench",20);durability.finish_battle(true,0,1);near("workbench");assert(repairs.begin("workbench"));repairs.advance_job("workbench",1)
	var count: int=arena.bag.count("repair_kit");clock=arena.world_time
	check(repairs.cancel("workbench") and arena.bag.count("repair_kit")==count+1 and arena.world_time==clock,"cancel refunds kit without refunding elapsed time")
	assert(repairs.begin("workbench"));progress=repairs.jobs.workbench.progress;durability.begin_battle()
	check(repairs.advance_job("workbench",5)==0 and repairs.jobs.workbench.progress==progress,"raid pauses existing repair and retains locked kit")
	check(not repairs.begin("gate"),"raid cannot start repairs")
	durability.hit("workbench",150)
	var scattered:=0
	for entry in arena.drops.entries.values():
		if entry.id=="repair_kit":scattered+=entry.quantity
	check(not repairs.jobs.has("workbench") and scattered==1,"destroying target spills locked repair kit once and clears job")
	check(not repairs.begin("workbench"),"destroyed target cannot be repaired back to life")
	durability.hit("storage",200);var hp: float=arena.health;durability.hit("bed",100)
	durability.finish_battle(false,1,90)
	check(arena.phase=="ended" and durability.last_report.result.outcome=="defeated" and durability.last_report.after.health==hp,"asset defeat report keeps actual player health before run termination")
	arena.ui.open_raid_report();check(arena.ui.panel.has_node("RaidFacilityLosses"),"defeat still permits viewing battle report")
	check(arena.ui.back() and arena.ui.page=="storage" and paused,"Esc returns defeat report to ended page without restarting game")
	arena.free();paused=false;await process_frame;print("REPAIRS AND REPORT: ",checks," checks; failed=",failed);quit(1 if failed else 0)

