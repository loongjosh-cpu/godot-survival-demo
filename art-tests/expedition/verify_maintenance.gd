extends "res://expedition/verify_home_raid.gd"
func ground_count(item: String) -> int:
	var amount:=0
	for entry in arena.drops.entries.values():
		if entry.id==item:amount+=int(entry.quantity)
	return amount
func clear_dialog():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	arena.ui.menu_open=false;arena.ui.sync_pause()
func verify():
	await setup();arena.raids.enabled=false;arena.weather=GrowthWeather.new();arena.weather.force("clear",false);var manager=arena.maintenance;var home=arena.home_site
	check(not manager.eligible("bed") and not manager.eligible("gate") and not manager.eligible("storage"),"initial fixed facilities do not become movable from inferred recipes")
	var id: String=make("wood_box",Vector2(600,1080));near(id);var station: Dictionary=home.stations[id]
	station.grid.add("potato",1,arena.world_time+10000);var original_grid=station.grid;var original_sprite=station.sprite;var original_body=station.body
	station.health=25.0;arena.home_durability.ledger.assets[id].health=25.0
	var original: Vector2=station.position;arena.survival.energy=0;var clock: float=arena.world_time
	check(manager.begin(id,"move",Vector2(744,1080),0),"moving starts at zero energy")
	manager.progress(id,2.5)
	check(station.position==original and original_body.position==station.foot.get_center() and manager.jobs[id].progress==0.5,"half move retains original collision and position")
	check(arena.survival.energy==0 and arena.world_time==clock+300,"half move charges five game minutes and no energy")
	paused=true;var progress: float=manager.jobs[id].progress;check(manager.progress(id,10)==0 and manager.jobs[id].progress==progress,"menu pause freezes maintenance")
	paused=false;manager.cancel(id);check(station.position==original and not station.maintenance and station.grid==original_grid and arena.world_time==clock+300,"cancel retains inventory and position without refunding spent time")
	check(manager.begin(id,"move",Vector2(744,1080),0),"cancelled move can be restarted")
	manager.progress(id,5)
	check(not manager.jobs.has(id) and station.foot.position==Vector2(744,1080),"full move commits destination once")
	check(station.grid==original_grid and station.sprite==original_sprite and station.body==original_body and station.grid.count("potato")==1,"move preserves original objects instead of recreating contents")
	check(station.health==25 and arena.home_durability.ledger.assets[id].health==25,"move cannot repair durability")
	check(float(station.grid.entries[0].expires_at)==clock+10000,"moving does not reset item freshness")
	near(id);check(manager.begin(id,"move",Vector2(744,720),1),"cross-floor move validates from target entrance")
	manager.progress(id,5)
	check(station.floor==1 and station.body.get_meta("floor")==1 and station.sprite.get_parent()==home.levels[1] and station.body.get_parent()==home.levels[1],"cross-floor visual and real collider migrate together")
	check(station.body.collision_layer==0 and not manager.jobs.has(id),"offscreen destination collider is disabled on source floor")
	home.level=1;home.refresh();near(id);check(station.body.collision_layer==1,"moved collider activates only on destination floor")
	var before_wood:=ground_count("wood");var before_potato:=ground_count("potato");var expected_wood:=floori(float(station.build_spec.inputs.wood)*0.5)
	check(manager.begin(id,"demolish"),"demolition starts from destination floor")
	manager.progress(id,5)
	check(not home.stations.has(id) and not arena.home_durability.ledger.assets.has(id),"demolition removes world and defense ledger identity")
	check(ground_count("wood")==before_wood+expected_wood and ground_count("potato")==before_potato+1,"demolition refunds floored construction materials and real contents once")
	check(not manager.finish(id) and ground_count("wood")==before_wood+expected_wood,"repeated completion cannot duplicate refunds")
	home.level=0;home.refresh()
	var planter: String=make("small_planter",Vector2(600,1200));near(planter)
	var plant=home.stations[planter].plants[0];plant.sow(arena.homestead.crop("potato"));plant.growth=plant.target();plant.water_until=arena.world_time+86400
	var crop_count:=ground_count("potato");var seed_count:=ground_count("seeds");var yield_count: int=plant.crop.yield_count
	arena.power.mount(planter);var lamp=arena.power.lamps[planter].sprite
	check(manager.begin(planter,"move",Vector2(744,1200),0),"planted facility can move with attached lamp")
	var growth: float=plant.growth;manager.progress(planter,5)
	check(plant.growth==growth and arena.power.lamps[planter].sprite==lamp and lamp.position==home.stations[planter].position+Vector2(18,-4),"plants and lamp keep identity and attachment offset")
	near(planter);manager.begin(planter,"demolish");manager.progress(planter,5)
	check(ground_count("potato")==crop_count+yield_count and ground_count("seeds")==seed_count+1,"mature plants spill normal harvest and returned seed")
	check(not arena.power.lamps.has(planter) and not home.stations.has(planter),"demolition removes lamp without leaving powered orphan")
	planter=make("small_planter",Vector2(600,1200));near(planter);home.stations[planter].plants[0].sow(arena.homestead.crop("potato"))
	seed_count=ground_count("seeds");manager.begin(planter,"demolish");manager.progress(planter,5)
	check(ground_count("seeds")==seed_count,"immature crop gives no free seed refund")
	var shared: String=make("shared_shelf",Vector2(600,1200));near(shared);home.stations[shared].grid.add("iron",1)
	manager.begin(shared,"move",Vector2(744,1200),0)
	var shared_visible:=false
	for source in arena.construction.shared_sources():
		if source.grid==home.stations[shared].grid:shared_visible=true
	check(not shared_visible,"maintenance shared warehouse is excluded from automatic material sources")
	manager.cancel(shared);shared_visible=false
	for source in arena.construction.shared_sources():
		if source.grid==home.stations[shared].grid:shared_visible=true
	check(shared_visible,"cancel restores the same shared warehouse")
	var a: String=make("small_battery",Vector2(888,1104));var b: String=make("small_battery",Vector2(1008,1104));near(a)
	arena.power.charge=1000;check(manager.begin(a,"move",Vector2(888,1200),0),"battery move starts with shared charge")
	check(arena.power.charge==500 and manager.jobs[a].reserve==500 and arena.power.capacity()==2000,"battery isolates capacity-proportional energy and disables its capacity")
	manager.cancel(a);check(arena.power.charge==1000 and arena.power.capacity()==4000,"cancel returns quarantined energy without duplication")
	arena.power.charge=1000;manager.begin(a,"demolish");manager.progress(a,5)
	check(arena.power.charge>990 and arena.power.charge<=1000 and arena.power.capacity()==2000,"battery demolition retains charge within surviving capacity rather than arbitrarily discarding its share")
	var generator: String=make("small_generator",Vector2(1128,1104));near(generator);var device: Dictionary=arena.power.devices[generator]
	device.enabled=true;device.fuel_left=10;device.fuel_id="charcoal"
	manager.begin(generator,"move",Vector2(1128,1200),0);manager.progress(generator,5)
	check(device.fuel_left==10 and device.enabled,"moving generator preserves switch and fuel without burning while suspended")
	near(generator);var fuel_count:=ground_count("charcoal");manager.begin(generator,"demolish");manager.progress(generator,5)
	check(ground_count("charcoal")==fuel_count+1,"unused complete fuel drops as one existing item")
	var brewer_id: String=make("brewer",Vector2(840,1296));near(brewer_id);var panel=arena.homestead.facilities[brewer_id]
	var recipe: Dictionary=panel.RECIPES[0]
	for item in recipe.inputs:panel.left.add(item,recipe.inputs[item])
	panel.order=panel.create_order();panel.order.configure(recipe,1,panel.left,arena.bag);panel.order.deliver=panel.deliver_outputs
	assert(panel.order.begin_unit());panel.order.start_at(arena.world_time)
	var deadline: float=panel.order.deadline;var locked: Dictionary=recipe.inputs.duplicate(true);var locked_entries: Array=panel.left.entries.duplicate(true)
	manager.begin(brewer_id,"move",Vector2(1008,1296),0);manager.progress(brewer_id,5)
	check(panel.order.deadline==deadline+600 and panel.order.progress==0 and panel.left.entries==locked_entries,"background batch pauses its production clock while retaining exact locked inputs")
	var old_order=panel.order
	near(brewer_id);var total_inputs:=0
	for item in locked:total_inputs+=ground_count(item)
	manager.begin(brewer_id,"demolish");manager.progress(brewer_id,5)
	var refunded_inputs:=0
	for item in locked:refunded_inputs+=ground_count(item)
	check(refunded_inputs==total_inputs+recipe.inputs.values().reduce(func(x,y):return x+y,0),"unfinished background materials drop once without a phantom output")
	check(old_order.state=="cancelled" and panel.left.entries.is_empty(),"orphan background order and inventory are invalidated before deferred node deletion")
	check(not arena.homestead.facilities.has(brewer_id),"demolished background panel is removed from calendar dispatch")
	var block: String=make("wood_box",Vector2(600,1080));near(block);arena.home_durability.ledger.live=true
	check(not manager.begin(block,"move",Vector2(744,1080),0) and not manager.jobs.has(block),"battle forbids starting maintenance")
	arena.home_durability.ledger.live=false;clear_dialog();near(block);manager.begin(block,"move",Vector2(744,1080),0);manager.progress(block,2)
	var partial: float=manager.jobs[block].progress;arena.home_durability.ledger.live=true
	check(manager.progress(block,5)==0 and manager.jobs[block].progress==partial,"battle interrupts maintenance while preserving partial progress")
	arena.home_durability.hit(block,999);check(not manager.jobs.has(block),"enemy destruction invalidates maintenance without a dangling reservation")
	arena.home_durability.ledger.live=false;clear_dialog()
	var partial_generator: String=make("small_generator",Vector2(1128,1104));near(partial_generator)
	arena.power.devices[partial_generator].fuel_left=4.0;arena.power.devices[partial_generator].fuel_id="charcoal"
	var charcoal_before:=ground_count("charcoal");manager.begin(partial_generator,"demolish");manager.progress(partial_generator,5)
	check(ground_count("charcoal")==charcoal_before,"partially consumed fuel is not recreated as a whole item")
	var untouched: String=make("wood_box",Vector2(600,1080));near(untouched)
	check(not manager.begin(untouched,"move",Vector2(432,336),0) and not manager.jobs.has(untouched),"wall-overlapping destination rejects before reserving facility")
	clear_dialog();near(untouched)
	var blocker: String=make("wood_box",Vector2(744,1080));near(untouched)
	check(not manager.begin(untouched,"move",Vector2(744,1080),0),"occupied destination rejects without deleting either facility")
	clear_dialog();var source_grid=home.stations[untouched].grid;source_grid.add("iron",1)
	var iron_before:=ground_count("iron");manager.begin(untouched,"demolish");manager.progress(untouched,2);manager.cancel(untouched)
	check(home.stations.has(untouched) and source_grid.count("iron")==1 and ground_count("iron")==iron_before,"cancelled demolition never emits contents or construction refund")
	var saved_health: Dictionary={}
	for key in arena.home_durability.ledger.assets:
		saved_health[key]=arena.home_durability.ledger.assets[key].health
		if key!=untouched:arena.home_durability.ledger.assets[key].health=0
	check(not manager.begin(untouched,"demolish") and not manager.jobs.has(untouched),"last internal asset demolition is forbidden")
	for key in saved_health:arena.home_durability.ledger.assets[key].health=saved_health[key]
	clear_dialog();near(untouched);manager.confirm_demolish(untouched)
	check(arena.ui.active_dialog is ConfirmationDialog and arena.ui.active_dialog.ok_button_text=="拆除" and paused,"destructive action has explicit Chinese confirmation before reservation")
	arena.ui.back();check(not manager.jobs.has(untouched),"cancel confirmation leaves facility unreserved")
	clear_dialog();manager.open();await process_frame
	check(paused and arena.ui.panel.has_node("ManagedFacilities"),"management opens a real paused facility list")
	clear_dialog();var fridge: String=make("fridge",Vector2(600,1296));near(fridge);arena.power.charge=1000;arena.power.dispatch(arena.world_time)
	var fresh_until: float=arena.world_time+1000;home.stations[fridge].grid.add("potato",1,fresh_until)
	check(arena.power.powered(fridge),"fridge has power before maintenance")
	manager.begin(fridge,"move",Vector2(744,1296),0);manager.progress(fridge,5)
	check(float(home.stations[fridge].grid.entries[0].expires_at)==fresh_until,"suspended refrigeration does not grant preservation during moving time")
	arena.advance_calendar(60)
	check(is_equal_approx(float(home.stations[fridge].grid.entries[0].expires_at),fresh_until+48),"refrigeration resumes with actual powered interval after move")
	var growing: String=make("small_planter",Vector2(888,1200));near(growing);var growing_plant=home.stations[growing].plants[0]
	growing_plant.sow(arena.homestead.crop("potato"));growing_plant.water_until=arena.world_time+86400
	manager.begin(growing,"move",Vector2(960,1200),0);manager.progress(growing,5)
	check(growing_plant.growth==0,"immature crop growth stops while facility is being moved")
	arena.advance_calendar(60);check(growing_plant.growth>0,"same plant resumes actual growth after move; climate=%s time=%s" % [arena.homestead.climate(home.stations[growing],arena.world_time),arena.world_time])
	var b_health: float=home.stations[b].health;arena.power.charge=1000;near(b);manager.begin(b,"move",Vector2(1008,1200),0)
	var total_before: float=arena.power.charge+manager.jobs[b].reserve;manager.cancel(b)
	check(arena.power.charge==total_before and home.stations[b].health==b_health,"reserved energy recovery does not duplicate energy or heal battery")
	near(growing);var prior_position: Vector2=home.stations[growing].position;manager.begin(growing,"move",Vector2(888,1296),0)
	home.stations["test_destination_blocker"]={"id":"test_destination_blocker","floor":0,"foot":Rect2(888,1296,24,24),"enabled":true}
	manager.progress(growing,5)
	check(manager.jobs.has(growing) and home.stations[growing].position==prior_position and is_instance_valid(arena.ui.active_dialog),"commit revalidates destination and keeps original when newly obstructed")
	clear_dialog();home.stations.erase("test_destination_blocker");check(manager.finish(growing),"completed move can commit after obstruction is removed without restarting work")
	near(untouched);manager.begin(untouched,"demolish");var contents_before:=ground_count("iron")
	check(not manager.finish(untouched),"unfinished maintenance cannot bypass required work time through direct completion")
	manager.jobs[untouched].progress=1.0
	home.stations["test_no_ground"]={"id":"test_no_ground","floor":0,"foot":Rect2(400,300,1000,1400),"enabled":true}
	check(not manager.finish(untouched) and home.stations.has(untouched) and source_grid.count("iron")==1 and ground_count("iron")==contents_before,"no safe ground aborts demolition atomically without losing or duplicating contents")
	clear_dialog();home.stations.erase("test_no_ground");manager.cancel(untouched)
	var second_battery: String=make("small_battery",Vector2(888,1104));near(b);arena.power.charge=1000
	manager.begin(b,"move",Vector2(1008,1200),0);near(second_battery);manager.begin(second_battery,"move",Vector2(888,1200),0)
	check(arena.power.charge==0 and manager.jobs[b].reserve+manager.jobs[second_battery].reserve==1000,"two concurrent paused batteries isolate one pool without duplication")
	manager.cancel(b);near(b);manager.begin(b,"demolish");manager.progress(b,5)
	check(arena.power.charge==0 and manager.jobs[second_battery].reserve==1000,"removing one battery preserves shared energy in remaining temporarily isolated capacity")
	manager.cancel(second_battery);check(arena.power.charge==1000 and arena.power.capacity()==2000,"cancel order cannot destroy shared energy that still fits physical capacity")
	var waiting: String=make("brewer",Vector2(1128,1296));near(waiting);var waiting_panel=arena.homestead.facilities[waiting]
	var waiting_recipe: Dictionary=waiting_panel.RECIPES[0]
	for item in waiting_recipe.inputs:waiting_panel.left.add(item,waiting_recipe.inputs[item])
	waiting_panel.order=waiting_panel.create_order();waiting_panel.order.configure(waiting_recipe,1,waiting_panel.left,arena.bag)
	var deliveries: Array=[0]
	waiting_panel.order.deliver=func(_outputs):deliveries[0]+=1;return false
	assert(waiting_panel.order.begin_unit());waiting_panel.order.started_at=arena.world_time-43200;waiting_panel.order.deadline=arena.world_time;waiting_panel.order.progress=1
	waiting_panel.order.finish_unit();manager.begin(waiting,"move",Vector2(1008,1320),0);manager.progress(waiting,5)
	check(deliveries[0]==1 and waiting_panel.order.state=="working","maintenance does not retry a completed-but-blocked background delivery")
	manager.cancel(waiting);arena.advance_calendar(1);check(deliveries[0]==2,"blocked delivery retries only after maintenance ends")
	waiting_panel.order.cancel();waiting_panel.left.entries.clear()
	for item in waiting_recipe.inputs:waiting_panel.left.add(item,waiting_recipe.inputs[item])
	waiting_panel.order=waiting_panel.create_order();waiting_panel.order.configure(waiting_recipe,1,waiting_panel.left,arena.bag);waiting_panel.order.deliver=waiting_panel.deliver_outputs;assert(waiting_panel.order.begin_unit());waiting_panel.order.start_at(arena.world_time)
	waiting_panel.left.entries[0].expires_at=arena.world_time+300;near(waiting);manager.begin(waiting,"move",Vector2(1128,1368),0);manager.progress(waiting,5)
	check(waiting_panel.order.state=="cancelled" and waiting_panel.left.totals().has("spoiled_food"),"raw-food expiry remains real while production clock is suspended")
	check(not arena.persistence_enabled,"maintenance preserves test save policy")
	arena.free();paused=false;await process_frame;print("FACILITY MAINTENANCE: ",checks," checks; failed=",failed);quit(1 if failed else 0)
