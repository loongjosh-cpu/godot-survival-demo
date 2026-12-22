extends "res://expedition/verify_compost.gd"
func verify():
	await setup();arena.raids.enabled=false
	var butcher_id:=make("butcher_table",Vector2(600,1104));station_id=make("composter",Vector2(744,1104));var planter_id:=make("small_planter",Vector2(888,1104))
	brewer=arena.homestead.facilities[station_id];var butcher=arena.homestead.facilities[butcher_id]
	check(brewer.RECIPES.size()==3 and brewer.accepts("bone") and brewer.accepts("spoiled_food") and not brewer.accepts("raw_meat") and not brewer.accepts("carcass_rabbit"),"only approved compost ingredients enabled")
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);arena.bag.entries.clear();arena.bag.add("carcass_rabbit",2,arena.world_time+259200);restore_body();arena.survival.hunger=30;near(butcher_id)
	for i in range(butcher.RECIPES.size()):
		if butcher.RECIPES[i].id=="HUNT-006":butcher.choice=i
	butcher.batch_count=2;check(butcher.approve(),"two actual rabbit carcasses enter butcher")
	butcher.order.advance(15,arena.survival,arena.advance_calendar)
	check(butcher.order.state=="done" and arena.bag.count("bone")==2 and arena.bag.count("raw_meat")==4 and arena.bag.count("leather")==2,"actual slaughter produces two bones with original byproducts")
	for i in range(brewer.RECIPES.size()):
		if brewer.RECIPES[i].id=="COMPOST-003":brewer.choice=i
	near(station_id);restore_body();arena.survival.hunger=30;var now: float=arena.world_time;var energy: float=arena.survival.energy
	check(brewer.approve() and arena.bag.count("bone")==0 and arena.world_time==now and arena.survival.energy==energy-2,"real slaughter bones lock with exact immediate fee and no time jump")
	check(not brewer.approve() and arena.survival.energy==energy-2,"busy compost cannot consume a second fee")
	tick(172799);check(brewer.order.state=="working" and arena.bag.count("fertilizer")==0,"no fertilizer before exact two-day deadline")
	tick(1);check(brewer.order.state=="done" and arena.bag.count("fertilizer")==1 and brewer.left.entries.is_empty(),"two real bones produce exactly one fertilizer")
	var plant=arena.home_site.stations[planter_id].plants[0];plant.sow(arena.homestead.crop("potato"));near(planter_id);restore_body()
	check(arena.homestead.start_action(planter_id,0,"fertilize") and arena.bag.count("fertilizer")==0,"real bone compost output starts fertilizing one plant")
	arena.homestead.advance_job(arena.homestead.job_key(planter_id,0),5)
	check(plant.fertilized and not arena.homestead.start_action(planter_id,0,"fertilize"),"fertilizing completes and cannot stack twice this round")
	clean("COMPOST-003");arena.survival.hunger=30;brewer.approve();tick(3600);brewer.cancel()
	check(brewer.left.count("bone")==2 and is_equal_approx(arena.survival.energy,98),"cancel returns original two bones without refunding deposit")
	clean("COMPOST-003");arena.bag.entries.clear();arena.bag.add("bone",1);arena.bag.add("spoiled_food",1);energy=arena.survival.energy;now=arena.world_time
	check(not brewer.approve() and arena.bag.count("bone")==1 and arena.bag.count("spoiled_food")==1 and arena.survival.energy==energy and arena.world_time==now,"one bone and one spoiled food cannot mix or partially reserve")
	clean("COMPOST-003");arena.survival.energy=1
	check(not brewer.approve() and arena.bag.count("bone")==2 and brewer.left.entries.is_empty(),"insufficient energy does not take bones")
	clean("COMPOST-003");brewer.approve();brewer.open();await process_frame;now=arena.world_time;await process_frame
	check(paused and arena.world_time==now and brewer.frame.get_node("CraftButton").text=="取消堆肥","paused actual compost page freezes background calendar");brewer.close()
	clean("COMPOST-003");brewer.approve();var deadline: float=brewer.order.deadline;arena.home_site.stations[station_id].maintenance=true;tick(3600)
	check(brewer.order.deadline==deadline+3600 and brewer.order.state=="working","facility maintenance pauses bone compost")
	arena.home_site.stations[station_id].maintenance=false;tick(172800)
	check(arena.bag.count("fertilizer")==1 and brewer.order.state=="done","bone compost resumes after maintenance")
	var previous:=ground("fertilizer");tick(172800)
	check(arena.bag.count("fertilizer")==1 and ground("fertilizer")==previous,"finished compost never automatically repeats")
	clean("COMPOST-003");brewer.approve();arena.set_phase("field");previous=ground("fertilizer");tick(172800)
	check(arena.bag.count("fertilizer")==0 and ground("fertilizer")==previous+1,"offsite completion remains on home ground")
	arena.set_phase("home");clean("COMPOST-003");brewer.approve();while arena.bag.add("paper",1)==0:pass
	previous=ground("fertilizer");tick(172800);check(ground("fertilizer")==previous+1 and arena.bag.count("fertilizer")==0,"full bag delivers fertilizer to ground once")
	clean("COMPOST-003");brewer.approve();arena.home_site.change_level(1,Vector2(888,710));previous=ground("fertilizer");tick(172800)
	check(ground("fertilizer")==previous+1 and arena.bag.count("fertilizer")==0,"other floor output does not teleport to bag")
	arena.home_site.change_level(0,Vector2(816,1296));clean("COMPOST-003");brewer.approve();var bones:=ground("bone");arena.home_durability.begin_battle();arena.home_durability.hit(station_id,150)
	check(not arena.homestead.facilities.has(station_id) and ground("bone")==bones+2,"enemy destroys compost and spills two locked bones once")
	check(not arena.persistence_enabled,"test saves stay disabled")
	arena.free();paused=false;print("BONE COMPOST: ",checks," checks; failed=",failed);quit(1 if failed else 0)
