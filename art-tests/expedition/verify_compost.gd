extends "res://expedition/verify_brewing.gd"
func tick(seconds: float):
	while seconds>0:
		var amount: float=minf(seconds,3600);arena.survival.hunger=100;arena.survival.water=100;arena.health=100
		arena.advance_calendar(amount);seconds-=amount
func verify():
	await setup();station_id=make("composter",Vector2(600,1200));brewer=arena.homestead.facilities[station_id]
	var planter_id:=make("small_planter",Vector2(720,1200))
	check(arena.home_site.stations[station_id].foot.size==Vector2(24,24) and arena.home_durability.ledger.assets[station_id].maximum==150,"one-tile compost production facility has150 durability")
	check(not arena.power.workers.has(station_id) and brewer.RECIPES.size()==3,"composter has three approved recipes and no power fee")
	check(brewer.accepts("spoiled_food") and brewer.accepts("bone") and not brewer.accepts("potato") and not brewer.accepts("water"),"composter accepts only spoiled food and approved bones")
	clean("COMPOST-001");var now: float=arena.world_time;var energy: float=arena.survival.energy;var fee: float=2*arena.survival.energy_cost_scale()
	check(brewer.approve() and arena.world_time==now and is_equal_approx(arena.survival.energy,energy-fee),"deposit locks input with2 energy and no time jump")
	var locked:=0
	for entry in brewer.left.entries:locked+=int(entry.get("locked",0))
	check(locked==3 and brewer.left.count("spoiled_food")==0 and arena.bag.count("spoiled_food")==0,"three spoiled food cannot be reused while locked")
	check(not brewer.approve() and is_equal_approx(arena.survival.energy,energy-fee),"busy composter rejects duplicate fee")
	brewer.order.advance(100000,arena.survival,arena.advance_calendar)
	check(arena.world_time==now and brewer.order.progress==0,"held work cannot accelerate compost")
	tick(172799);check(brewer.order.state=="working" and arena.bag.count("fertilizer")==0,"no output before two game days")
	tick(1);check(brewer.order.state=="done" and arena.bag.count("fertilizer")==1 and brewer.left.entries.is_empty(),"exact48-hour completion produces one fertilizer")
	tick(3600);check(arena.bag.count("fertilizer")==1,"no repeated output or automatic batch")
	# Explicit planted-state fixture; fertilizer itself is the actual compost output.
	var plant=arena.home_site.stations[planter_id].plants[0];plant.sow(arena.homestead.crop("potato"));near(planter_id)
	check(arena.homestead.start_action(planter_id,0,"fertilize") and arena.bag.count("fertilizer")==0,"actual compost output enters existing fertilizer job once")
	arena.homestead.advance_job(arena.homestead.job_key(planter_id,0),5)
	check(plant.fertilized and not arena.homestead.start_action(planter_id,0,"fertilize"),"completed fertilizer job boosts one crop round without stacking")
	clean("COMPOST-001");fee=2*arena.survival.energy_cost_scale();brewer.approve();brewer.cancel()
	check(brewer.left.count("spoiled_food")==3 and is_equal_approx(arena.survival.energy,100-fee),"cancel returns inputs without refunding deposit")
	check(brewer.approve(),"cancelled inputs can be used for one new explicit batch")
	clean("COMPOST-001");arena.bag.entries.clear();energy=arena.survival.energy
	check(not brewer.approve() and arena.survival.energy==energy,"missing input does not consume energy")
	clean("COMPOST-001");arena.survival.energy=1
	check(not brewer.approve() and arena.bag.count("spoiled_food")==3,"insufficient full fee preserves materials")
	clean("COMPOST-001");brewer.open();await process_frame
	check(paused and brewer.frame.get_node("CraftButton").text=="投料堆肥","real paused menu shows correct compost action")
	check(brewer.frame.get_node("BatchCount").get_child(0).disabled,"single batch cannot be increased")
	brewer.close();brewer.approve();arena.ui.toggle_character();now=arena.world_time;await process_frame
	check(paused and arena.world_time==now,"inventory pause freezes compost calendar");arena.ui.back()
	clean("COMPOST-001");brewer.approve();var previous:=ground("fertilizer");arena.set_phase("field");tick(172800)
	check(arena.bag.count("fertilizer")==0 and ground("fertilizer")==previous+1,"away completion drops fertilizer at home without bag teleport")
	arena.set_phase("home");clean("COMPOST-001");brewer.approve();arena.bag.add("wood",60);previous=ground("fertilizer");tick(172800)
	check(arena.bag.count("fertilizer")==0 and ground("fertilizer")==previous+1,"full bag completion falls to real ground")
	clean("COMPOST-001");brewer.approve();arena.home_site.change_level(1,Vector2(888,710));previous=ground("fertilizer");tick(172800)
	check(arena.bag.count("fertilizer")==0 and ground("fertilizer")==previous+1,"other floor completion stays at facility floor")
	arena.home_site.change_level(0,Vector2(816,1296));clean("COMPOST-001");brewer.approve();var raw_before:=ground("spoiled_food");arena.home_durability.begin_battle();arena.home_durability.hit(station_id,150)
	check(not arena.homestead.facilities.has(station_id) and ground("spoiled_food")==raw_before+3,"destroyed composter unregisters and spills raw input once")
	check(not arena.persistence_enabled,"compost leaves saves off")
	arena.free();paused=false;print("COMPOST: ",checks," checks; failed=",failed);quit(1 if failed else 0)
