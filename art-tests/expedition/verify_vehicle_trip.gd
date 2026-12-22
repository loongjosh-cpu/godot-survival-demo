extends "res://expedition/verify_garage.gd"
func cargo_count(car: String,id: String) -> int:return arena.garage.trunk(car).count(id)
func depart_ready(id: String):
	close_notice();arena.ui.menu_open=false;arena.ui.page="departure";arena.player.position=arena.home_site.ARRIVAL;restore_body();arena.garage.choose(id)
func verify():
	await setup();arena.raids.enabled=false
	var work=arena.garage
	supply("repair");work.begin_recipe("repair");complete()
	make("large_battery",Vector2(720,1104));arena.power.charge=4000
	for id in ["motorcycle","gas_car","electric_car"]:
		supply(id);check(work.begin_recipe(id),"manufacture "+id);complete()
	near("garage");arena.bag.entries.clear();arena.bag.add("alcohol",3)
	check(work.load_fuel("motorcycle","alcohol") and work.vehicles.motorcycle.fuel_left==30,"motorcycle loads one whole alcohol")
	check(not work.load_fuel("motorcycle","gasoline") and work.vehicles.motorcycle.fuel_left==30,"fuel kind cannot change while remainder exists");close_notice()
	check(not work.load_fuel("motorcycle","charcoal"),"charcoal is rejected");close_notice()
	check(work.load_fuel("motorcycle","alcohol") and work.vehicles.motorcycle.fuel_left==60,"same fuel appends without replacing remainder")
	check(work.unload_fuel("motorcycle") and work.vehicles.motorcycle.fuel_left==30,"whole untouched portion can unload")
	arena.bag.entries.clear()
	for row in range(arena.bag.rows):
		for column in range(arena.bag.columns):arena.bag.add_at("paper",3,column,row)
	check(not work.unload_fuel("motorcycle") and work.vehicles.motorcycle.fuel_left==30,"full bag leaves whole vehicle fuel untouched");close_notice();arena.bag.entries.clear()
	for car in ["motorcycle","gas_car"]:
		for id in work.FUELS:
			work.vehicles[car].fuel_left=0;work.vehicles[car].fuel_id="";arena.bag.entries.clear();arena.bag.add(id,1)
			check(work.load_fuel(car,id) and work.vehicles[car].fuel_left==work.FUELS[id],car+" accepts "+id)
	work.vehicles.motorcycle.fuel_left=30;work.vehicles.motorcycle.fuel_id="alcohol"
	arena.bag.entries.clear();var shared=arena.grid_for_store();shared.add("alcohol",1);arena.sync_store(-1)
	check(work.load_fuel("motorcycle","alcohol") and shared.count("alcohol")==0,"vehicle loading uses real shared fuel when backpack is empty")
	check(work.unload_fuel("motorcycle") and work.vehicles.motorcycle.fuel_left==30,"shared fuel can unload without duplicating vehicle reserve")
	work.choose("motorcycle");check(work.energy_fee()==15,"motorcycle pays base three-hour distance")
	depart_ready("motorcycle");var energy: float=arena.survival.energy;var clock: float=arena.world_time;arena.deploy()
	check(arena.phase=="field" and arena.world_time-clock==5400 and work.vehicles.motorcycle.fuel_left==15,"motorcycle actual trip charges fuel once and scales travel time")
	check(arena.survival.energy<energy,"motorcycle actual trip charges energy")
	clock=arena.world_time;energy=arena.survival.energy;arena.extract()
	check(arena.phase=="home" and arena.world_time-clock==5400 and arena.survival.energy==energy and work.vehicles.motorcycle.fuel_left==15,"motorcycle return charges only time")
	near("garage");check(not work.unload_fuel("motorcycle") and work.vehicles.motorcycle.fuel_left==15,"partial fuel cannot regenerate a full item");close_notice()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);arena.bag.entries.clear();arena.bag.add("diesel",1)
	work.vehicles.gas_car.fuel_left=0;work.vehicles.gas_car.fuel_id=""
	check(work.load_fuel("gas_car","diesel") and work.vehicles.gas_car.fuel_left==40,"oil car accepts diesel")
	work.vehicles.gas_car.economy=2;work.choose("gas_car")
	check(is_equal_approx(work.energy_fee(),15.75),"level two economy applies once to original distance fuel cost")
	var grid=work.trunk("gas_car");check(grid.columns==4 and grid.rows==4,"initial car trunk is four by four")
	work.vehicles.gas_car.trunk=1;grid=work.trunk("gas_car");check(grid.columns==4 and grid.rows==5,"first upgrade has twenty cells")
	work.vehicles.gas_car.trunk=2;grid=work.trunk("gas_car");check(grid.columns==5 and grid.rows==5,"second upgrade has twenty-five cells")
	arena.bag.add("wood",3);work.open_cargo("gas_car");await process_frame
	check(paused and arena.ui.page=="trunk" and arena.ui.store_board!=null,"real home trunk renders native inventory and pauses")
	check(arena.transfer_from_bag(0,1) and cargo_count("gas_car","wood")==1,"home trunk supports single item transfer")
	check(arena.transfer_from_store("wood") and cargo_count("gas_car","wood")==0,"home trunk withdraw returns same item")
	grid.add("wood",3);grid.add("filter_module",1,-1,{"filter_uses":4});grid.add("carrot",1,arena.world_time+1000)
	arena.bag.entries.clear()
	check(work.trunk("electric_car").entries.is_empty(),"cars own independent trunks")
	var snapshot: Array=grid.entries.duplicate(true);var store_before: Dictionary=arena.grid_for_store().totals().duplicate(true)
	work.expire_cargo(arena.world_time)
	check(grid.entries==snapshot,"opening and inspecting cargo does not change state")
	var clock_pause: float=arena.world_time;await process_frame;await process_frame
	check(arena.world_time==clock_pause,"open trunk pauses world calendar")
	check(arena.grid_for_store().totals()==store_before,"trunk transfers do not alter shared warehouse")
	arena.player.position+=Vector2(200,0);check(not arena.accessible_store() and arena.current_grid()==null,"home cargo rejects remote access on recheck");near("garage")
	var plan: Dictionary=arena.construction.plan({"inputs":{"wood":1}})
	check(not plan.missing.is_empty(),"trunk contents are excluded from automatic construction sourcing")
	arena.ui.back();depart_ready("gas_car");arena.survival.energy=0;clock=arena.world_time;var fuel: float=work.vehicles.gas_car.fuel_left
	arena.deploy();check(arena.phase=="home" and arena.world_time==clock and work.vehicles.gas_car.fuel_left==fuel,"insufficient energy spends no fuel or time");close_notice()
	depart_ready("gas_car");work.vehicles.gas_car.fuel_left=0;energy=arena.survival.energy;arena.deploy()
	check(arena.phase=="home" and arena.survival.energy==energy and arena.world_time==clock,"insufficient fuel spends no energy or time");close_notice();work.vehicles.gas_car.fuel_left=fuel
	depart_ready("gas_car");arena.deploy();check(arena.phase=="field" and is_equal_approx(work.vehicles.gas_car.fuel_left,fuel-15.75),"actual car departure pays discounted fuel")
	check(not work.cargo_accessible("gas_car"),"trunk is not accessible from arbitrary exploration position")
	arena.player.position=arena.exits[0];await process_frame
	check(arena.ui.trunk_shortcut.visible,"field trunk shortcut appears only near extraction")
	arena.ui.trunk_shortcut.pressed.emit();await process_frame
	check(paused and arena.accessible_store() and arena.current_grid()==grid,"field extraction point opens same car cargo")
	check(not work.cargo_accessible("electric_car"),"unselected car cannot be accessed in field")
	check(grid.count("spoiled_food")==1 and grid.count("carrot")==0,"cargo expiry advances through outgoing travel")
	var state_index: int=-1
	for i in range(grid.entries.size()):
		if grid.entries[i].id=="filter_module":state_index=i
	check(state_index>=0 and grid.entries[state_index].filter_uses==4,"per-item filter state survives travel")
	arena.bag.entries.clear();arena.bag.add("paper",3);check(arena.transfer_from_bag(0,2) and grid.count("paper")==2,"field trunk accepts looted cargo")
	var field_clock: float=arena.world_time;var extraction: float=arena.extraction_elapsed;await process_frame;await process_frame
	check(arena.world_time==field_clock and arena.extraction_elapsed==extraction,"field cargo pauses both calendar and extraction countdown")
	var electric_grid=work.trunk("electric_car");electric_grid.entries.clear()
	for row in range(4):
		for column in range(4):electric_grid.add_at("paper",3,column,row)
	var full_snapshot: Array=electric_grid.entries.duplicate(true);arena.ui.back();arena.set_phase("home");near("garage");work.open_cargo("electric_car");arena.bag.entries.clear();arena.bag.add("wood",3)
	check(not arena.transfer_from_bag(0) and arena.bag.count("wood")==3 and electric_grid.entries==full_snapshot,"full trunk rejects transfer without loss");close_notice()
	electric_grid.entries.clear();arena.ui.back();arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=arena.exits[0];work.open_cargo("gas_car")
	var drag: Dictionary=arena.ui.drag_data("store","wood",-1);work.cargo_car="electric_car";check(not arena.ui.valid_drag(drag),"stale drag cannot target another car");work.cargo_car="gas_car"
	arena.ui.back();check(arena.ui.page=="storage","closing trunk clears its session before opening school containers");work.selected="electric_car";fuel=work.vehicles.gas_car.fuel_left;arena.extract()
	check(arena.phase=="home" and grid.count("paper")==2 and work.vehicles.gas_car.fuel_left==fuel and work.trip_vehicle=="gas_car","return retains locked trip car and cargo without extra fuel")
	check(work.trunk("electric_car").entries.is_empty(),"return never moves cargo into another car")
	near("garage");arena.home_durability.begin_battle();arena.home_durability.hit("garage",300);arena.home_durability.ledger.live=false
	check(not work.operational() and work.vehicles.gas_car.fuel_left==fuel and grid.count("paper")==2,"garage destruction preserves fuel and cargo")
	work.open_cargo("gas_car");check(arena.accessible_store(),"destroyed garage still allows cargo access at original site");arena.ui.back()
	near("garage");arena.bag.entries.clear();arena.bag.add("gasoline",1);work.vehicles.gas_car.fuel_left=0
	check(work.load_fuel("gas_car","gasoline"),"destroyed garage still permits refuelling existing vehicle")
	check(work.issue_for("trunk1","electric_car").contains("修复"),"destroyed garage blocks upgrades")
	depart_ready("electric_car");arena.power.charge=100;energy=arena.survival.energy;clock=arena.world_time;arena.deploy()
	check(arena.phase=="home" and arena.power.charge==100 and arena.survival.energy==energy and arena.world_time==clock,"insufficient electricity rejects entire departure atomically");close_notice()
	depart_ready("electric_car");arena.power.charge=2000;var charge: float=arena.power.charge;var consumed: float=arena.power.consumed;arena.deploy()
	check(arena.phase=="field" and work.trip_vehicle=="electric_car" and is_equal_approx(arena.power.consumed-consumed,750),"electric car departs despite destroyed garage and pays 750Wh once")
	charge=arena.power.charge;consumed=arena.power.consumed;energy=arena.survival.energy;arena.extract()
	check(arena.phase=="home" and arena.power.consumed==consumed and arena.survival.energy==energy,"electric car return adds no trip electricity or energy fee")
	near("garage");work.open_vehicles();await process_frame
	check(paused and arena.ui.panel.has_node("ManagedVehicle"),"vehicle management works in paused UI after destruction");arena.ui.back()
	check(not arena.persistence_enabled,"test save remains disabled")
	arena.free();paused=false;await process_frame;print("VEHICLE TRIP: ",checks," checks; failed=",failed);quit(1 if failed else 0)
