extends "res://expedition/verify_home_raid.gd"
var values: Array=[]
func supply_roll() -> float:return float(values.pop_front()) if not values.is_empty() else .99
func close_notice():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
func verify():
	await setup();arena.raids.enabled=false
	var id: String=make("hunting_trap",Vector2(600,1104));var butcher: String=make("butcher_table",Vector2(744,1104));var hunt=arena.hunting
	hunt.random_value=supply_roll
	check(hunt.traps.has(id) and arena.home_site.stations[id].max_health==150 and arena.home_site.stations[butcher].max_health==150,"real trap and butcher construction register production durability")
	check(hunt.CAPTURE_RATE==.30 and hunt.EGG_RATE==.20,"confirmed capture and bird egg probabilities are exact")
	var total:=0.0
	for animal in hunt.ANIMALS.data:total+=animal.weight
	check(total==100 and hunt.ANIMALS.data.size()==13,"ten small weights total one hundred with thirteen carcass types")
	for animal in hunt.ANIMALS.data:
		var info: Dictionary=arena.Items.info(animal.carcass)
		check(info.stack==1 and info.shelf_days==3 and arena.ui.icon(animal.carcass)!=null,"carcass specification and body-class icon "+animal.id)
	arena.world_time=86399.5;arena.survival.hunger=50;arena.survival.sanity=50;arena.survival.water=100;values=[0,.4,.1]
	arena.advance_calendar(.25)
	check(hunt.traps[id].records.is_empty() and values.size()==3,"no capture before exact midnight")
	arena.advance_calendar(.25)
	check(hunt.traps[id].records.size()==2 and hunt.traps[id].records[0].id=="carcass_pigeon" and hunt.traps[id].records[1].id=="egg","midnight weighted bird capture rolls egg once")
	check(hunt.traps[id].captured_at==86400 and hunt.traps[id].records[0].expires_at==345600,"freshness begins at capture rather than collection")
	var rolls: int=hunt.traps[id].rolls;hunt.advance(86399,86400)
	check(hunt.traps[id].rolls==rolls and hunt.traps[id].records.size()==2,"replaying same midnight cannot reroll or duplicate")
	arena.world_time=3*86400;hunt.advance(86400,arena.world_time)
	check(hunt.traps[id].rolls==rolls and hunt.traps[id].records.size()==2,"uncollected capture skips later daily rolls")
	near(id);arena.bag.entries.clear();arena.survival.energy=10;var energy: float=arena.survival.energy;var clock: float=arena.world_time
	check(hunt.collect(id) and arena.bag.count("carcass_pigeon")==1 and arena.bag.count("egg")==1,"E-style collection delivers corpse and egg")
	check(arena.world_time==clock and is_equal_approx(energy-arena.survival.energy,1),"collection is instantaneous with one base energy")
	check(arena.bag.entries.filter(func(e):return e.id=="carcass_pigeon")[0].expires_at==345600,"collection preserves age of waiting carcass")
	check(not hunt.collect(id) and arena.survival.energy==9,"repeated collection cannot duplicate items or consume extra energy")
	values=[.3];hunt.advance(3*86400,4*86400);check(hunt.traps[id].records.is_empty(),"capture roll equal to thirty percent is outside success interval")
	values=[0,.4,.2];hunt.advance(4*86400,5*86400)
	check(hunt.traps[id].records.size()==1 and hunt.traps[id].records[0].id=="carcass_pigeon","egg boundary equal to twenty percent does not award egg")
	arena.world_time=5*86400;near(id);arena.survival.energy=0;var payload: Array=hunt.records(id)
	check(not hunt.collect(id) and hunt.records(id)==payload,"zero energy collection retains complete capture")
	close_notice();arena.survival.energy=10;arena.bag.entries.clear()
	while arena.bag.add("paper",1)==0:pass
	check(hunt.collect(id) and hunt.traps[id].records.is_empty(),"full backpack collects to safe ground")
	var dropped: Array=arena.drops.entries.values().filter(func(e):return e.id=="carcass_pigeon")
	check(dropped.size()==1 and dropped[0].expires_at==8*86400,"overflow corpse keeps original expiry on ground")
	# Maintenance suppresses, rather than defers, the midnight chance.
	arena.home_site.stations[id].maintenance=true;rolls=hunt.traps[id].rolls;values=[0,.01];hunt.advance(5*86400,6*86400)
	check(hunt.traps[id].rolls==rolls and hunt.traps[id].last_day==6,"maintenance skips midnight without accumulating chances")
	arena.home_site.stations[id].maintenance=false;hunt.advance(6*86400,6*86400+10)
	check(hunt.traps[id].records.is_empty(),"maintenance completion does not backfill missed midnight")
	hunt.advance(6*86400+10,7*86400);check(hunt.traps[id].records[0].id=="carcass_rat","next valid midnight resumes chance")
	arena.world_time=10*86400;hunt.advance(7*86400,arena.world_time)
	check(hunt.records(id)[0].id=="spoiled_food" and not hunt.records(id)[0].has("expires_at"),"uncollected carcass spoils at three days")
	check(hunt.traps[id].records.size()==1,"spoilage does not clear capture and restart farming")
	# No automatic tests run through paused simulation.
	var day: int=hunt.traps[id].last_day;paused=true;hunt.advance(10*86400,11*86400);check(hunt.traps[id].last_day==day,"menu pause freezes capture decisions");paused=false
	near(id);arena.survival.energy=10;arena.bag.entries.clear();hunt.collect(id)
	# Complete a new trap just one second before midnight: no 24-hour requirement.
	arena.world_time=12*86400-601;var late: String=make("hunting_trap",Vector2(888,1104));arena.home_site.stations[id].maintenance=true;values=[0,.01]
	check(arena.world_time==12*86400-1,"fixture construction completes one second before midnight")
	arena.advance_calendar(1)
	check(hunt.traps[late].records.size()==1,"newly completed trap participates at next midnight without waiting a full day")
	near(late);arena.bag.entries.clear();arena.survival.energy=10
	while arena.bag.add("paper",1)==0:pass
	payload=hunt.records(late);energy=arena.survival.energy
	arena.home_site.stations["_blocked_floor"]={"id":"_blocked_floor","floor":0,"enabled":true,"foot":Rect2(0,0,1728,1920)}
	check(not hunt.collect(late) and hunt.records(late)==payload and arena.survival.energy==energy,"unsafe delivery rejects capture and energy atomically")
	arena.home_site.stations.erase("_blocked_floor");close_notice()
	# Every table recipe executes through the ordinary locked-input work order.
	arena.home_site.stations[id].maintenance=false;near(butcher);var panel=arena.homestead.facilities[butcher]
	for recipe in panel.RECIPES:
		arena.bag.entries.clear();panel.left.entries.clear();panel.order=panel.create_order();panel.choice=panel.RECIPES.find(recipe);restore_body();arena.survival.hunger=50
		for item in recipe.inputs:panel.left.add(item,int(recipe.inputs[item]),arena.world_time+259200)
		check(panel.approve(),"approved original butcher recipe starts "+recipe.id)
		energy=arena.survival.energy;panel.order.advance(15,arena.survival,arena.advance_calendar)
		var correct:=true
		for item in recipe.outputs:correct=correct and arena.bag.count(item)==int(recipe.outputs[item])
		check(correct and panel.order.state=="done" and is_equal_approx(energy-arena.survival.energy,3),"butcher output and per-unit base energy conserve "+recipe.id)
	panel.open();panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="HUNT-012")[0])
	var boar_card=panel.recipe_buttons.filter(func(card):return card.name=="Recipe_HUNT-012")[0]
	check(boar_card.item_id=="carcass_boar" and boar_card.tooltip_extra.contains("油脂") and boar_card.tooltip_extra.contains("骨头"),"butcher cards identify source species and disclose all byproducts")
	panel.close();panel.return_recipe_materials()
	# Two corpses of the same kind retain distinct ages during automatic preparation.
	arena.bag.entries.clear();panel.left.entries.clear();panel.order=panel.create_order();var rat: Dictionary=panel.RECIPES.filter(func(r):return r.id=="HUNT-001")[0]
	arena.bag.add("carcass_rat",1,arena.world_time+1);arena.bag.add("carcass_rat",1,arena.world_time+10000)
	var fresh: float=arena.world_time+10000;panel.select_recipe(rat)
	check(panel.left.entries[0].expires_at==fresh and arena.bag.entries[0].expires_at<fresh,"automatic preparation preserves selected individual corpse expiry")
	check(panel.approve(),"fresh selected corpse begins work while older same-kind corpse stays in bag")
	panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("raw_meat")==1 and arena.bag.count("spoiled_food")==1,"older unselected corpse expires without spoiling fresh locked input")
	arena.bag.entries.clear();panel.left.entries.clear();panel.order=panel.create_order();panel.choice=panel.RECIPES.find(rat);panel.left.add("carcass_rat",1,arena.world_time+60)
	panel.approve();panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(panel.order.state=="cancelled" and panel.left.count("spoiled_food")==1 and arena.bag.count("raw_meat")==0,"locked carcass expiring mid-work cancels without a ghost output")
	# Destruction and demolition must scatter stored captures exactly once.
	near(late);arena.home_durability.ledger.live=true;var expected: Array=hunt.records(late);arena.home_durability.hit(late,999)
	check(not hunt.traps.has(late) and arena.home_site.stations[late].destroyed,"enemy destruction removes active trap lifecycle")
	var dead: Array=arena.drops.entries.values().filter(func(e):return e.source=="destroyed_facility" and e.id==expected[0].id)
	check(dead.size()==1 and dead[0].expires_at==expected[0].expires_at,"enemy destruction scatters pending capture once with age intact")
	arena.home_durability.ledger.live=false
	# Every configured small species can be selected at its exact weight interval.
	arena.home_durability.ledger.live=false;hunt.traps[id].records.clear();var cursor:=0.0;var day_index: int=hunt.traps[id].last_day
	for animal in hunt.ANIMALS.data:
		if animal.weight<=0:continue
		values=[0,(cursor+float(animal.weight)*.5)/100,.99];cursor+=float(animal.weight)
		hunt.advance(day_index*86400,(day_index+1)*86400);day_index+=1
		check(hunt.traps[id].records[0].id==animal.carcass,"weighted capture interval selects "+animal.id)
		if animal.id!="badger":hunt.traps[id].records.clear()
	arena.world_time=day_index*86400+60;restore_body();near(id)
	var preserved: Array=hunt.records(id);var manager=arena.maintenance
	check(manager.begin(id,"move",Vector2(600,1200),0),"filled trap enters normal zero-energy facility move")
	manager.progress(id,5)
	check(not manager.jobs.has(id) and hunt.records(id)==preserved and arena.home_site.stations[id].foot.position==Vector2(600,1200),"move keeps exact capture and expiry instead of resetting trap")
	near(id);check(manager.begin(id,"demolish"),"filled trap can enter approved demolition")
	manager.progress(id,5)
	var scattered: Array=arena.drops.entries.values().filter(func(e):return e.source=="demolished_facility" and e.id=="carcass_badger")
	check(not hunt.traps.has(id) and scattered.size()==1 and scattered[0].expires_at==preserved[0].expires_at,"demolition removes trap and scatters capture once without freshness reset")
	# End-to-end resource chain: real captures, slaughter batch, then existing leather armor.
	var sewing: String=make("sewing_table",Vector2(984,1200));var chain: Array=[]
	for point in [Vector2(600,1200),Vector2(648,1200),Vector2(696,1200),Vector2(984,1104)]:chain.append(make("hunting_trap",point))
	var midnight: float=(floori(arena.world_time/86400)+1)*86400.0
	arena.world_time=midnight-1;values=[0,.2,0,.2,0,.2,0,.2];arena.advance_calendar(1)
	check(chain.all(func(key):return hunt.traps[key].records[0].id=="carcass_rabbit"),"four real midnight captures generate weighted rabbits for resource-chain test")
	for key in chain:near(key);hunt.collect(key)
	check(arena.bag.count("carcass_rabbit")==4,"four capture collections deliver four actual carcasses")
	near(butcher);panel.batch_count=4;panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="HUNT-006")[0]);check(panel.approve(),"actual collected carcasses prepare a four-unit slaughter batch")
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("raw_meat")==8 and arena.bag.count("leather")==4 and arena.bag.count("bone")==4,"slaughter batch returns approved meat leather and bones without injecting outputs")
	near(sewing);var sewing_panel=arena.homestead.facilities[sewing];sewing_panel.select_recipe(sewing_panel.RECIPES.filter(func(r):return r.id=="GEAR-030")[0])
	check(sewing_panel.approve(),"actual hunted leather enters existing approved armor recipe")
	sewing_panel.order.advance(15,arena.survival,arena.advance_calendar)
	var armor_index:=-1
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="leather_armor":armor_index=i
	check(armor_index>=0 and arena.bag.count("leather")==0 and arena.backpacks.equip(armor_index),"hunting-to-armor chain consumes four leather and equips one real armor")
	check(arena.backpacks.armor_entry.armor.current==160 and arena.bag.count("leather_armor")==0,"chain ends with one fresh equipped armor rather than duplicated inventory")
	# Shared calendar, rather than visible scene, drives midnight checks.
	var active: String=chain[0];var previous_rolls: int=hunt.traps[active].rolls
	arena.set_phase("field");arena.world_time=(floori(arena.world_time/86400)+1)*86400.0-1;values=[];arena.advance_calendar(1,true,5)
	check(hunt.traps[active].rolls==previous_rolls+1,"shared calendar advances trap chance while player explores school")
	arena.set_phase("home");arena.home_site.change_level(1,Vector2(888,710));previous_rolls=hunt.traps[active].rolls
	arena.world_time=(floori(arena.world_time/86400)+1)*86400.0-1;arena.advance_calendar(1)
	check(hunt.traps[active].rolls==previous_rolls+1,"off-floor trap still advances at midnight")
	values=[1];check(hunt.roll()<1,"closed RNG endpoint is normalized for weighted selection")
	check(not arena.persistence_enabled,"hunting keeps gameplay saves disabled")
	arena.free();paused=false;await process_frame;print("HUNTING: ",checks," checks; failed=",failed);quit(1 if failed else 0)
