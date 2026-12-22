extends SceneTree
const Plant = preload("res://systems/plant_state.gd")
const Bag = preload("res://expedition/bag.gd")
var arena
var checks:=0
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func outside(time: float) -> Dictionary:
	var hour:=fmod(time/3600,24)
	return {"light_level":2 if hour>=6 and hour<18 else 0,"temperature":22.0}
func near(id: String):
	var r: Rect2=arena.home_site.stations[id].foot
	arena.player.position=Vector2(r.get_center().x,r.end.y+24); arena.player.velocity=Vector2.ZERO
func restore_body():
	arena.health=100; arena.survival.hunger=100; arena.survival.water=100; arena.survival.energy=100
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.set_physics_process(false); arena.home_site.set_physics_process(false);arena.weather.force("clear",false)
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
	var system=arena.homestead; var build=arena.construction
	var model=Plant.new(); model.sow(system.crop("potato")); model.water_until=2000000
	model.advance(17.5*3600,30*3600,outside)
	check(is_equal_approx(model.growth,0.5),"17:30 sowing receives only half an hour before night, not a free whole hour")
	model.advance(30*3600,42*3600,outside)
	check(is_equal_approx(model.growth,12.5),"daylight resumes growth at six and stops at eighteen")
	model.growth=0; model.water_until=7*3600; model.advance(6*3600,18*3600,outside)
	check(is_equal_approx(model.growth,1),"watering deadline truncates a large time step exactly")
	model.growth=0; model.fertilized=true; model.water_until=1000000; model.advance(6*3600,7*3600,outside)
	check(is_equal_approx(model.growth,1.3),"fertilizer increases only this growth round by thirty percent")
	model.growth=0; model.fertilized=false; model.advance(6*3600,78*3600,outside)
	check(model.mature() and is_equal_approx(model.growth,36),"potato matures after thirty-six effective daylight hours and cannot overproduce")
	var indoor=Plant.new(); indoor.sow(system.crop("cabbage")); indoor.water_until=1000000
	indoor.advance(6*3600,18*3600,func(_time): return {"light_level":1,"temperature":22.0})
	check(indoor.growth==0,"indoor weak light pauses crops without deleting them")
	arena.bag.entries.clear(); arena.bag.add("wood",2)
	check(build.begin("small_planter",Vector2(600,1032)),"small planter uses approved two wood construction recipe")
	var id: String=build.projects.keys()[0]; near(id); build.advance_project(id,5)
	check(arena.home_site.stations[id].kind=="planter" and arena.home_site.stations[id].plants.size()==1,"construction creates a real one-slot planter rather than storage")
	check(not system.start_action(id,0,"sow"),"missing species seed does not start or consume a planting job")
	arena.bag.add("seeds",1); arena.bag.add("raw_water",3)
	check(system.start_action(id,0,"sow") and arena.bag.count("seeds")==0,"sowing reserves one real species-specific seed")
	var key: String=system.job_key(id,0)
	var before: float=arena.world_time; system.advance_job(key,2.5)
	check(arena.home_site.stations[id].plants[0].crop.is_empty() and is_equal_approx(arena.world_time-before,300),"half sow job advances five game minutes without granting crop early")
	paused=true; var progress: float=system.jobs[key].progress; system.advance_job(key,10)
	check(system.jobs[key].progress==progress,"inventory/menu pause freezes farming work")
	paused=false; system.advance_job(key,2.5)
	var plant=arena.home_site.stations[id].plants[0]
	check(plant.crop.id=="potato" and plant.water_until==0,"completed sow creates dry crop with zero free growth")
	check(system.start_action(id,0,"water") and arena.bag.count("raw_water")==2,"watering consumes one raw water, never drinking water")
	system.advance_job(key,5)
	check(is_equal_approx(plant.water_until-arena.world_time,86400),"watering duration begins at task completion and lasts twenty-four game hours")
	var starting: float=plant.growth; arena.advance_calendar(3600)
	check(is_equal_approx(plant.growth-starting,1),"unified calendar advances placed outdoor planter")
	arena.bag.add("fertilizer",1); system.start_action(id,0,"fertilize"); system.advance_job(key,5)
	check(plant.fertilized and not system.start_action(id,0,"fertilize"),"fertilizer cannot stack twice in one round")
	plant.growth=plant.target(); arena.bag.entries.clear(); arena.bag.add("iron",200)
	check(not system.start_action(id,0,"harvest") and plant.mature(),"full backpack leaves mature crop and seed safely on plant")
	arena.bag.entries.clear(); system.start_action(id,0,"harvest"); system.advance_job(key,5)
	check(arena.bag.count("potato")==6 and arena.bag.count("seeds")==1 and plant.crop.is_empty(),"harvest commits yield and exactly one replacement seed atomically")
	check(arena.bag.entries[0].has("expires_at"),"harvested vegetables receive game-calendar freshness deadline")
	var deadline: float=arena.bag.entries[0].expires_at
	arena.player.position=Vector2(1152,564); arena.home_site.interact("storage")
	check(arena.transfer_from_bag(0,2) and arena.grid_for_store().entries[0].expires_at==deadline,"moving vegetables into shared storage preserves original expiry")
	check(arena.transfer_from_store("potato") and arena.bag.expiry_for("potato")==deadline,"withdrawing and merging stored vegetables cannot refresh expiry")
	arena.ui.back(); arena.stash.clear(); arena.storage_grids.clear()
	plant.sow(system.crop("cabbage")); plant.water_until=arena.world_time+86400
	arena.set_phase("field"); arena.advance_calendar(3600,true,0)
	check(is_equal_approx(plant.growth,1),"crops continue growing in their home environment while player is in school")
	arena.set_phase("home"); arena.home_site.change_level(-1,Vector2(876,780)); arena.advance_calendar(3600)
	check(is_equal_approx(plant.growth,2),"visiting basement does not make an outdoor planter lose sunlight")
	arena.home_site.change_level(0,Vector2(876,1204)); plant.clear()
	near(id); arena.bag.entries.clear(); arena.bag.add("seeds",1)
	check(system.start_action(id,0,"sow"),"cancel overflow fixture reserves a seed")
	arena.bag.add("iron",200); system.cancel_action(key)
	var refund: Dictionary={}
	for station in arena.home_site.stations.values():
		if station.get("refund",false): refund=station
	check(not refund.is_empty() and refund.grid.count("seeds")==1 and refund.no_collision,"full original source creates a finite take-only farming refund packet")
	arena.bag.entries.clear(); build.selected_storage=refund.id; arena.ui.page="storage"; arena.player.position=refund.position+Vector2(0,24)
	check(arena.transfer_from_store("seeds") and arena.bag.count("seeds")==1,"farming overflow refund can be recovered through normal inventory")
	build.selected_storage="storage"
	var first=Bag.new(); var second=Bag.new(); first.add("potato",3,arena.world_time+3600)
	check(first.drag_entry(0,1,0,1) and first.entries[1].expires_at==first.entries[0].expires_at,"split food inherits original freshness")
	second.add("potato",2,arena.world_time+7200); second.add("potato",1,first.entries[0].expires_at)
	check(second.entries[0].expires_at==first.entries[0].expires_at,"merging food keeps worse freshness rather than refreshing it")
	second.organize(); check(second.entries[0].expires_at==first.entries[0].expires_at,"one-click organization retains freshness")
	second.expire(arena.world_time+3600)
	check(second.count("spoiled_food")==3 and second.count("potato")==0,"expired food converts without changing item quantity")
	arena.bag.entries.clear(); arena.bag.add("wood",3); arena.bag.add("iron",2); arena.player.position=Vector2(876,1204)
	check(build.begin("basic_kitchen",Vector2(744,1032)),"kitchen uses approved three wood and two iron construction recipe")
	var kitchen_id: String=build.projects.keys()[0]; near(kitchen_id); build.advance_project(kitchen_id,10)
	var kitchen=system.kitchens[kitchen_id]
	check(kitchen.left.columns==6 and kitchen.right==arena.bag,"kitchen owns raw grid and delivers outputs directly to live backpack")
	kitchen.open(); check(paused and arena.ui.has_open_workbench(),"kitchen page participates in global pause and menu routing")
	arena.bag.add("potato",1); arena.bag.add("cabbage",1)
	check(not kitchen.approve() and kitchen.left.entries.is_empty(),"no fuel rejects cooking before locking ingredients")
	arena.bag.add("charcoal",1); check(kitchen.load_fuel() and kitchen.fuel_left==10,"one charcoal provides exactly ten heat in device")
	check(kitchen.approve() and not paused and kitchen.order.recipe.inputs.size()==2,"generic cooked meal accepts mixed vegetables and closes work page")
	kitchen.order.advance(2.5,arena.survival,arena.advance_calendar)
	check(is_equal_approx(kitchen.fuel_left,8.5) and kitchen.right.count("cooked_meal")==0,"half batch spends 1.5 heat and produces nothing early")
	kitchen.cancel(); check(is_equal_approx(kitchen.fuel_left,8.5) and kitchen.left.count("potato")==1 and kitchen.left.count("cabbage")==1,"cancel unlocks real ingredients but retains spent fuel")
	check(not kitchen.unload_fuel(),"partly consumed charcoal cannot be extracted as a new whole item")
	check(kitchen.approve(),"remaining fuel can restart a batch")
	kitchen.fuel_left=0.6; kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(is_equal_approx(kitchen.order.progress,0.2) and kitchen.right.count("cooked_meal")==0,"less than one batch of fuel can start but pauses exactly at depletion")
	arena.bag.add("charcoal",1); kitchen.load_fuel(); kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.right.count("cooked_meal")==1 and is_equal_approx(kitchen.fuel_left,7.6),"refilling resumes remaining progress without double heat fee")
	check(arena.bag.count("cooked_meal")==1,"finished meal is already in backpack without a collection step")
	var meal: int=-1
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="cooked_meal": meal=i
	arena.survival.hunger=10; arena.survival.sanity=50; arena.use_item(meal)
	check(arena.survival.hunger==50 and arena.survival.food_left==0 and is_equal_approx(arena.survival.energy_cost_scale(),1.0),"meal below fullness threshold restores hunger without obsolete timed buff")
	arena.bag.entries.clear(); arena.bag.add("potato",2); kitchen.left.entries.clear(); kitchen.choice=1; kitchen.open(); kitchen.approve()
	for entry in kitchen.left.entries: entry.expires_at=arena.world_time+1
	var expiry_start: float=arena.world_time
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.order.state=="cancelled" and kitchen.right.count("potato_cake")==0 and kitchen.left.count("spoiled_food")==2,"ingredients expiring during accelerated work cancel cooking without duplicate output")
	check(is_equal_approx(arena.world_time-expiry_start,1),"cooking stops at food expiry rather than consuming the rest of accelerated task time")
	restore_body(); arena.bag.entries.clear(); arena.bag.add("potato",1); arena.survival.hunger=10; arena.survival.food_left=0
	var sanity: float=arena.survival.sanity; arena.use_item(0)
	check(arena.survival.hunger==20 and arena.survival.sanity==sanity-2 and arena.survival.food_left==0,"raw vegetables grant no cooked-meal buff and apply raw-food sanity cost")
	restore_body(); arena.bag.entries.clear(); arena.bag.add("wood",3); arena.bag.add("iron",2); arena.player.position=Vector2(876,1204)
	check(build.begin("basic_kitchen",Vector2(840,1032)),"second kitchen can be independently constructed")
	var second_id: String=build.projects.keys()[0]; near(second_id); build.advance_project(second_id,10)
	var other=system.kitchens[second_id]; arena.bag.add("charcoal",1)
	check(other.left!=kitchen.left and other.order!=kitchen.order and other.right==arena.bag,"multiple kitchens retain separate inputs/projects while sharing the player output destination")
	check(other.load_fuel() and other.unload_fuel() and arena.bag.count("charcoal")==1,"whole unused fuel can be unloaded exactly once")
	check(not other.unload_fuel(),"empty fuel slot cannot duplicate unloaded charcoal")
	check(not arena.persistence_enabled,"normal test gameplay still does not save")
	print("GARDEN / KITCHEN CHECKS PASSED: ",checks)
	arena.free(); paused=false; quit()
