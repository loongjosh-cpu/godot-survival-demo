extends "res://expedition/verify_advanced_batch.gd"
const Plant=preload("res://systems/plant_state.gd")
func clean_inputs(panel):
	panel.left.entries.clear();panel.order=panel.create_order();arena.bag.entries.clear();restore_body()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
func prepare(panel,id: String):
	clean_inputs(panel);select(panel,id);panel.batch_count=1
	for item in panel.RECIPES[panel.choice].inputs:arena.bag.add(item,int(panel.RECIPES[panel.choice].inputs[item]))
	near(panel.station_id)
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame;restore_body()
	var battery:=make("small_battery",Vector2(600,1080))
	var medical_id:=make("medical_table",Vector2(720,1080));var still_id:=make("distiller",Vector2(840,1080))
	var medical=arena.homestead.facilities[medical_id];var still=arena.homestead.facilities[still_id]
	check(arena.home_site.stations[medical_id].foot.size==Vector2(48,48) and arena.home_site.stations[still_id].foot.size==Vector2(48,24),"confirmed facility footprints are two-by-two and two-by-one")
	check(arena.home_durability.ledger.assets[medical_id].maximum==150 and arena.home_durability.ledger.assets[still_id].maximum==150,"both completed workplaces register production durability")
	check(arena.power.workers[medical_id].standby_watts==20 and not arena.power.workers.has(still_id),"only medical workplace has twenty watt standby")
	prepare(medical,"MED-002");arena.power.charge=0
	var before: Array=arena.bag.entries.duplicate(true)
	check(not medical.approve() and arena.bag.entries==before and medical.left.entries.is_empty(),"no power refuses manufacture without moving ingredients")
	arena.power.charge=500;check(medical.approve(),"real medicine order sources exact recipe")
	var used: float=arena.power.consumed;medical.order.advance(15,arena.survival,arena.advance_calendar)
	check(medical.order.state=="done" and arena.bag.count("medicine")==1,"medical table produces medicine with real labor")
	check(is_equal_approx(arena.power.consumed-used,110),"thirty minute medicine costs100Wh plus10Wh actual standby")
	prepare(medical,"MED-003");arena.power.charge=500;check(medical.approve(),"painkiller recipe starts")
	medical.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("painkiller")==1 and medical.order.state=="done","painkiller manufacture outputs one approved single-stack item")
	prepare(medical,"GEAR-016");arena.power.charge=50;check(medical.approve(),"partial electricity permits starting stimulant")
	medical.order.advance(7.5,arena.survival,arena.advance_calendar);var progress: float=medical.order.progress
	check(progress>0 and progress<1 and arena.bag.count("stimulant")==0,"outage preserves partial medical work without output")
	var now: float=arena.world_time;medical.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(arena.world_time==now and medical.order.progress==progress,"outage cannot advance time or spend labor")
	arena.power.charge=100;medical.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(medical.order.state=="done" and arena.bag.count("stimulant")==1,"restored electricity finishes the same stimulant once")
	prepare(medical,"MED-002");arena.power.charge=500;check(medical.approve(),"medical cancel fixture starts")
	medical.order.advance(3,arena.survival,arena.advance_calendar);used=arena.power.consumed;medical.order.cancel()
	check(arena.power.consumed==used and medical.left.count("herb")==1 and arena.bag.count("medicine")==0,"cancel refunds locked raw materials but not spent power")
	prepare(still,"FUEL-001");still.fuel_left=0
	check(not still.approve() and arena.bag.count("fermented_liquid")==2,"no fuel refuses distillation without consuming feedstock")
	arena.bag.add("charcoal",1);check(still.load_fuel() and still.fuel_left==10,"existing charcoal loader supplies ten heat")
	check(still.approve(),"distillation starts with real fermented liquid")
	used=arena.power.consumed;still.order.advance(15,arena.survival,arena.advance_calendar)
	check(still.order.state=="done" and arena.bag.count("alcohol")==1 and arena.bag.count("fermented_liquid")==0,"two fermented liquid becomes exactly one alcohol")
	check(is_equal_approx(still.fuel_left,7),"distiller charges three heat once, retaining seven")
	check(not still.unload_fuel(),"partial fuel cannot become a free full charcoal item")
	check(not still.accepts("potato") and not still.accepts("alcohol") and still.accepts("fermented_liquid"),"distiller input accepts only its actual recipe material")
	arena.power.toggle(medical_id);arena.power.charge=500;used=arena.power.consumed
	arena.advance_calendar(1800)
	check(arena.power.consumed==used,"medical switch disables actual idle drain")
	arena.power.toggle(medical_id);used=arena.power.consumed;arena.advance_calendar(1800)
	check(is_equal_approx(arena.power.consumed-used,10),"idle medical table consumes ten Wh per half game hour")
	var crop: Dictionary=arena.homestead.crop("herb");var plant=Plant.new();plant.sow(crop)
	check(crop.temperature_min==10 and crop.temperature_max==28 and crop.light==2 and crop.days==3 and crop.yield_count==4 and not crop.get("cooked_ingredient",true),"herb retains original growth and medical-only ingredient role")
	check(plant.target()==36 and not arena.Items.info("herb").has("shelf_days"),"herb requires36 effective light hours and does not spoil")
	check(arena.homestead.harvest_outputs(plant)=={"herb":4,"herb_seeds":1},"herb harvest returns four plus one seed")
	for id in ["herb","herb_seeds","alcohol","fermented_liquid"]:
		check(arena.Items.info(id).size==Vector2i.ONE and arena.Items.info(id).stack==3,"confirmed four-item attributes: "+id)
	# Isolated real agricultural actions; only growth completion is an explicit maturity fixture.
	var nursery:=make("nursery",Vector2(960,1080));arena.world_time=12*3600;arena.home_site.stations[nursery].thermal.passive=22;arena.home_site.stations[nursery].thermal.index=2;arena.power.charge=1500;restore_body()
	arena.bag.entries.clear();arena.bag.add("herb_seeds",1);near(nursery)
	check(arena.homestead.start_action(nursery,0,"sow","herb"),"real powered nursery accepts herb seed")
	arena.homestead.advance_job(arena.homestead.job_key(nursery,0),5)
	var living=arena.home_site.stations[nursery].plants[0]
	check(living.crop.id=="herb" and arena.bag.count("herb_seeds")==0,"real sow consumes seed and plants herb")
	arena.bag.add("raw_water",1);check(arena.homestead.start_action(nursery,0,"water"),"herb uses existing watering action")
	arena.homestead.advance_job(arena.homestead.job_key(nursery,0),5)
	check(living.water_until==arena.world_time+86400,"herb watering follows24 hour validity")
	living.growth=living.target();arena.bag.entries.clear();check(arena.homestead.start_action(nursery,0,"harvest"),"mature herb fixture can begin actual harvest")
	arena.homestead.advance_job(arena.homestead.job_key(nursery,0),5)
	check(arena.bag.count("herb")==4 and arena.bag.count("herb_seeds")==1 and living.crop.is_empty(),"real harvest delivers four plus seed then clears plant")
	arena.power.toggle(nursery)
	arena.bag.entries.clear();arena.bag.add("herb",1);arena.survival.hunger=20;arena.use_item(0)
	check(arena.survival.hunger==28 and arena.survival.food_left==0,"raw herb restores eight hunger without cooked-food buff")
	near(medical_id);medical.open();now=arena.world_time;await process_frame;await process_frame
	check(paused and arena.world_time==now,"medical input and recipe page freezes shared calendar");medical.close()
	prepare(medical,"MED-003");arena.power.charge=500;check(medical.approve(),"overflow medication order starts")
	arena.bag.add("wood",60);medical.order.advance(7.5,arena.survival,arena.advance_calendar)
	var spilled:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="home" and entry.id=="painkiller":spilled+=entry.quantity
	check(medical.order.state=="done" and spilled==1 and arena.bag.count("painkiller")==0,"full backpack medication output becomes one real ground pickup")
	prepare(medical,"MED-002");arena.power.charge=500;check(medical.approve(),"destruction fixture holds real medical ingredients")
	medical.order.advance(3,arena.survival,arena.advance_calendar);arena.home_durability.begin_battle()
	var broken: Dictionary=arena.home_durability.hit(medical_id,150)
	check(broken.get("destroyed",false) and not arena.power.workers.has(medical_id) and not arena.homestead.facilities.has(medical_id),"destroyed medical table removes job and power worker")
	var raw_total:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="home" and entry.id in ["herb","alcohol","clean_cloth"]:raw_total+=entry.quantity
	check(raw_total==4 and medical.left.entries.is_empty(),"destroyed medical task spills four locked raw items exactly once")
	check(not arena.persistence_enabled,"medical chain keeps saves off")
	arena.free();paused=false;print("MEDICAL CHAIN: ",checks," checks; failed=",failed);quit(1 if failed else 0)
