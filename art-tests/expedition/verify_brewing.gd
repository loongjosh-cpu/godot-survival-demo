extends "res://expedition/verify_home_raid.gd"
const Back=preload("res://systems/background_order.gd")
var brewer
var station_id: String
func clean(id: String="BREW-004"):
	paused=false;arena.ui.menu_open=false;brewer.active=false;brewer.frame.hide()
	brewer.order=brewer.create_order();brewer.left.entries.clear();brewer.batch_count=1;arena.bag.entries.clear()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);restore_body();arena.survival.sanity=50;arena.world_time=8*3600;arena.medical=arena.medical.get_script().new()
	for i in range(brewer.RECIPES.size()):
		if brewer.RECIPES[i].id==id:brewer.choice=i
	for item in brewer.RECIPES[brewer.choice].inputs:arena.bag.add(item,brewer.RECIPES[brewer.choice].inputs[item])
	near(station_id)
func ground(id: String) -> int:
	var count:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="home" and entry.id==id:count+=entry.quantity
	return count
func verify():
	await setup();station_id=make("brewer",Vector2(600,1200));brewer=arena.homestead.facilities[station_id]
	check(arena.home_site.stations[station_id].foot.size==Vector2(48,48) and arena.home_durability.ledger.assets[station_id].maximum==150,"brewer builds actual2x2 production facility with150 durability")
	check(not arena.power.workers.has(station_id) and brewer.RECIPES.size()==16,"brewer requires no power and only enables existing crop recipes")
	clean();var now: float=arena.world_time;var energy: float=arena.survival.energy;var deposit_fee: float=2*arena.survival.energy_cost_scale()
	check(brewer.approve() and arena.world_time==now and is_equal_approx(arena.survival.energy,energy-deposit_fee),"deposit costs approved base2 with current modifiers and no game time")
	var locked: Dictionary={}
	for entry in brewer.left.entries:locked[entry.id]=int(locked.get(entry.id,0))+int(entry.get("locked",0))
	check(locked=={"potato":5,"raw_water":2} and brewer.left.count("potato")==0 and arena.bag.entries.is_empty(),"batch locks five crop and two water once, excluding locked quantities from reusable stock")
	check(not brewer.approve() and is_equal_approx(arena.survival.energy,energy-deposit_fee),"busy station refuses duplicate start without extra fee")
	brewer.order.advance(99999,arena.survival,arena.advance_calendar)
	check(arena.world_time==now and brewer.order.progress==0,"holding work cannot fast-forward background recipe")
	arena.advance_calendar(43199)
	check(brewer.order.state=="working" and arena.bag.count("fermented_liquid")==0,"no early output before twelve game hours")
	arena.advance_calendar(1)
	check(brewer.order.state=="done" and arena.bag.count("fermented_liquid")==2 and brewer.left.entries.is_empty(),"exact twelve-hour completion delivers two nearby and consumes locked input once")
	arena.advance_calendar(3600);check(arena.bag.count("fermented_liquid")==2 and brewer.order.state=="done","no automatic repeat or duplicated output")
	clean();now=arena.world_time;energy=arena.survival.energy;arena.bag.entries.clear()
	check(not brewer.approve() and arena.survival.energy==energy and arena.world_time==now,"missing ingredients do not charge deposit")
	clean();arena.survival.energy=1
	check(not brewer.approve() and brewer.left.entries.is_empty(),"insufficient full deposit energy refuses atomically")
	clean();arena.bag.entries.clear();arena.bag.add("potato",5);arena.bag.add("water",2)
	check(brewer.approve() and brewer.order.recipe.inputs.get("water",0)==2,"existing safe-water substitution works without raw water")
	var deadline: float=brewer.order.deadline;arena.ui.toggle_character();now=arena.world_time;await process_frame;await process_frame
	check(paused and arena.world_time==now and brewer.order.deadline==deadline,"B panel freezes shared fermentation calendar");arena.ui.back()
	brewer.cancel();check(brewer.left.count("potato")==5 and brewer.left.count("water")==2,"cancel unlocks original materials without duplicate inventory")
	clean();var expiry: float=arena.world_time+500;arena.bag.entries.clear();arena.bag.add("potato",5,expiry);arena.bag.add("raw_water",2);check(brewer.approve(),"perishable crop starts fermentation")
	arena.advance_calendar(300);brewer.cancel()
	check(brewer.left.expiry_for("potato")==expiry,"cancel preserves original crop freshness")
	clean();expiry=arena.world_time+500;arena.bag.entries.clear();arena.bag.add("potato",5,expiry);arena.bag.add("raw_water",2);brewer.approve();arena.advance_calendar(1000)
	check(brewer.order.state=="cancelled" and brewer.left.count("spoiled_food")==5 and arena.bag.count("fermented_liquid")==0,"large jump cancels exactly at spoiled ingredients without creating fermentation output")
	clean();brewer.approve();var previous: int=ground("fermented_liquid");arena.set_phase("field");arena.advance_calendar(43200)
	check(brewer.order.state=="done" and arena.bag.count("fermented_liquid")==0 and ground("fermented_liquid")==previous+2,"field completion drops in home without teleporting resources to carried bag")
	var home_only:=true
	for entry in arena.drops.entries.values():
		if entry.id=="fermented_liquid":home_only=home_only and not arena.drops.observable(entry)
	check(home_only,"offscreen home fermentation drops remain hidden on school map");arena.set_phase("home")
	clean();brewer.approve();previous=ground("fermented_liquid");arena.home_site.change_level(1,Vector2(888,710));arena.advance_calendar(43200)
	check(arena.bag.count("fermented_liquid")==0 and ground("fermented_liquid")==previous+2,"different home floor completion also drops at correct station floor");arena.home_site.change_level(0,Vector2(816,1296))
	clean();brewer.approve();arena.bag.add("wood",60);previous=ground("fermented_liquid");arena.advance_calendar(43200)
	check(brewer.order.state=="done" and arena.bag.count("fermented_liquid")==0 and ground("fermented_liquid")==previous+2,"full nearby backpack overflows batch to actual ground once")
	clean("BREW-003");brewer.open();await process_frame
	check(paused and brewer.frame.get_node("CraftButton").text=="投料发酵","actual recipe page shows background action rather than held work")
	check(brewer.frame.get_node("BatchCount").get_child(0).disabled and brewer.frame.get_node("BatchCount").get_child(2).disabled,"one-batch limit also enforced in UI");brewer.close()
	clean();brewer.approve();arena.home_durability.begin_battle();var raw_before: int=ground("potato")
	var result: Dictionary=arena.home_durability.hit(station_id,150)
	check(result.get("destroyed",false) and ground("potato")==raw_before+5 and not arena.homestead.facilities.has(station_id),"destroyed fermentation facility spills original raw materials and unregisters background task")
	check(not arena.persistence_enabled,"brewing leaves saves off")
	arena.free();paused=false;print("BREWING: ",checks," checks; failed=",failed);quit(1 if failed else 0)
