extends "res://expedition/verify_home_raid.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var sys=arena.homestead;var id:=make("mushroom_bed",Vector2(720,1080));var station: Dictionary=arena.home_site.stations[id]
	check(station.plants.size()==2 and station.health==100,"built mushroom bed has two planting slots and hundred durability")
	check(arena.construction.spec("mushroom_bed").inputs.wood==3 and arena.construction.spec("mushroom_bed").inputs.cloth==1,"mushroom bed uses BUILD-022 materials")
	check(sys.climate(station,12*3600).light_level==0 and sys.climate(station,0).light_level==0,"mushroom bed stays dark in day and night")
	near(id);arena.bag.entries.clear();arena.bag.add("mushroom_spawn",1);var time: float=arena.world_time
	check(not sys.start_action(id,0,"sow","potato") and arena.bag.count("mushroom_spawn")==1 and arena.world_time==time,"ordinary crop rejected by mushroom bed without spending")
	check(sys.start_action(id,0,"sow","mushroom"),"mushroom spawn begins real sowing")
	sys.advance_job(sys.job_key(id,0),5)
	var plant=station.plants[0]
	check(plant.crop.id=="mushroom" and plant.target()==48,"sown mushroom target is forty-eight effective dark hours")
	arena.bag.entries.clear();arena.bag.add("raw_water",1);near(id)
	check(sys.start_action(id,0,"water"),"mushroom uses existing watering operation")
	sys.advance_job(sys.job_key(id,0),5);var start: float=arena.world_time
	plant.advance(start,start+24*3600,func(t):return sys.climate(station,t))
	check(is_equal_approx(plant.growth,24) and not plant.mature(),"one watered day adds twenty-four dark hours and does not mature")
	plant.water_until=start+48*3600;plant.advance(start+24*3600,start+48*3600,func(t):return sys.climate(station,t))
	check(plant.mature() and plant.growth==48,"second watered day reaches mature mushroom")
	arena.bag.entries.clear();near(id);check(sys.start_action(id,0,"harvest"),"mushroom harvest begins")
	sys.advance_job(sys.job_key(id,0),5)
	check(arena.bag.count("mushroom")==5 and arena.bag.count("mushroom_spawn")==1,"harvest yields five mushrooms and one spawn")
	var probe=load("res://systems/plant_state.gd").new();probe.sow(sys.crop("mushroom"));probe.water_until=1000000
	probe.advance(0,3600,func(_t):return {"light_level":1,"temperature":22.0})
	check(probe.growth==0,"dark-only crop model rejects weak light")
	probe.advance(0,3600,func(_t):return {"light_level":0,"temperature":22.0})
	check(probe.growth==1,"dark-only crop model accepts darkness")
	near(id);arena.bag.entries.clear();arena.bag.add("glass",5);arena.bag.add("wire",5);arena.bag.add("plastic",5)
	check(not arena.power.start_lamp(id) and not arena.power.lamps.has(id),"mushroom bed refuses lamp through backend")
	var normal:=make("small_planter",Vector2(864,1080));near(normal);arena.bag.entries.clear();arena.bag.add("mushroom_spawn",1)
	check(not sys.start_action(normal,0,"sow","mushroom") and arena.bag.count("mushroom_spawn")==1,"ordinary planter refuses mushroom without consuming spawn")
	near(id);sys.open(id);await process_frame
	check(not arena.ui.panel.find_child("GrowLampAction",true,false).visible and arena.ui.panel.find_child("CropChoice_potato",true,false)==null,"mushroom UI hides lamp and incompatible crops")
	arena.ui.back()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
	var kitchen_id:=make("basic_kitchen",Vector2(960,1080));var kitchen=sys.kitchens[kitchen_id];near(kitchen_id);restore_body();arena.bag.entries.clear();arena.bag.add("mushroom",2);arena.bag.add("raw_water",1);kitchen.fuel_left=10
	var index:=0
	for i in range(kitchen.RECIPES.size()):
		if kitchen.RECIPES[i].id=="FOOD-010":index=i
	kitchen.choice=index
	check(kitchen.spec().inputs.mushroom==2 and kitchen.spec().inputs.raw_water==1,"soup preset reads mushroom two and raw water one")
	check(kitchen.approve(),"real soup crafting starts from bag materials")
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("mushroom_soup")==1 and is_equal_approx(kitchen.fuel_left,7),"soup produces one serving and consumes three heat")
	arena.survival.hunger=20;arena.survival.sanity=50
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="mushroom_soup":arena.use_item(i);break
	check(arena.survival.hunger==65 and arena.survival.sanity==52 and arena.survival.food_left>0,"soup restores forty-five hunger two sanity and existing fullness buff")
	check(arena.Items.info("mushroom_spawn").stack==3 and arena.Items.info("mushroom").stack==3 and arena.Items.info("mushroom_soup").stack==5,"new items use confirmed stack limits")
	arena.bag.entries.clear();arena.bag.add("mushroom",2)
	var meal: Dictionary={}
	for recipe in kitchen.RECIPES:
		if recipe.id=="FOOD-001":meal=kitchen.preview_recipe(recipe)
	check(meal.inputs.get("mushroom",0)==2,"existing cooked meal selects mushroom as legitimate ingredient")
	var raw=arena.Bag.new(2,2);raw.add("mushroom",3,100);raw.expire(100)
	check(raw.count("spoiled_food")==3,"expired mushrooms become same quantity spoiled food")
	var soup=arena.Bag.new(2,2);soup.add("mushroom_soup",2,100);soup.expire(100)
	check(soup.count("spoiled_food")==2,"expired soup preserves quantity")
	check(arena.ui.icon("mushroom")!=null and arena.ui.icon("mushroom_soup")!=null and arena.ui.icon("mushroom_spawn")!=null,"crop soup and spawn have real icons")
	arena.free();paused=false;await process_frame;print("MUSHROOM CHAIN: ",checks," checks; failed=",failed);quit(1 if failed else 0)
