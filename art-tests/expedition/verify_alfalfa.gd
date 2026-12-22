extends "res://expedition/verify_bone_compost.gd"
func all_count(id: String) -> int:
	var result: int=arena.bag.count(id)
	for source in arena.construction.shared_sources():result+=source.grid.count(id)
	return result
func words(node: Node) -> String:
	var result: String=node.text if node is Label else ""
	for child in node.get_children():result+="\n"+words(child)
	return result
func verify():
	await setup();arena.raids.enabled=false
	check(all_count("alfalfa_seeds")==3 and all_count("alfalfa")==0,"finite test stock supplies exactly three seeds and no harvested alfalfa")
	var crop: Dictionary=arena.homestead.crop("alfalfa")
	check(crop.temperature_min==8 and crop.temperature_max==29 and crop.light==2 and crop.days==2 and crop.yield_count==6 and crop.water_cost==1 and not crop.cooked_ingredient,"original alfalfa crop values loaded")
	for id in ["alfalfa","alfalfa_seeds"]:
		var info: Dictionary=arena.Items.info(id)
		check(info.stack==3 and info.size==Vector2i.ONE and info.quality==2 and not info.has("shelf_days") and arena.ui.icon(id)!=null,"one-cell green stack3 nonperishable icon: "+id)
	check(arena.ui.icon("alfalfa_plant")!=null and ResourceLoader.exists(crop.mature_art),"dedicated mature alfalfa world sprite exists")
	var planter_id:=make("small_planter",Vector2(600,1104));station_id=make("composter",Vector2(744,1104));var kitchen_id:=make("basic_kitchen",Vector2(936,1104));brewer=arena.homestead.facilities[station_id]
	var sys=arena.homestead;near(planter_id);restore_body();arena.world_time=6*3600
	check(sys.start_action(planter_id,0,"sow","alfalfa"),"real sow job consumes existing shared seed")
	sys.advance_job(sys.job_key(planter_id,0),5);var plant=arena.home_site.stations[planter_id].plants[0]
	check(plant.crop.id=="alfalfa" and plant.target()==24 and all_count("alfalfa_seeds")==2,"sown alfalfa uses24 effective daylight hours and one seed")
	check(sys.start_action(planter_id,0,"water"),"alfalfa watering starts from real shared raw water")
	sys.advance_job(sys.job_key(planter_id,0),5)
	check(is_equal_approx(plant.water_until-arena.world_time,86400),"watering lasts24 game hours")
	var loops:=0
	while not plant.mature() and loops<60:
		if plant.water_until<=arena.world_time:
			near(planter_id);restore_body();sys.start_action(planter_id,0,"water");sys.advance_job(sys.job_key(planter_id,0),5)
		tick(3600);loops+=1
	check(plant.mature() and loops>=24 and loops<=49,"actual shared daylight calendar matures alfalfa without forcing growth")
	near(planter_id);restore_body();check(sys.start_action(planter_id,0,"harvest"),"mature alfalfa starts real harvest")
	sys.advance_job(sys.job_key(planter_id,0),5)
	check(arena.bag.count("alfalfa")==6 and all_count("alfalfa_seeds")==3 and plant.crop.is_empty(),"harvest yields six alfalfa and one returned seed")
	check(arena.bag.expiry_for("alfalfa")<0,"harvested alfalfa has no expiration deadline")
	for i in range(brewer.RECIPES.size()):
		if brewer.RECIPES[i].id=="COMPOST-002":brewer.choice=i
	near(station_id);restore_body();arena.survival.hunger=30;var now: float=arena.world_time
	check(brewer.approve() and arena.bag.count("alfalfa")==3 and arena.survival.energy==98 and arena.world_time==now,"three actual harvested alfalfa lock for base2 without time jump")
	check(brewer.order.deadline==now+86400 and brewer.recipe_duration(brewer.order.recipe)=="1游戏日","alfalfa uses its own one-day deadline and UI duration")
	tick(86399);check(brewer.order.state=="working" and arena.bag.count("fertilizer")==0,"no fertilizer one second before24 hours")
	tick(1);check(brewer.order.state=="done" and arena.bag.count("fertilizer")==1 and arena.bag.count("alfalfa")==3,"actual harvested alfalfa makes one fertilizer at24 hours")
	# Exclude starter fertilizer so this check must consume the actual compost output.
	for source in arena.construction.shared_sources():source.grid.entries=source.grid.entries.filter(func(e):return e.id!="fertilizer")
	arena.sync_store(-1)
	near(planter_id);restore_body();check(sys.start_action(planter_id,0,"sow","potato"),"next crop starts using existing potato seed")
	sys.advance_job(sys.job_key(planter_id,0),5);check(sys.start_action(planter_id,0,"fertilize") and arena.bag.count("fertilizer")==0,"actual alfalfa fertilizer enters real fertilizing job")
	sys.advance_job(sys.job_key(planter_id,0),5);check(plant.fertilized,"next crop receives existing round growth bonus")
	arena.survival.hunger=20;arena.survival.sanity=50
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="alfalfa":arena.use_item(i);break
	check(arena.survival.hunger==26 and arena.survival.sanity==48 and arena.bag.count("alfalfa")==2,"raw alfalfa retains hunger6 and sanity minus2")
	check(not arena.homestead.kitchens[kitchen_id].accepts("alfalfa") and not arena.homestead.kitchens[kitchen_id].spec().inputs.has("alfalfa"),"alfalfa never enters cooked vegetable pool")
	var brew_recipes=load("res://expedition/data/brewing_recipes.json").data
	check(brew_recipes.filter(func(r):return r.inputs.has("alfalfa")).is_empty(),"alfalfa has no wine recipe")
	clean("COMPOST-002");arena.bag.entries.clear();arena.bag.add("alfalfa",2);arena.bag.add("bone",1);var energy: float=arena.survival.energy
	check(not brewer.approve() and arena.bag.count("alfalfa")==2 and arena.bag.count("bone")==1 and arena.survival.energy==energy,"alfalfa cannot mix with bone to fill missing input")
	clean("COMPOST-002");arena.survival.hunger=30;brewer.approve();brewer.cancel()
	check(brewer.left.count("alfalfa")==3 and arena.survival.energy==98,"cancel refunds exactly original alfalfa and not energy")
	clean("COMPOST-002");brewer.open();await process_frame
	check(paused and "堆肥1游戏日" in words(brewer.frame),"actual alfalfa page shows correct one-day duration")
	for recipe in brewer.RECIPES:
		var expected: String="1游戏日" if recipe.id=="COMPOST-002" else "2游戏日"
		check(brewer.recipe_duration(recipe)==expected,"each compost recipe retains its own period: "+recipe.id)
	brewer.close();check(not arena.persistence_enabled,"test saves remain off")
	arena.free();paused=false;print("ALFALFA: ",checks," checks; failed=",failed);quit(1 if failed else 0)
