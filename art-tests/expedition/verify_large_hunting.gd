extends "res://expedition/verify_hunting.gd"
func clear_ui():
	close_notice();arena.ui.menu_open=false;arena.ui.sync_pause();paused=false
func ground_count(item: String,source: String="") -> int:
	var count:=0
	for e in arena.drops.entries.values():
		if e.id==item and (source=="" or e.source==source):count+=int(e.quantity)
	return count
func capture(id: String,pick: float,egg:=.99):
	var hunt=arena.hunting;hunt.traps[id].records.clear()
	var day: int=hunt.traps[id].last_day+1
	values=[0,pick,egg];arena.world_time=day*86400.0;hunt.advance(arena.world_time-1,arena.world_time)
func verify():
	await setup();arena.raids.enabled=false
	arena.raids.gate_open=true;arena.raids.apply_gate()
	var hunt=arena.hunting;hunt.random_value=supply_roll
	var spec: Dictionary=arena.construction.spec("large_hunting_trap")
	check(int(spec.inputs.iron)==2 and int(spec.inputs.parts)==2 and spec.minutes==15 and spec.energy==2 and int(spec.footprint[0])==1 and int(spec.footprint[1])==1,"large trap retains approved build cost/time/footprint")
	for point in [Vector2(600,1104),Vector2(600,1440),Vector2(600,1488),Vector2(840,1464),Vector2(432,1464),Vector2(1224,1464)]:
		check(arena.construction.placement_issue(spec,point)!="","reject illegal band or gate point "+str(point))
	for floor_index in [-1,1]:check(arena.construction.placement_issue(spec,Vector2(600,1464),"",floor_index)!="","reject other floor "+str(floor_index))
	if arena.construction.placement_issue(spec,Vector2(600,1464))!="":arena.free();quit(1);return
	check(true,"south fence first legal row accepts trap")
	for x in range(456,1224,24):
		if x>=792 and x<960:continue
		check(arena.construction.placement_issue(spec,Vector2(x,1464))=="","legal band tile preserves access "+str(x))
	# Exercise real escrow and cancellation before the completed instance.
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);arena.bag.entries.clear();arena.bag.add("iron",2)
	check(not arena.construction.begin("large_hunting_trap",Vector2(600,1464)) and arena.bag.count("iron")==2,"missing parts reject large trap without partial charge")
	arena.bag.add("parts",2)
	check(arena.construction.begin("large_hunting_trap",Vector2(600,1464)) and arena.bag.count("iron")==0 and arena.bag.count("parts")==0,"large trap reserves exact full material set")
	var project: String=arena.construction.projects.keys()[0];near(project)
	await key(true);arena.construction.advance(1)
	check(arena.construction.projects[project].progress>0,"real held E advances large-trap construction")
	var progress: float=arena.construction.projects[project].progress;arena.player.velocity=Vector2(1,0);arena.construction.advance(1)
	check(arena.construction.projects[project].progress==progress,"movement pauses large-trap construction")
	arena.player.velocity=Vector2.ZERO;await key(false);arena.construction.advance(1)
	check(arena.construction.projects[project].progress==progress,"releasing E pauses large-trap construction")
	check(not hunt.traps.has(project),"unfinished large trap never participates in capture")
	check(arena.construction.cancel(project) and arena.bag.count("iron")==2 and arena.bag.count("parts")==2 and not hunt.traps.has(project),"cancel refunds escrow without active capture lifecycle")
	var id: String=make("large_hunting_trap",Vector2(600,1464));var butcher: String=make("butcher_table",Vector2(744,1104))
	check(hunt.is_large(id) and hunt.traps.has(id) and arena.home_site.stations[id].max_health==150,"real build registers large capture pool and production durability")
	check(hunt.traps[id].records.is_empty(),"construction never immediately captures")
	var total:=0;var big:=0;var small:=0
	var sizes={"rat":Vector2i(1,1),"rabbit":Vector2i(1,2),"pigeon":Vector2i(1,1),"pheasant":Vector2i(1,2),"duck":Vector2i(1,2),"squirrel":Vector2i(1,1),"frog":Vector2i(1,1),"snake":Vector2i(1,2),"weasel":Vector2i(1,2),"badger":Vector2i(2,2),"goat":Vector2i(3,2),"boar":Vector2i(3,2),"deer":Vector2i(4,2)}
	for animal in hunt.ANIMALS.data:
		total+=animal.large_weight
		if animal.body=="large":big+=animal.large_weight
		else:small+=animal.large_weight
		var info: Dictionary=arena.Items.info(animal.carcass)
		check(info.size==sizes[animal.id] and info.stack==1 and info.shelf_days==3,"approved corpse size/shelf/stack "+animal.id)
	check(total==100 and big==40 and small==60,"mixed weights conserve exact forty/sixty split")
	# Follow exported catalogue order, testing the middle and left edge of each interval.
	var cursor:=0.0
	for animal in hunt.ANIMALS.data:
		for pick in [cursor/100,(cursor+float(animal.large_weight)*.5)/100]:
			capture(id,pick)
			check(hunt.records(id)[0].id==animal.carcass,"mixed pool directly yields collectible "+animal.id+" at "+str(pick))
		cursor+=float(animal.large_weight)
	# Success threshold and duplicate midnight processing.
	hunt.traps[id].records.clear();var day: int=hunt.traps[id].last_day+1;values=[.15,.01];arena.world_time=day*86400.0;hunt.advance(arena.world_time-1,arena.world_time)
	check(hunt.records(id).is_empty() and values.size()==1,"fifteen percent threshold fails without species reroll")
	values=[.149999,.999999];day+=1;arena.world_time=day*86400.0;hunt.advance(arena.world_time-1,arena.world_time)
	check(hunt.records(id)[0].id=="carcass_deer","below success threshold and upper species endpoint select deer")
	var rolls: int=hunt.traps[id].rolls;hunt.advance(arena.world_time-1,arena.world_time)
	check(hunt.traps[id].rolls==rolls,"same midnight never captures twice")
	var payload: Array=hunt.records(id);var freshness: float=payload[0].expires_at
	hunt.advance(arena.world_time,arena.world_time+86400)
	check(hunt.traps[id].rolls==rolls and hunt.records(id)==payload,"occupied large trap neither rerolls nor escapes after twenty-four hours")
	near(id);arena.survival.calendar=arena.world_time;arena.survival.resolve_time();restore_body();arena.bag.entries.clear();var energy: float=arena.survival.energy;var clock: float=arena.world_time
	await key(true);await key(false)
	var collected: bool=hunt.records(id).is_empty()
	check(collected and arena.bag.count("carcass_deer")==1 and is_equal_approx(arena.survival.energy,energy-arena.survival.energy_cost_scale()) and arena.world_time==clock,"large deer pickup needs no combat and uses base-one energy with existing modifiers and no time")
	check(arena.bag.entries[0].expires_at==freshness,"pickup preserves capture freshness")
	# Cross-system end to end: captured deer uses unchanged table recipe.
	near(butcher);var panel=arena.homestead.facilities[butcher];panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="HUNT-013")[0])
	check(panel.approve(),"captured eight-cell deer enters ordinary butcher preparation")
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("raw_meat")==7 and arena.bag.count("leather")==3 and arena.bag.count("bone")==4 and arena.bag.count("antler")==1,"captured deer retains exact original butcher outputs")
	# Bird bonus shares pool rules. Pigeon occupies [20,27) percent in catalogue order.
	capture(id,.22,.199999);check(hunt.records(id).size()==2 and hunt.records(id)[1].id=="egg","mixed-pool birds retain egg bonus")
	capture(id,.22,.2);check(hunt.records(id).size()==1,"egg threshold does not change")
	capture(id,.9);near(id);clear_ui()
	var manager=arena.maintenance
	check(not manager.begin(id,"move",Vector2(648,1464),0),"occupied large trap cannot be moved");clear_ui()
	check(not manager.begin(id,"demolish"),"occupied large trap cannot be demolished");clear_ui()
	# Unsafe delivery preserves corpse and energy; full bag safely spills real large corpse.
	arena.bag.entries.clear()
	while arena.bag.add("paper",1)==0:pass
	payload=hunt.records(id);energy=arena.survival.energy
	arena.home_site.stations["_blocked_floor"]={"id":"_blocked_floor","floor":0,"enabled":true,"foot":Rect2(0,0,1728,1920)}
	check(not hunt.collect(id) and hunt.records(id)==payload and arena.survival.energy==energy,"unsafe delivery is atomic");arena.home_site.stations.erase("_blocked_floor");clear_ui()
	var corpse: String=payload[0].id;var before:=ground_count(corpse)
	check(hunt.collect(id) and ground_count(corpse)==before+1,"full bag safely spills one large carcass")
	check(not hunt.collect(id) and ground_count(corpse)==before+1,"repeated pickup never duplicates")
	near(id);arena.bag.entries.clear();arena.bag.add("repair_kit",1);restore_body()
	arena.home_site.stations[id].health=100;arena.home_durability.ledger.assets[id].health=100
	check(arena.repairs.begin(id),"damaged large trap starts normal repair")
	var repair_day: int=hunt.traps[id].last_day;values=[0,.99];arena.world_time=(repair_day+1)*86400.0;hunt.advance(repair_day*86400.0,arena.world_time)
	check(hunt.records(id).is_empty() and values.size()==2,"repair skips capture without consuming a roll")
	check(arena.repairs.cancel(id),"repair cancellation returns locked kit through existing delivery")
	near(id);check(manager.begin(id,"move",Vector2(648,1464),0),"empty trap allows approved move")
	var state= hunt.traps[id];var last: int=state.last_day
	values=[0,.9];arena.world_time=(last+1)*86400;hunt.advance(last*86400,arena.world_time)
	check(state.records.is_empty() and state.last_day==last+1,"maintenance skips midnight without deferred capture")
	manager.progress(id,5);check(not manager.jobs.has(id) and arena.home_site.stations[id].foot.position==Vector2(648,1464),"empty trap move preserves instance and capture calendar")
	capture(id,.99);var captured: float=hunt.traps[id].captured_at
	arena.world_time=captured+259200;hunt.advance(captured,arena.world_time)
	check(hunt.records(id)[0].id=="spoiled_food" and hunt.traps[id].rolls>0,"uncollected large catch spoils after three days and stays occupied")
	var saved: int=hunt.traps[id].last_day;paused=true;hunt.advance(arena.world_time,arena.world_time+86400);check(hunt.traps[id].last_day==saved,"pause freezes large trap calendar");paused=false
	capture(id,.99);near(id);payload=hunt.records(id);before=ground_count("carcass_deer","destroyed_facility");arena.home_durability.ledger.live=true
	check(not hunt.collect(id),"raid blocks pickup");clear_ui()
	arena.home_durability.hit(id,999)
	check(not hunt.traps.has(id) and ground_count("carcass_deer","destroyed_facility")==before+1,"enemy destruction scatters pending deer once and removes lifecycle")
	arena.home_durability.hit(id,999)
	check(ground_count("carcass_deer","destroyed_facility")==before+1,"repeated damage never duplicates destroyed content")
	check(not arena.persistence_enabled,"large trap keeps prototype saves disabled")
	arena.free();paused=false;await process_frame;print("LARGE HUNTING: ",checks," checks; failed=",failed);quit(1 if failed else 0)
