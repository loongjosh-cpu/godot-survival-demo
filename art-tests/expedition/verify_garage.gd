extends "res://expedition/verify_home_raid.gd"
func close_notice():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	paused=false
func supply(id: String):
	close_notice();restore_body();near("garage");arena.bag.entries.clear()
	for item in arena.garage.spec_for(id).inputs:assert(arena.bag.add(item,arena.garage.spec_for(id).inputs[item])==0)
func complete():
	for i in range(100):
		if arena.garage.job.is_empty():return
		restore_body();close_notice();arena.garage.advance_job(15)
	check(false,"garage job completes within bounded work iterations")
func verify():
	await setup();arena.raids.enabled=false;var work=arena.garage;var ledger=arena.home_durability.ledger
	check(ledger.assets.garage.health==50 and ledger.assets.garage.maximum==300 and ledger.assets.garage.fixed,"initial garage has approved fifty of three hundred and is fixed")
	check(not work.unlocked and not arena.power.workers.has("garage"),"broken garage cannot operate or consume idle electricity")
	check(not ledger.may_demolish("garage") and not arena.maintenance.eligible("garage"),"initial garage cannot move or demolish")
	check(arena.home_site.stations.garage.foot.size==Vector2(96,96),"garage uses four by four footprint")
	supply("repair");var clock: float=arena.world_time;var energy: float=arena.survival.energy
	check(work.begin_recipe("repair") and work.job.spec.work_wh==0,"first repair reserves original materials and needs no electricity")
	check(work.advance_job(7.5)==2700 and is_equal_approx(work.job.progress,.5),"half repair spends forty-five game minutes")
	check(absf(energy-arena.survival.energy-3.5)<.01,"repair energy charged by actual progress")
	paused=true;work.advance_job(15);check(work.job.progress==.5,"pause freezes garage work");paused=false
	var consumed: float=arena.power.consumed;complete();check(work.operational() and ledger.assets.garage.health==300 and arena.power.workers.garage.standby_watts==20,"finished repair restores and unlocks twenty-watt garage")
	check(arena.power.consumed==consumed,"first repair charges no extra electricity")
	arena.power.open("garage");await process_frame;check(paused and arena.ui.panel.get_node("PowerDeviceList").get_child(0).has_node("PowerRow_garage"),"real power manager includes garage icon and idle control");arena.ui.back()
	check(work.issue_for("repair").contains("已可使用"),"repair recipe cannot repeatedly heal an operational garage")
	supply("bicycle");check(work.begin_recipe("bicycle"),"bicycle starts without electricity");complete();check(work.vehicles.has("bicycle") and work.issue_for("bicycle").contains("已拥有"),"bicycle becomes unique owned vehicle")
	work.choose("bicycle");check(work.factor()==.75 and work.departure_issue()=="","owned bicycle selectable for departure")
	work.choose("gas_car");check(work.selected=="bicycle","unowned vehicle cannot be selected")
	work.choose("walk");restore_body();var walking: float=arena.departure_energy();work.choose("bicycle");check(absf(arena.departure_energy()/walking-.75)<.001,"bicycle reduces actual travel energy once")
	supply("motorcycle");check(work.begin_recipe("motorcycle"),"motorcycle can reserve materials before power arrives");clock=arena.world_time;work.advance_job(15);check(work.job.progress==0 and arena.world_time==clock,"no electricity pauses motor manufacture without time or energy charge")
	check(work.cancel() and work.job.is_empty(),"cancel returns reserved materials through shared source transaction");close_notice()
	var battery:=make("large_battery",Vector2(720,1104));arena.power.charge=1000
	supply("motorcycle");check(work.begin_recipe("motorcycle"),"motorcycle starts with available battery");consumed=arena.power.consumed;complete();check(work.vehicles.has("motorcycle") and absf(arena.power.consumed-consumed-120)<.01,"one-hour motor job costs one hundred Wh plus twenty Wh standby")
	supply("gas_car");work.begin_recipe("gas_car");complete();supply("electric_car");work.begin_recipe("electric_car");complete();check(work.vehicles.size()==4,"four types can coexist without duplicate manufacture")
	supply("trunk2");check(not work.begin_recipe("trunk2","gas_car"),"second upgrade cannot skip first");close_notice()
	supply("trunk1");check(work.begin_recipe("trunk1","gas_car"),"car accepts first trunk upgrade");consumed=arena.power.consumed;complete();check(work.vehicles.gas_car.trunk==1 and work.vehicles.electric_car.trunk==0,"upgrade bound to selected car instance")
	check(absf(arena.power.consumed-consumed-180)<.01,"four-hour upgrade costs one hundred Wh plus eighty Wh standby")
	work.choose("gas_car");check(work.departure_issue()!="" and work.vehicles.gas_car.trunk==1,"empty fuel blocks motor trip without losing selection or upgrades")
	work.choose("walk");arena.power.toggle("garage");supply("economy1");check(not work.begin_recipe("economy1","gas_car"),"disabled garage blocks new electric work");close_notice();arena.power.toggle("garage")
	supply("economy1");work.begin_recipe("economy1","gas_car");arena.power.charge=5;work.advance_job(15);check(work.job.progress>0 and work.job.progress<1 and arena.power.charge<.00001,"partial electricity progresses only paid fraction")
	var progress: float=work.job.progress;arena.home_durability.begin_battle();check(work.advance_job(15)==0 and work.job.progress==progress,"raid suspends garage work and keeps progress")
	var records: Array=arena.home_durability.payload("garage");check(records.size()==2,"destruction payload contains reserved upgrade materials")
	arena.home_durability.hit("garage",300);check(work.job.is_empty() and not work.unlocked and not arena.power.workers.has("garage"),"destruction releases job and removes power without restoring paid energy")
	check(work.vehicles.size()==4,"existing vehicle ownership survives garage destruction per original no-loss rule")
	arena.home_durability.ledger.live=false;close_notice();supply("repair");var event:=InputEventKey.new();event.physical_keycode=KEY_E;event.pressed=true;check(work.handle_input(event) and arena.ui.page=="garage","destroyed garage can reopen rebuilding controls with E at original site");arena.ui.back();check(work.begin_recipe("repair"),"destroyed fixed garage supports original-site rebuild");complete();check(work.operational() and arena.home_site.stations.garage.sprite.visible,"rebuild restores physical garage")
	work.choose("bicycle");arena.player.position=arena.home_site.ARRIVAL;restore_body();clock=arena.world_time;energy=arena.survival.energy;var expected: float=arena.departure_energy();arena.deploy();check(arena.phase=="field" and arena.world_time-clock==8100 and absf(energy-arena.survival.energy-expected)<.01,"actual bicycle departure spends two-and-quarter hours and matching energy")
	clock=arena.world_time;energy=arena.survival.energy;arena.extract();check(arena.phase=="home" and arena.world_time-clock==8100 and arena.survival.energy==energy,"return retains chosen trip duration and spends no energy")
	near("garage");work.open();await process_frame;check(paused and arena.ui.page=="garage" and arena.ui.panel.has_node("GarageRecipes"),"real garage management opens paused page");arena.ui.back()
	check(not arena.persistence_enabled,"test saves stay disabled")
	arena.free();paused=false;await process_frame;print("GARAGE: ",checks," checks; failed=",failed);quit(1 if failed else 0)

