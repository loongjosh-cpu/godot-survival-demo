extends "res://expedition/verify_food_expansion.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var sys=arena.homestead;var power=arena.power;var home=arena.home_site
	check(sys.CROPS.data.size()==25 and arena.Items.DATA.data.size()==201,"current twenty-five crops and201 items")
	var crop: Dictionary=sys.crop("garlic")
	check(crop.temperature_min==6 and crop.temperature_max==26 and crop.light==2 and crop.days==3 and crop.yield_count==4 and crop.shelf_days==10,"garlic parameters follow sole agriculture table")
	check(arena.Items.info("garlic").raw_hunger==8 and arena.Items.info("garlic").size==Vector2i.ONE,"garlic raw food and footprint")
	var planter:=make("small_planter",Vector2(600,1080));var nursery:=make("nursery",Vector2(720,1080));var battery:=make("large_battery",Vector2(840,1080));var kitchen_id:=make("basic_kitchen",Vector2(960,1080))
	var controlled=load("res://expedition/verify_plant_climate.gd").FixedWeather.new();controlled.fixed=40;controlled.force("clear",false);arena.weather=controlled
	reset_inventory();arena.bag.add("garlic_seeds",1);near(planter)
	check(not sys.start_action(planter,0,"sow","garlic") and arena.bag.count("garlic_seeds")==1,"out-of-range hot planter rejects garlic without losing seed")
	controlled.fixed=18;home.stations[nursery].thermal.passive=18;home.stations[nursery].thermal.index=floori(arena.world_time/21600)
	power.charge=2000;power.dispatch(arena.world_time);near(nursery)
	check(sys.start_action(nursery,0,"sow","garlic"),"powered nursery accepts garlic")
	sys.advance_job(sys.job_key(nursery,0),5);var plant=home.stations[nursery].plants[0]
	check(plant.crop.id=="garlic" and plant.target()==36 and arena.bag.count("garlic_seeds")==0,"sowing consumes one seed and needs thirty-six effective hours")
	arena.bag.add("raw_water",1);near(nursery);check(sys.start_action(nursery,0,"water"),"garlic accepts one raw water")
	sys.advance_job(sys.job_key(nursery,0),5);check(arena.bag.count("raw_water")==0 and is_equal_approx(plant.water_until,arena.world_time+86400),"watering consumes one and lasts twenty-four game hours")
	plant.growth=plant.target();near(nursery);check(sys.start_action(nursery,0,"harvest"),"mature garlic can be harvested")
	sys.advance_job(sys.job_key(nursery,0),5)
	check(arena.bag.count("garlic")==4 and arena.bag.count("garlic_seeds")==1 and plant.crop.is_empty(),"harvest returns four garlic and one seed once")
	check(is_equal_approx(arena.bag.expiry_for("garlic"),arena.world_time+10*86400),"harvested garlic preserves ten days")
	arena.medical.infect("parasites",arena.world_time,false);arena.medical.infect("gastro",arena.world_time,false);arena.medical.sync_modifiers(arena.survival,arena.world_time)
	arena.survival.hunger=100;arena.survival.sanity=50;arena.survival.food_left=123
	eat("garlic")
	check(not arena.medical.diseases.has("parasites") and arena.bag.count("garlic")==3,"one garlic cures parasites even when hunger full")
	check(arena.medical.diseases.has("gastro") and arena.survival.product("water_cost")==1.5 and arena.survival.product("hunger_cost")==1,"targeted cure preserves unrelated illness and removes parasite modifier immediately")
	check(arena.survival.sanity==48 and arena.survival.food_left==123,"raw garlic costs two sanity and never refreshes fullness")
	var clock: float=arena.world_time;arena.survival.sanity=50;arena.advance_calendar(3600)
	check(arena.survival.sanity==50 and arena.world_time==clock+3600,"cured parasite no longer drains sanity")
	arena.survival.hunger=20;eat("garlic");check(arena.survival.hunger==28 and arena.bag.count("garlic")==2,"healthy player can eat garlic normally")
	var kitchen=sys.kitchens[kitchen_id];prepare_fixture(kitchen,"FOOD-001");arena.bag.entries.clear();arena.bag.add("garlic",2);near(kitchen_id);kitchen.fuel_left=10
	check(kitchen.spec().inputs.get("garlic",0)==2,"existing recipe pool accepts actual garlic stock")
	check(kitchen.approve(),"garlic can start cooked meal");kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("cooked_meal")==1 and kitchen.left.count("garlic")==0,"two garlic produce existing meal without new recipe")
	arena.medical.infect("parasites",arena.world_time,false);eat("cooked_meal")
	check(arena.medical.diseases.has("parasites"),"cooked garlic does not inherit raw-only cure")
	arena.bag.add("garlic",1);arena.ui.toggle_character();var index: int=arena.bag.entries.size()-1;arena.ui.show_item("bag","garlic",index);await process_frame
	var action: Button
	for child in arena.ui.details.get_children():
		if child is Button and child.text=="生食大蒜":action=child
	check(action!=null and action.tooltip_text.contains("寄生虫"),"actual character panel explains raw cure")
	await click(action.get_global_rect().get_center())
	check(not arena.medical.diseases.has("parasites") and arena.bag.count("garlic")==0,"native use button consumes one and cures")
	check(arena.ui.icon("garlic")!=null and arena.ui.icon("garlic_seeds")!=null,"crop icon and seed-bag icon load")
	arena.ui.back();arena.set_phase("field");arena.current_floor=2;arena.apply_floor();var seeds:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="field" and entry.id=="garlic_seeds":seeds+=entry.quantity
	check(seeds==1 and arena.drops.seeded.size()==18,"one finite school garlic seed source")
	arena.drops.populate(load("res://expedition/data/school_ground_loot.json").data,"school-run")
	check(arena.drops.seeded.size()==18,"revisiting cannot duplicate garlic source")
	check(not arena.persistence_enabled,"saves remain off")
	print("GARLIC: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
