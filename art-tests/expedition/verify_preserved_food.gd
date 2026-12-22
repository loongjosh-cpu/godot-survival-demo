extends "res://expedition/verify_compost.gd"
var dry
var vat
var dry_id: String
var vat_id: String
func fixture(panel,id: String):
	brewer=panel;station_id=panel.station_id;clean(id)
func eat(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:arena.use_item(i);return
	assert(false,"missing food "+id)
func verify():
	await setup();dry_id=make("drying_rack",Vector2(600,1200));vat_id=make("pickling_vat",Vector2(744,1200));dry=arena.homestead.facilities[dry_id];vat=arena.homestead.facilities[vat_id]
	check(arena.home_site.stations[dry_id].foot.size==Vector2(48,24) and arena.home_site.stations[vat_id].foot.size==Vector2(24,24),"approved two-by-one rack and one-tile vat build with real footprints")
	check(arena.home_durability.ledger.assets[dry_id].maximum==150 and arena.home_durability.ledger.assets[vat_id].maximum==150,"both preserve facilities have production durability")
	check(not arena.power.workers.has(dry_id) and not arena.power.workers.has(vat_id),"both background facilities have no energy load")
	check(dry.RECIPES.size()==3 and vat.RECIPES.size()==2,"approved smoking and raisins join existing preserve recipes")
	check(dry.accepts("mushroom") and not dry.accepts("potato") and vat.accepts("tomato") and not vat.accepts("herb") and not vat.accepts("water"),"inputs follow mushroom-only and existing cooked-vegetable whitelist")
	fixture(dry,"FOOD-034");var now: float=arena.world_time;var energy: float=arena.survival.energy;var fee: float=2*arena.survival.energy_cost_scale()
	check(dry.approve() and arena.world_time==now and is_equal_approx(arena.survival.energy,energy-fee),"drying charges instantaneous two energy without advancing calendar")
	check(not dry.approve() and is_equal_approx(arena.survival.energy,energy-fee),"one rack cannot charge or start a second batch")
	tick(86399);check(dry.order.state=="working" and arena.bag.count("dried_mushrooms")==0,"drying does not finish before24 hours")
	tick(1);check(dry.order.state=="done" and arena.bag.count("dried_mushrooms")==1,"two mushrooms produce exactly one dried food at24 hours")
	arena.survival.hunger=30;arena.survival.sanity=40;arena.survival.food_left=0;eat("dried_mushrooms")
	check(arena.survival.hunger==55 and arena.survival.sanity==40 and arena.survival.food_left==0,"dried food restores25 hunger without fullness or sanity gain")
	fixture(vat,"FOOD-031");arena.bag.entries.clear();arena.bag.add("carrot",1);arena.bag.add("tomato",1)
	check(vat.approve() and vat.order.recipe.inputs=={"carrot":1,"tomato":1},"mixed cooked vegetables form one pickle batch")
	tick(86400);check(arena.bag.count("pickled_vegetables")==1,"mixed batch produces one pickled vegetable")
	arena.survival.hunger=30;arena.survival.food_left=0;eat("pickled_vegetables")
	check(arena.survival.hunger==50 and arena.survival.food_left==0,"pickled vegetables restore20 hunger without fullness")
	fixture(vat,"FOOD-031");arena.bag.entries.clear();arena.bag.add("carrot",2)
	check(vat.approve() and vat.order.recipe.inputs=={"carrot":2},"vegetables may be two portions of same species")
	vat.cancel();check(vat.left.count("carrot")==2,"cancel unlocks the actual selected vegetable rather than default potato")
	fixture(vat,"FOOD-032");check(vat.approve(),"three cucumbers start their original dedicated recipe")
	tick(86400);check(arena.bag.count("pickled_cucumber")==1 and arena.bag.count("cucumber")==0,"cucumber recipe conserves three-to-one quantities")
	arena.survival.hunger=30;arena.survival.sanity=40;arena.survival.food_left=0;eat("pickled_cucumber")
	check(arena.survival.hunger==48 and arena.survival.sanity==42 and arena.survival.food_left==0,"pickled cucumber restores18 hunger and2 sanity without fullness")
	for id in ["dried_mushrooms","pickled_vegetables","pickled_cucumber"]:
		var item: Dictionary=arena.Items.info(id)
		check(item.stack==3 and item.size==Vector2i.ONE and arena.Items.quality(id)==2 and not item.has("shelf_days"),"approved one-cell green stack3 nonperishable item: "+id)
	fixture(dry,"FOOD-034");var expiry: float=arena.world_time+172800;arena.bag.entries.clear();arena.bag.add("mushroom",2,expiry);dry.approve();tick(60);dry.cancel()
	check(dry.left.expiry_for("mushroom")==expiry,"cancelling drying preserves original mushroom expiry")
	fixture(dry,"FOOD-034");arena.bag.entries.clear();arena.bag.add("mushroom",2,arena.world_time+60);dry.approve();tick(120)
	check(dry.order.state=="cancelled" and dry.left.count("spoiled_food")==2 and arena.bag.count("dried_mushrooms")==0,"expired locked input cancels rather than making free preserved food")
	fixture(vat,"FOOD-032");vat.open();await process_frame
	check(paused and vat.frame.get_node("CraftButton").text=="投料腌制","real vat menu labels the actual action")
	vat.close();vat.approve();arena.ui.toggle_character();now=arena.world_time;await process_frame
	check(paused and arena.world_time==now,"inventory pause freezes preserving time");arena.ui.back()
	fixture(vat,"FOOD-032");vat.approve();var previous:=ground("pickled_cucumber");arena.set_phase("field");tick(86400)
	check(arena.bag.count("pickled_cucumber")==0 and ground("pickled_cucumber")==previous+1,"offsite preserved food drops at facility rather than carried bag")
	arena.set_phase("home");fixture(dry,"FOOD-034");dry.approve();arena.bag.add("wood",60);previous=ground("dried_mushrooms");tick(86400)
	check(ground("dried_mushrooms")==previous+1 and arena.bag.count("dried_mushrooms")==0,"full bag drying completion falls to real ground")
	fixture(vat,"FOOD-032");vat.approve();arena.home_durability.begin_battle();previous=ground("cucumber");arena.home_durability.hit(vat_id,150)
	check(not arena.homestead.facilities.has(vat_id) and ground("cucumber")==previous+3,"destroyed preserving facility spills original locked input once")
	check(not arena.persistence_enabled,"preserving leaves saves off")
	arena.free();paused=false;print("PRESERVED FOOD: ",checks," checks; failed=",failed);quit(1 if failed else 0)
