extends "res://expedition/verify_food_expansion.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var sys=arena.homestead;var power=arena.power;var home=arena.home_site
	check(sys.CROPS.data.size()==14 and arena.Items.DATA.data.size()==102,"fourteen crops and one hundred two items are loaded")
	var mill_id:=make("stone_mill",Vector2(600,1080));var thermal_id:=make("basic_kitchen",Vector2(696,1080));var electric_id:=make("electric_kitchen",Vector2(816,1080));var battery:=make("large_battery",Vector2(936,1080));var nursery:=make("nursery",Vector2(1056,1080))
	var mill=sys.facilities[mill_id];var thermal=sys.kitchens[thermal_id];var electric=sys.facilities[electric_id]
	check(mill.RECIPES.size()==3 and thermal.RECIPES.size()==18 and electric.RECIPES.size()==20,"mill and kitchens expose expanded recipe catalogues")
	prepare_fixture(mill,"FOOD-040");near(mill_id);check(mill.approve(),"five paddy starts milling");mill.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("rice")==1 and mill.left.count("paddy")==0,"five paddy produces one rice")
	check(not arena.Items.info("paddy").has("raw_hunger") and not arena.Items.info("rice").has("raw_hunger") and not arena.Items.info("rice").has("shelf_days"),"paddy/rice are nonperishable and cannot be eaten raw")
	for rid in ["FOOD-002","FOOD-008","FOOD-015","FOOD-019","FOOD-021","FOOD-022"]:
		prepare_fixture(thermal,rid);near(thermal_id);thermal.fuel_left=10
		check(thermal.approve(),"thermal recipe starts: "+rid);thermal.order.advance(15,arena.survival,arena.advance_calendar)
		var recipe: Dictionary=thermal.order.recipe;var id: String=recipe.outputs.keys()[0]
		check(arena.bag.count(id)==int(recipe.outputs[id]) and thermal.order.state=="done" and is_equal_approx(thermal.fuel_left,7),"correct portions and once-per-batch heat: "+rid)
		check(is_equal_approx(arena.bag.expiry_for(id),arena.world_time+3*86400),"three-day shelf life: "+id)
	prepare_fixture(thermal,"FOOD-020");arena.bag.entries.clear();arena.bag.add("rice",1);arena.bag.add("pumpkin",1);near(thermal_id);thermal.fuel_left=10
	check(thermal.spec().inputs.size()==2 and thermal.spec().inputs.get("pumpkin",0)==1 and thermal.spec().inputs.rice==1,"fried rice chooses one available pumpkin while retaining rice")
	check(thermal.approve(),"mixed-input fried rice starts");thermal.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("fried_rice")==1 and thermal.left.entries.is_empty(),"fried rice consumes only one vegetable and one rice")
	prepare_fixture(thermal,"FOOD-001");arena.bag.entries.clear();arena.bag.add("corn",1);arena.bag.add("pumpkin",1);near(thermal_id);thermal.fuel_left=10
	check(thermal.approve(),"existing cooked meal now accepts new corn and pumpkin");thermal.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("cooked_meal")==1,"two new crop kinds make existing cooked meal")
	prepare_fixture(electric,"FOOD-021");near(electric_id);power.loads["load_"+nursery].enabled=false;power.charge=100;power.dispatch(arena.world_time)
	check(electric.approve(),"electric porridge starts with one hundred Wh");electric.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("rice_porridge")==3 and is_zero_approx(power.charge),"three porridge portions cost one hundred Wh total")
	arena.survival.hunger=0;arena.survival.water=0;arena.survival.food_left=0;eat("rice_porridge")
	check(arena.survival.hunger==35 and arena.survival.water==15 and arena.survival.food_left==6480,"porridge restores hunger/water and game-time fullness")
	reset_inventory();arena.bag.add("paddy_seeds",1);near(nursery);power.loads["load_"+nursery].enabled=true;power.charge=2000;power.dispatch(arena.world_time)
	check(sys.start_action(nursery,0,"sow","paddy"),"powered nursery accepts real paddy seed");sys.advance_job(sys.job_key(nursery,0),5)
	arena.bag.entries.clear();arena.bag.add("raw_water",1);near(nursery);var plant=home.stations[nursery].plants[0]
	check(not sys.start_action(nursery,0,"water") and arena.bag.count("raw_water")==1 and plant.water_until==0,"one water cannot water rice and is not partially consumed")
	arena.bag.add("raw_water",1);check(sys.start_action(nursery,0,"water") and arena.bag.count("raw_water")==0,"rice watering reserves two raw water exactly")
	var job: Dictionary=sys.jobs[sys.job_key(nursery,0)];check(job.energy==1,"double water does not invent doubled labor energy")
	sys.advance_job(sys.job_key(nursery,0),5);check(is_equal_approx(plant.water_until,arena.world_time+86400),"double water retains normal twenty-four-hour duration")
	plant.growth=plant.target();near(nursery);check(sys.start_action(nursery,0,"harvest"),"rice harvest starts");sys.advance_job(sys.job_key(nursery,0),5)
	check(arena.bag.count("paddy")==8 and arena.bag.count("paddy_seeds")==1,"harvest yields eight paddy and one seed")
	for id in ["corn","pumpkin"]:
		reset_inventory();arena.bag.add(id+"_seeds",1);near(nursery);power.charge=2000;power.dispatch(arena.world_time)
		check(sys.start_action(nursery,0,"sow",id),"new crop sows: "+id);sys.advance_job(sys.job_key(nursery,0),5);plant=home.stations[nursery].plants[0]
		plant.growth=plant.target();near(nursery);check(sys.start_action(nursery,0,"harvest"),"new crop harvests: "+id);sys.advance_job(sys.job_key(nursery,0),5)
		check(arena.bag.count(id)==int(sys.crop(id).yield_count) and arena.bag.count(id+"_seeds")==1,"correct yield/returned seed: "+id)
	for id in ["corn","pumpkin","paddy","rice","corn_cake","pumpkin_soup","pumpkin_cake","cooked_rice","fried_rice","rice_porridge","pumpkin_porridge"]:check(arena.ui.icon(id)!=null,"dedicated icon: "+id)
	arena.set_phase("field");arena.current_floor=2;arena.apply_floor();var seeds:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="field" and entry.id in ["corn_seeds","pumpkin_seeds","paddy_seeds"]:seeds+=entry.quantity
	check(seeds==3 and arena.drops.seeded.size()==18,"school has finite sources for all three new seeds")
	check(not arena.persistence_enabled,"saves remain disabled")
	print("STAPLES: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
