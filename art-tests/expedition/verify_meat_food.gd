extends "res://expedition/verify_preserved_food.gd"
const NEW_IDS=["FOOD-009","FOOD-011","FOOD-012","FOOD-013","FOOD-014"]
func verify():
	await setup();arena.raids.enabled=false
	dry_id=make("drying_rack",Vector2(600,1200));dry=arena.homestead.facilities[dry_id]
	var kitchen_id:=make("basic_kitchen",Vector2(744,1200));var kitchen=arena.homestead.kitchens[kitchen_id]
	for id in NEW_IDS:
		fixture(kitchen,id);kitchen.fuel_left=10;arena.survival.hunger=30
		var recipe: Dictionary=kitchen.RECIPES[kitchen.choice];var product: String=recipe.outputs.keys()[0];var info: Dictionary=arena.Items.info(product)
		check(info.stack==2 and info.size==Vector2i.ONE and info.shelf_days==3 and arena.Items.quality(product)==2,"approved green stack2 one-cell dish: "+product)
		check(arena.ui.icon(product)!=null and kitchen.accepts(recipe.inputs.keys()[0]),"actual icon and kitchen input: "+product)
		var now: float=arena.world_time;var energy: float=arena.survival.energy
		check(kitchen.approve(),"real kitchen starts "+id)
		kitchen.order.advance(5,arena.survival,arena.advance_calendar)
		check(kitchen.order.state=="done" and arena.bag.count(product)==1 and is_equal_approx(arena.world_time-now,600) and is_equal_approx(energy-arena.survival.energy,2),"one dish costs ten minutes and two base energy: "+id)
		check(is_equal_approx(kitchen.fuel_left,7) and is_equal_approx(arena.bag.expiry_for(product),arena.world_time+259200),"three heat per batch and output freshness: "+id)
		arena.survival.hunger=20;arena.survival.sanity=40;arena.survival.daily_food.clear();arena.survival.buffs.clear();eat(product)
		check(arena.survival.hunger==20+info.cooked_hunger and arena.survival.sanity==40+info.food_sanity,"original food effects: "+product)
		check(arena.survival.buff_active("warm")==bool(info.get("food_buff","")=="warm"),"only soups activate warm buff: "+product)
		if info.get("food_buff","")=="warm":check(is_equal_approx(arena.survival.buffs.warm-arena.world_time,21600),"warm lasts six game hours")
	var smoked: Dictionary=arena.Items.info("smoked_meat")
	check(smoked.stack==2 and smoked.size==Vector2i.ONE and not smoked.has("shelf_days") and smoked.cooked_hunger==45,"smoked meat preserves original food effect but stack2")
	check(dry.RECIPES.size()==3 and dry.accepts("raw_meat") and dry.accepts("mushroom") and not dry.accepts("egg"),"rack accepts approved inputs only")
	fixture(dry,"FOOD-036");arena.survival.hunger=30;var now: float=arena.world_time;var energy: float=arena.survival.energy
	check(dry.approve() and arena.world_time==now and arena.survival.energy==energy-2,"smoking deposit costs2 without jumping time")
	check(not dry.approve() and arena.survival.energy==energy-2,"busy rack refuses duplicate fee")
	tick(86399);check(dry.order.state=="working" and arena.bag.count("smoked_meat")==0,"no early smoking output")
	tick(1);check(dry.order.state=="done" and arena.bag.count("smoked_meat")==1 and dry.left.entries.is_empty(),"exact day converts two raw meat into one smoked meat")
	tick(60);check(arena.bag.count("smoked_meat")==1,"no repeated smoking output")
	# Real preserved output becomes a kitchen input, not an injected finished dish.
	var record: Array=arena.bag.entries.duplicate(true);fixture(kitchen,"FOOD-013");arena.bag.entries.clear()
	for entry in record:arena.bag.add(entry.id,entry.quantity)
	arena.bag.add("egg",1,arena.world_time+259200);kitchen.fuel_left=10;arena.survival.hunger=30
	check(kitchen.approve(),"actual smoked output feeds smoked meat and egg recipe")
	kitchen.order.advance(5,arena.survival,arena.advance_calendar);check(arena.bag.count("smoked_meat_eggs")==1 and arena.bag.count("smoked_meat")==0 and arena.bag.count("egg")==0,"smoked meat meal consumes real ingredients once")
	fixture(dry,"FOOD-036");var expiry: float=arena.world_time+100000;arena.bag.entries.clear();arena.bag.add("raw_meat",2,expiry);arena.survival.hunger=30;dry.approve();tick(60);dry.cancel()
	check(dry.left.expiry_for("raw_meat")==expiry and arena.survival.energy==98,"cancel preserves raw freshness without fee refund")
	fixture(dry,"FOOD-036");arena.bag.entries.clear();arena.bag.add("raw_meat",2,arena.world_time+60);dry.approve();tick(120)
	check(dry.order.state=="cancelled" and dry.left.count("spoiled_food")==2 and arena.bag.count("smoked_meat")==0,"expired locked meat cancels instead of preserving")
	fixture(dry,"FOOD-036");dry.approve();dry.open();await process_frame;now=arena.world_time;await process_frame
	check(paused and arena.world_time==now,"open rack page freezes smoking clock");dry.close()
	fixture(dry,"FOOD-036");dry.approve();var deadline: float=dry.order.deadline;arena.home_site.stations[dry_id].maintenance=true;tick(3600)
	check(dry.order.deadline==deadline+3600 and dry.order.state=="working","maintenance pauses smoking")
	arena.home_site.stations[dry_id].maintenance=false;tick(86400);check(arena.bag.count("smoked_meat")==1,"smoking resumes after maintenance")
	fixture(dry,"FOOD-036");dry.approve();var previous:=ground("smoked_meat");arena.set_phase("field");tick(86400)
	check(arena.bag.count("smoked_meat")==0 and ground("smoked_meat")==previous+1,"away output stays at home station")
	arena.set_phase("home");fixture(dry,"FOOD-036");dry.approve();while arena.bag.add("paper",1)==0:pass
	previous=ground("smoked_meat");tick(86400);check(ground("smoked_meat")==previous+1,"full bag sends smoking output to ground")
	fixture(dry,"FOOD-036");arena.survival.energy=1;check(not dry.approve() and arena.bag.count("raw_meat")==2,"insufficient deposit preserves meat")

	# New dishes must also follow the existing electric alternative, not burn charcoal.
	var electric_id:=make("electric_kitchen",Vector2(936,1200));var electric=arena.homestead.facilities[electric_id]
	make("large_battery",Vector2(1080,1200))
	for id in NEW_IDS:
		fixture(electric,id);arena.survival.hunger=30
		for consumer in arena.power.loads.values():consumer.enabled=false
		arena.power.charge=1000;arena.power.dispatch(arena.world_time)
		var consumed: float=arena.power.consumed;var output: String=electric.RECIPES[electric.choice].outputs.keys()[0]
		check(electric.approve(),"electric kitchen accepts "+id)
		electric.order.advance(5,arena.survival,arena.advance_calendar)
		check(electric.order.state=="done" and arena.bag.count(output)==1 and is_equal_approx(arena.power.consumed-consumed,100),"electric dish uses exactly100Wh and produces once: "+id)
		check(electric.fuel_left==0,"electric cooking never consumes charcoal: "+id)
	fixture(kitchen,"FOOD-009");arena.bag.entries.clear();arena.bag.add("meat_soup",3,arena.world_time+259200)
	check(arena.bag.entries.size()==2 and arena.bag.entries[0].quantity==2,"stack2 splits three dishes across two cells")
	arena.survival.sanity=40;arena.survival.daily_food.clear();arena.survival.buffs.clear();arena.survival.hunger=0;eat("meat_soup");eat("meat_soup");eat("meat_soup")
	check(is_equal_approx(arena.survival.sanity,44.5),"same dish mental rewards remain full then half then zero")
	check(arena.survival.hunger==100 and is_equal_approx(arena.survival.energy_cost_scale(),.7),"meat foods activate fullness only through hunger threshold")
	arena.bag.entries.clear();arena.bag.add("roast_meat",1,arena.world_time+1);tick(2)
	check(arena.bag.count("roast_meat")==0 and arena.bag.count("spoiled_food")==1,"cooked meat expires through existing backpack lifecycle")
	fixture(dry,"FOOD-036");dry.approve();previous=ground("raw_meat");arena.home_durability.begin_battle();arena.home_durability.hit(dry_id,150)
	check(not arena.homestead.facilities.has(dry_id) and ground("raw_meat")==previous+2,"destroyed rack spills locked meat once")
	check(not arena.persistence_enabled,"test saves remain off")
	arena.free();paused=false;print("MEAT FOOD: ",checks," checks; failed=",failed);quit(1 if failed else 0)
