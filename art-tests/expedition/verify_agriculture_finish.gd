extends "res://expedition/verify_preserved_food.gd"
const NEW_CROPS=["onion","beet","hops","chili","sweet_potato","tobacco","coffee_beans","grape","cocoa_beans"]
func reset_panel(panel,rid: String):
	fixture(panel,rid);arena.raids.enabled=false;arena.survival.hunger=30;arena.survival.sanity=50;arena.survival.buffs.clear();arena.survival.daily_food.clear()
	if panel.get("fuel_left")!=null:panel.fuel_left=10
	for load_entry in arena.power.loads.values():load_entry.enabled=false
	arena.power.charge=10000;arena.power.dispatch(arena.world_time)
func consume_id(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:arena.use_item(i);return
func verify():
	await setup();arena.raids.enabled=false
	check(arena.homestead.CROPS.data.size()==25 and arena.Items.DATA.data.size()==201,"25 crops and201 item definitions loaded")
	for id in NEW_CROPS:
		var total:=0
		for source in arena.construction.shared_sources():total+=source.grid.count(id+"_seeds")
		check(total==3,"finite test stock seeds3: "+id)
	var greenhouse:=make("greenhouse",Vector2(600,1104));make("large_battery",Vector2(1152,1104))
	var basic_id:=make("basic_kitchen",Vector2(600,1248));var electric_id:=make("electric_kitchen",Vector2(744,1248));var mill_id:=make("stone_mill",Vector2(936,1248));dry_id=make("drying_rack",Vector2(1080,1248));var brew_id:=make("brewer",Vector2(744,1368))
	var electric=arena.homestead.facilities[electric_id];var basic=arena.homestead.kitchens[basic_id];var mill=arena.homestead.facilities[mill_id];dry=arena.homestead.facilities[dry_id];var fermentation=arena.homestead.facilities[brew_id]
	var sys=arena.homestead;var plant=arena.home_site.stations[greenhouse].plants[0]
	for id in NEW_CROPS:
		plant.clear();arena.bag.entries.clear();arena.bag.add(id+"_seeds",1);arena.bag.add("raw_water",1);restore_body();arena.world_time=8*3600;arena.home_site.stations[greenhouse].thermal.passive=22;arena.home_site.stations[greenhouse].thermal.index=1;arena.power.charge=10000;arena.power.dispatch(arena.world_time);near(greenhouse)
		check(sys.start_action(greenhouse,0,"sow",id),"real sow accepts "+id);sys.advance_job(sys.job_key(greenhouse,0),5)
		check(plant.crop.id==id and plant.target()==float(plant.crop.days)*12,"first target and seed consumption: "+id)
		check(sys.start_action(greenhouse,0,"water"),"real watering accepts "+id);sys.advance_job(sys.job_key(greenhouse,0),5)
		var probe=load("res://systems/plant_state.gd").new();probe.sow(sys.crop(id));probe.water_until=10000000
		probe.advance(0,probe.target()*3600-1,func(_t):return {"temperature":22.0,"light_level":2})
		check(not probe.mature(),"no early maturity: "+id);probe.advance(probe.target()*3600-1,probe.target()*3600,func(_t):return {"temperature":22.0,"light_level":2});check(probe.mature(),"exact effective maturity: "+id)
		plant.growth=plant.target();var outputs: Dictionary=sys.harvest_outputs(plant);var expected: int=plant.yield_count();restore_body();near(greenhouse)
		check(sys.start_action(greenhouse,0,"harvest"),"real harvest accepts "+id);sys.advance_job(sys.job_key(greenhouse,0),5)
		check(arena.bag.count(id)==expected,"approved yield delivered: "+id)
		check(arena.ui.icon(id)!=null and arena.ui.icon(id+"_plant")!=null and arena.Items.info(id).stack==3,"dedicated icon and low stack: "+id)
		if id in ["coffee_beans","grape"]:
			check(outputs.size()==1 and not plant.crop.is_empty() and plant.harvest_round==1 and plant.growth==0,"perennial stays planted with no seed: "+id)
			check(plant.target()==(24 if id=="coffee_beans" else 36) and plant.yield_count()==(2 if id=="coffee_beans" else 3),"regrowth target and yield: "+id)
			plant.water_until=0;plant.advance(0,100000,func(_t):return {"temperature":22.0,"light_level":2});check(plant.growth==0,"regrowth still needs water: "+id)
			plant.growth=plant.target();arena.bag.entries.clear();while arena.bag.add("paper",1)==0:pass
			check(not sys.start_action(greenhouse,0,"harvest") and plant.mature() and plant.harvest_round==1,"full bag preserves perennial round: "+id)
			arena.bag.entries.clear();restore_body();sys.start_action(greenhouse,0,"harvest");sys.advance_job(sys.job_key(greenhouse,0),5)
			check(plant.harvest_round==2 and arena.bag.count(id)==(2 if id=="coffee_beans" else 3),"second real harvest repeats without seed: "+id)
		else:check(plant.crop.is_empty() and int(outputs.get(id+"_seeds",0))==1,"ordinary harvest returns exactly one seed: "+id)
		plant.clear()
	# Exercise all newly active recipes through real input reservation, time, energy and delivery.
	var kitchen_ids=["FOOD-004","FOOD-018","FOOD-024","FOOD-025","FOOD-028","FOOD-029","FOOD-033","FOOD-037","FOOD-038","FOOD-044","FOOD-045"]
	for rid in kitchen_ids:
		reset_panel(electric,rid);var recipe: Dictionary=electric.spec();var output: String=recipe.outputs.keys()[0];var clock: float=arena.world_time;var power_before: float=arena.power.consumed
		check(electric.approve(),"actual electric kitchen starts "+rid);electric.order.advance(15,arena.survival,arena.advance_calendar)
		check(electric.order.state=="done" and arena.bag.count(output)==int(recipe.outputs[output]),"correct output and quantity: "+rid)
		check(is_equal_approx(arena.world_time-clock,float(recipe.minutes)*60) and is_equal_approx(arena.power.consumed-power_before,100),"original labor and100Wh per batch: "+rid)
		check(arena.ui.icon(output)!=null and arena.Items.info(output).stack==2,"production icon and stack2: "+rid)
		arena.survival.sanity=40;arena.survival.hunger=20;arena.survival.water=20;arena.survival.buffs.clear();arena.survival.daily_food.clear();var info: Dictionary=arena.Items.info(output);consume_id(output)
		check(is_equal_approx(arena.survival.hunger,20+float(info.cooked_hunger)) and is_equal_approx(arena.survival.water,20+float(info.get("food_water",0))),"original hunger and water effects: "+rid)
		check(is_equal_approx(arena.survival.sanity,40+float(info.get("food_sanity",0))),"original mental effect: "+rid)
		if info.has("food_buff"):check(arena.survival.buff_active(info.food_buff) and is_equal_approx(arena.survival.buffs[info.food_buff]-arena.world_time,21600),"six-hour buff: "+rid)
	reset_panel(basic,"FOOD-004");var heat: float=basic.fuel_left;check(basic.approve(),"basic kitchen supports new hot food");basic.order.advance(5,arena.survival,arena.advance_calendar);check(basic.fuel_left==heat-3 and arena.bag.count("roasted_sweet_potato")==1,"basic kitchen spends three heat")
	check(basic.RECIPES.filter(func(r):return r.id in ["FOOD-018","FOOD-025"]).is_empty(),"advanced-only dishes stay out of basic kitchen")
	for pair in [[mill,"FOOD-043"],[arena.ui.workbench,"FOOD-042"],[arena.ui.workbench,"FOOD-047"]]:
		var panel=pair[0];reset_panel(panel,pair[1]);var recipe: Dictionary=panel.spec();var product: String=recipe.outputs.keys()[0]
		check(panel.approve(),"real intermediate/utility start: "+pair[1]);panel.order.advance(15,arena.survival,arena.advance_calendar);check(panel.order.state=="done" and arena.bag.count(product)==1,"intermediate/utility delivered: "+product)
	reset_panel(dry,"FOOD-035");check(dry.approve(),"grapes enter actual drying");tick(86399);check(dry.order.state=="working","raisins not early");tick(1);check(dry.order.state=="done" and arena.bag.count("raisins")==1,"one day produces nonperishable raisins")
	check(dry.RECIPES.filter(func(r):return r.id=="FOOD-046").is_empty() and not arena.Items.DATA.data.has("tobacco_leaf"),"unused tobacco leaf not introduced")
	# Optional hops are a locked part of the same batch, not a free bonus or silent fallback.
	check(fermentation.RECIPES.size()==16,"all sixteen original fermentations available")
	for rid in ["BREW-001","BREW-002","BREW-012","BREW-013","BREW-015"]:
		fermentation.with_hops=false;reset_panel(fermentation,rid);var amount: int=fermentation.spec().outputs.fermented_liquid
		check(fermentation.approve(),"new original fermentation starts: "+rid);tick(43200);check(arena.bag.count("fermented_liquid")==amount,"original fermentation yield: "+rid)
	reset_panel(fermentation,"BREW-001");fermentation.with_hops=true;var energy: float=arena.survival.energy
	check(not fermentation.approve() and arena.survival.energy==energy and fermentation.left.entries.is_empty(),"missing hops refuses entire batch atomically")
	arena.bag.add("hops",1);check(fermentation.approve() and fermentation.order.recipe.outputs.fermented_liquid==5,"grapes and hops lock five-output batch");fermentation.cancel();check(fermentation.left.count("hops")==1,"cancel returns reserved hops")
	reset_panel(fermentation,"BREW-002");arena.bag.add("hops",1);check(fermentation.approve(),"beet with hops starts");tick(43200);check(arena.bag.count("fermented_liquid")==4,"hops adds exactly one without extra time")
	fermentation.with_hops=false;reset_panel(fermentation,"BREW-004");fermentation.open();await process_frame;check(paused and fermentation.frame.has_node("IncludeHops"),"actual fermentation page exposes opt-in hops");fermentation.close()
	# Explicit alternatives survive preparation and refund the former reservation.
	reset_panel(electric,"FOOD-024");electric.open();electric.select_recipe(electric.RECIPES[electric.choice]);electric.change_alternative(true,1)
	check(electric.left.count("raw_meat")==0 and arena.bag.count("raw_meat")==1 and electric.spec().inputs.has("smoked_meat"),"meat alternative returns old raw meat and keeps explicit smoked selection")
	arena.bag.add("smoked_meat",1);check(electric.approve(),"smoked meat alternative actually crafts");electric.order.advance(15,arena.survival,arena.advance_calendar);check(arena.bag.count("meat_stew")==2,"meat stew still produces two portions")
	reset_panel(electric,"FOOD-025");electric.open();electric.select_recipe(electric.RECIPES[electric.choice]);electric.change_alternative(false,1)
	check(electric.left.count("rice")==0 and arena.bag.count("rice")==1 and electric.spec().inputs.has("flour"),"feast switches rice to flour with refund");electric.close()
	reset_panel(electric,"FOOD-037");arena.bag.entries.clear();arena.bag.add("glass_jar",1);arena.bag.add("grape",1);arena.bag.add("cooked_meal",1)
	check(electric.spec().inputs.size()==3 and int(electric.spec().inputs.get("glass_jar",0))==1 and electric.spec().inputs.get("grape",0)==1 and electric.spec().inputs.get("cooked_meal",0)==1,"bottling accepts grape and plain cooked meal mix");check(electric.approve(),"mixed bottling starts");electric.order.advance(15,arena.survival,arena.advance_calendar);check(arena.bag.count("jarred_vegetables")==1 and arena.bag.count("glass_jar")==0,"bottling consumes jar permanently")
	reset_panel(electric,"FOOD-037");arena.bag.entries.clear();arena.bag.add("glass_jar",1);arena.bag.add("meat_soup",2);check(not electric.approve(),"bottling excludes unrelated processed dishes")
	# Cigarettes: effective use only, no popups, life cost, day reset, no addiction additions.
	arena.bag.entries.clear();arena.bag.add("cigarette",3);restore_body();arena.survival.hunger=30;arena.survival.sanity=40;arena.survival.daily_food.clear();arena.survival.buffs.clear();consume_id("cigarette");consume_id("cigarette")
	check(arena.survival.sanity==49 and arena.health==96 and arena.bag.count("cigarette")==1,"smoke daily six then three for health2 each");consume_id("cigarette");check(arena.survival.sanity==49 and arena.health==96 and arena.bag.count("cigarette")==1,"third smoke has no effect and no charge")
	arena.world_time=(floori(arena.world_time/86400)+1)*86400;consume_id("cigarette");check(arena.bag.count("cigarette")==0 and arena.health==94 and arena.survival.sanity==55,"midnight resets cigarette benefit")
	arena.bag.add("cigarette",1);arena.health=2;consume_id("cigarette");check(arena.health==2 and arena.bag.count("cigarette")==1,"critical health refuses smoke")
	arena.health=100;arena.survival.sanity=100;consume_id("cigarette");check(arena.bag.count("cigarette")==1,"full mental state refuses smoke")
	for id in ["coffee","chocolate","hot_cocoa","cigarette"]:
		var regex:=RegEx.new();regex.compile("[0-9%％]");check(regex.search(arena.Items.info(id).description)==null,"qualitative item description: "+id)
	# New selectable ingredients preserve freshness and cannot mix locked recipes.
	reset_panel(electric,"FOOD-024");electric.meat_source="raw_meat";arena.bag.entries.clear();arena.bag.add("raw_meat",1,arena.world_time+5000);arena.bag.add("onion",1);arena.bag.add("chili",1);arena.bag.add("raw_water",1)
	electric.select_recipe(electric.RECIPES[electric.choice]);electric.change_alternative(true,1)
	check(arena.bag.expiry_for("raw_meat")==arena.world_time+5000 and electric.left.count("raw_meat")==0,"alternative refund preserves exact original freshness")
	check(not electric.approve(),"explicit meat choice never silently falls back to raw meat")
	arena.bag.add("smoked_meat",1);check(electric.approve(),"selected smoked variant locks successfully");electric.change_alternative(true,0);check(electric.order.recipe.inputs.has("smoked_meat") and electric.meat_source=="smoked_meat","working recipe forbids alternative changes");electric.cancel()
	reset_panel(electric,"FOOD-024");arena.bag.entries.clear();arena.bag.add("smoked_meat",1);arena.bag.add("onion",2);arena.bag.add("raw_water",1);check(not electric.approve(),"meat stew requires two different vegetables")
	reset_panel(electric,"FOOD-029");electric.approve();electric.order.advance(5,arena.survival,arena.advance_calendar);var coffee_expiry: float=arena.bag.expiry_for("coffee");check(coffee_expiry==arena.world_time+86400,"coffee has exactly one-day freshness");tick(86401);check(arena.bag.count("coffee")==0 and arena.bag.count("spoiled_food")==1,"coffee expires through shared bag lifecycle")
	arena.survival.buffs.clear();arena.survival.hunger=90;arena.survival.sanity=50;arena.bag.entries.clear();arena.bag.add("coffee",2);consume_id("coffee");check(is_equal_approx(arena.survival.energy_cost_scale(),.56),"coffee multiplies fullness rather than adding discounts");var until: float=arena.survival.buffs.coffee;arena.world_time+=3600;consume_id("coffee");check(arena.survival.buffs.coffee==until+3600 and is_equal_approx(arena.survival.energy_cost_scale(),.56),"repeated coffee refreshes without stacking")
	fermentation.with_hops=true;reset_panel(fermentation,"BREW-001");arena.bag.add("hops",1);fermentation.approve();var deadline: float=fermentation.order.deadline;arena.home_site.stations[brew_id].maintenance=true;tick(3600);check(fermentation.order.deadline==deadline+3600,"hops batch pauses during host maintenance");arena.home_site.stations[brew_id].maintenance=false;fermentation.cancel();check(fermentation.left.count("hops")==1 and fermentation.left.count("grape")==5,"maintenance cancellation refunds the entire original hops batch")
	reset_panel(fermentation,"BREW-002");arena.bag.add("hops",1);fermentation.approve();var previous:=ground("fermented_liquid");arena.set_phase("field");tick(43200);check(arena.bag.count("fermented_liquid")==0 and ground("fermented_liquid")==previous+4,"hops output completes on home ground without remote teleport");arena.set_phase("home")
	reset_panel(fermentation,"BREW-002");arena.bag.add("hops",1);fermentation.approve();while arena.bag.add("paper",1)==0:pass
	previous=ground("fermented_liquid");tick(43200);check(ground("fermented_liquid")==previous+4,"full bag safely overflows all hops-enhanced output")
	reset_panel(fermentation,"BREW-001");arena.bag.entries.clear();arena.bag.add("grape",5,arena.world_time+100);arena.bag.add("raw_water",2);arena.bag.add("hops",1);fermentation.approve();tick(101);check(fermentation.order.state=="cancelled" and fermentation.left.count("hops")==1 and fermentation.left.count("spoiled_food")==5,"expired fruit cancels enhanced batch and unlocks nonperishable hops")
	check(arena.Items.category("cigarette")=="食品" and arena.Items.info("cigarette").quality==3,"smoke exposes consumable category and blue quality")
	check(not arena.persistence_enabled,"test saves remain off")
	arena.free();paused=false;print("AGRICULTURE FINISH: ",checks," checks; failed=",failed);quit(1 if failed else 0)
