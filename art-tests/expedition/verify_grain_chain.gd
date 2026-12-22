extends "res://expedition/verify_food_expansion.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var sys=arena.homestead; var power=arena.power; var home=arena.home_site
	check(sys.CROPS.data.size()==14 and arena.Items.DATA.data.size()==102,"fourteen crops and one hundred two items loaded")
	var mill_id:=make("stone_mill",Vector2(600,1080)); var mill=sys.facilities[mill_id]
	check(home.stations[mill_id].foot.size==Vector2(24,48) and mill.RECIPES.size()==3,"real 1x2 stone mill has three processing recipes")
	near(mill_id); check(home.interact(mill_id) and mill.active and paused,"click/E station interaction opens paused mill panel"); mill.close()
	prepare_fixture(mill,"FOOD-039"); near(mill_id); var now: float=arena.world_time; var energy: float=arena.survival.energy
	check(mill.approve(),"three wheat starts flour processing without fuel or power")
	mill.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("flour")==1 and mill.order.state=="done" and mill.left.count("wheat")==0,"actual mill finishes three wheat into one flour")
	check(is_equal_approx(arena.world_time-now,1800) and is_equal_approx(energy-arena.survival.energy,4),"flour charges thirty game minutes and four energy")
	prepare_fixture(mill,"FOOD-041"); near(mill_id); check(mill.approve(),"three sugarcane starts sugar pressing"); mill.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("sugar")==1 and mill.left.count("sugarcane")==0,"actual mill finishes sugar output")
	for id in ["flour","sugar","wheat","biscuits","jam"]: check(not arena.Items.info(id).has("shelf_days"),"nonperishable metadata: "+id)
	for id in ["wheat","sugarcane","flour","sugar","bread","biscuits","sweet_tomato","jam","vegetable_stew"]: check(arena.ui.icon(id)!=null,"dedicated item icon: "+id)
	check(arena.Items.category("flour")=="材料" and arena.Items.category("wheat_seeds")=="种植","intermediate materials and seed category correct")
	var thermal_id:=make("basic_kitchen",Vector2(696,1080)); var electric_id:=make("electric_kitchen",Vector2(840,1080)); var battery:=make("large_battery",Vector2(960,1080))
	var thermal=sys.kitchens[thermal_id]; var electric=sys.facilities[electric_id]
	check(thermal.RECIPES.size()==18 and electric.RECIPES.size()==20,"simple kitchen excludes two electric-only baking recipes")
	var has_bread:=false
	for r in thermal.RECIPES:
		if r.id=="FOOD-016": has_bread=true
	check(not has_bread,"bread cannot be selected on basic kitchen")
	prepare_fixture(electric,"FOOD-016"); near(electric_id); power.charge=100; power.dispatch(arena.world_time)
	check(electric.approve(),"bread starts on electric kitchen"); electric.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("bread")==1 and electric.order.state=="done" and is_zero_approx(power.charge),"bread uses flour/water and exactly one hundred Wh")
	check(is_equal_approx(arena.bag.expiry_for("bread"),arena.world_time+5*86400),"bread has five game days shelf life")
	prepare_fixture(electric,"FOOD-017"); near(electric_id); power.charge=100; check(electric.approve(),"biscuits use flour and sugar"); electric.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("biscuits")==1 and not arena.bag.entries[0].has("expires_at"),"biscuits remain nonperishable output")
	prepare_fixture(thermal,"FOOD-006"); near(thermal_id); thermal.fuel_left=0
	check(thermal.approve(),"sugar tomato cold dish starts without fuel"); thermal.order.advance(5,arena.survival,arena.advance_calendar)
	arena.survival.hunger=0; arena.survival.sanity=20; arena.survival.food_left=0; eat("sweet_tomato")
	check(arena.survival.hunger==30 and arena.survival.sanity==24 and arena.survival.food_left==0,"cold sweet tomato restores food/sanity without fullness")
	prepare_fixture(thermal,"FOOD-027"); near(thermal_id); thermal.fuel_left=10; check(thermal.approve(),"three strawberries can be cooked as jam"); thermal.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("jam")==1 and is_equal_approx(thermal.fuel_left,7),"jam costs three heat and delivers one durable jar")
	arena.survival.hunger=0; arena.survival.sanity=20; arena.survival.food_left=0; eat("jam")
	check(arena.survival.hunger==15 and arena.survival.sanity==24 and arena.survival.food_left==6480,"hot jam grants approved fullness despite being nonperishable")
	prepare_fixture(thermal,"FOOD-023"); arena.bag.entries.clear(); arena.bag.add("potato",3); arena.bag.add("raw_water",1); select(thermal,"FOOD-023")
	check(not thermal.recipe_ready(thermal.spec()),"three copies of one vegetable cannot satisfy three distinct vegetables")
	arena.bag.entries.clear(); arena.bag.add("tomato",1); arena.bag.add("cucumber",1); arena.bag.add("carrot",1); arena.bag.add("water",1); thermal.fuel_left=10; near(thermal_id)
	check(thermal.spec().inputs.has("water") and thermal.spec().inputs.has("tomato") and thermal.spec().inputs.has("cucumber"),"stew selects three available kinds and retains clean-water substitute")
	check(thermal.approve(),"distinct vegetable stew starts"); thermal.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("vegetable_stew")==2 and thermal.left.entries.is_empty() and is_equal_approx(thermal.fuel_left,7),"one batch consumes three kinds plus water and three heat for two portions")
	var nursery:=make("nursery",Vector2(1080,1056)); var greenhouse:=make("greenhouse",Vector2(984,1248)); power.charge=2000; power.dispatch(arena.world_time)
	reset_inventory(); arena.bag.add("wheat_seeds",1); near(nursery)
	check(sys.start_action(nursery,0,"sow","wheat"),"powered nursery accepts actual wheat seed"); sys.advance_job(sys.job_key(nursery,0),5)
	var plant=home.stations[nursery].plants[0]; plant.growth=plant.target(); near(nursery); check(sys.start_action(nursery,0,"harvest"),"wheat harvest starts"); sys.advance_job(sys.job_key(nursery,0),5)
	check(arena.bag.count("wheat")==8 and arena.bag.count("wheat_seeds")==1 and not arena.Items.info("wheat").has("shelf_days"),"wheat harvest yields eight durable grain and one seed")
	reset_inventory(); arena.bag.add("sugarcane_seeds",1); near(nursery)
	check(not sys.start_action(nursery,0,"sow","sugarcane") and arena.bag.count("sugarcane_seeds")==1,"nursery rejects T2 sugarcane without seed loss")
	near(greenhouse); check(sys.start_action(greenhouse,0,"sow","sugarcane"),"greenhouse accepts T2 sugarcane");sys.advance_job(sys.job_key(greenhouse,0),5)
	plant=home.stations[greenhouse].plants[0]; plant.growth=plant.target(); near(greenhouse); check(sys.start_action(greenhouse,0,"harvest"),"sugarcane harvest starts"); sys.advance_job(sys.job_key(greenhouse,0),5)
	check(arena.bag.count("sugarcane")==4 and arena.bag.count("sugarcane_seeds")==1,"sugarcane yields four stalks and one seed")
	arena.set_phase("field"); arena.current_floor=2; arena.apply_floor()
	var found:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="field" and entry.id in ["wheat_seeds","sugarcane_seeds"]: found+=entry.quantity
	check(found==2 and arena.drops.seeded.size()==18,"both grain seeds have finite school supply points")
	arena.drops.populate(load("res://expedition/data/school_ground_loot.json").data,"school-run")
	check(arena.drops.seeded.size()==18,"revisiting school does not duplicate grain seeds")
	check(not arena.persistence_enabled,"grain chain keeps test saves disabled")
	print("GRAIN CHAIN: ",checks," checks; failed=",failed); arena.free(); paused=false; quit(1 if failed else 0)
