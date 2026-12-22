extends "res://expedition/verify_advanced_batch.gd"
func eat(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id: arena.use_item(i); return
	assert(false,"missing food "+id)
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var system=arena.homestead; var power=arena.power; var home=arena.home_site
	check(system.CROPS.data.size()==14 and arena.Items.DATA.data.size()==102,"fourteen crop species and one hundred two item definitions are loaded")
	for id in ["cucumber","tomato","strawberry","watermelon"]:
		check(arena.ui.icon(id)!=null and arena.ui.icon(id+"_seeds")!=null and arena.Items.category(id)=="食品" and arena.Items.category(id+"_seeds")=="种植","crop/seed icon and category: "+id)
	check(system.crop("cucumber").temperature==0 and system.crop("tomato").temperature==1 and system.crop("watermelon").temperature==2,"new crops span all three existing temperature requirements")
	check(system.crop("strawberry").days==3 and system.crop("strawberry").yield_count==4 and system.crop("watermelon").days==5,"growth days and yields follow sole crop rule table")
	var ordinary:=make("small_planter",Vector2(600,1080)); var thermal_id:=make("basic_kitchen",Vector2(720,1080)); var nursery:=make("nursery",Vector2(840,1080)); var greenhouse:=make("greenhouse",Vector2(936,1056)); var electric_id:=make("electric_kitchen",Vector2(1080,1080)); var battery:=make("large_battery",Vector2(1200,1080))
	reset_inventory(); arena.bag.add("tomato_seeds",1); near(ordinary)
	check(not system.start_action(ordinary,0,"sow","tomato") and arena.bag.count("tomato_seeds")==1,"too-cold ordinary planter rejects tomato without consuming its seed")
	power.charge=2000; power.dispatch(arena.world_time); near(nursery); restore_body()
	check(system.start_action(nursery,0,"sow","tomato"),"powered nursery accepts actual temperature-one crop")
	system.advance_job(system.job_key(nursery,0),5); check(home.stations[nursery].plants[0].crop.id=="tomato","real sow job plants tomato rather than a generic placeholder crop")
	reset_inventory(); arena.bag.add("watermelon_seeds",1); near(nursery)
	check(not system.start_action(nursery,0,"sow","watermelon") and arena.bag.count("watermelon_seeds")==1,"occupied nursery cannot consume watermelon seed")
	near(greenhouse); power.toggle("load_"+greenhouse)
	check(not system.start_action(greenhouse,0,"sow","watermelon") and arena.bag.count("watermelon_seeds")==1,"unpowered greenhouse rejects temperature-two crop without seed loss")
	power.toggle("load_"+greenhouse); check(system.start_action(greenhouse,0,"sow","watermelon"),"powered greenhouse accepts watermelon")
	system.advance_job(system.job_key(greenhouse,0),5)
	var tomato=home.stations[nursery].plants[0]; arena.world_time=12*3600; tomato.water_until=arena.world_time+86400; tomato.growth=tomato.target()-0.1; advance(3600)
	check(tomato.mature(),"real temperature-one crop matures under supplied heat and daylight")
	reset_inventory(); near(nursery); assert(system.start_action(nursery,0,"harvest")); system.advance_job(system.job_key(nursery,0),5)
	check(arena.bag.count("tomato")==5 and arena.bag.count("tomato_seeds")==1 and tomato.crop.is_empty(),"harvest gives five tomatoes and one same-species seed exactly once")
	check(is_equal_approx(arena.bag.expiry_for("tomato"),arena.world_time+3*86400),"newly harvested tomatoes get exactly three game days shelf life")
	var thermal=system.kitchens[thermal_id]; var electric=system.facilities[electric_id]
	for load in power.loads.values(): load.enabled=false
	power.charge=0; power.dispatch(arena.world_time)
	prepare_fixture(thermal,"FOOD-007"); near(thermal_id); check(thermal.approve(),"salad starts at zero charcoal")
	thermal.order.advance(5,arena.survival,arena.advance_calendar)
	check(thermal.order.state=="done" and arena.bag.count("salad")==1 and thermal.fuel_left==0,"salad completes without heat consumption")
	prepare_fixture(electric,"FOOD-026"); near(electric_id); power.workers[electric_id].enabled=false; var used: float=power.consumed
	check(electric.approve(),"manual cold drink can start with zero charge and electric kitchen power off")
	electric.order.advance(5,arena.survival,arena.advance_calendar)
	check(electric.order.state=="done" and arena.bag.count("watermelon_juice")==1 and power.consumed==used and power.workers[electric_id].watts==0,"juice completes with zero work electricity and no phantom demand")
	prepare_fixture(thermal,"FOOD-001"); arena.bag.entries.clear(); arena.bag.add("tomato",1); arena.bag.add("cucumber",1); thermal.fuel_left=10; near(thermal_id)
	check(thermal.approve() and thermal.order.recipe.inputs.has("tomato") and thermal.order.recipe.inputs.has("cucumber"),"generic cooked meal accepts mixed new vegetables using actual tray inputs")
	thermal.order.advance(5,arena.survival,arena.advance_calendar); check(arena.bag.count("cooked_meal")==1,"mixed new vegetables produce one real cooked meal")
	prepare_fixture(thermal,"FOOD-005"); thermal.fuel_left=10; near(thermal_id); assert(thermal.approve()); thermal.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("tomato_stew")==1 and is_equal_approx(thermal.fuel_left,7),"tomato stew pays one normal three-heat cooking batch")
	arena.survival.hunger=20; arena.survival.sanity=50; arena.survival.food_left=0; eat("tomato_stew")
	check(arena.survival.hunger==60 and arena.survival.sanity==55 and arena.survival.food_left==6480,"hot stew restores food and sanity and grants existing one-hundred-eight-minute fullness")
	reset_inventory(); arena.bag.add("salad",4); arena.survival.food_left=0; arena.survival.sanity=50; arena.survival.hunger=20; eat("salad"); eat("salad"); eat("salad")
	check(arena.survival.sanity==56 and arena.survival.food_left==0,"same-day salad sanity gains are four, two, zero without fullness")
	var restored=load("res://systems/survival.gd").new(); restored.restore(arena.survival.snapshot())
	check(restored.food_sanity("salad",4,arena.world_time)==0,"survival snapshot preserves daily dish counts without enabling gameplay saves")
	arena.world_time+=86400; eat("salad"); check(arena.survival.sanity==60,"next game day resets same-dish sanity reduction")
	reset_inventory(); arena.bag.add("watermelon",1); arena.survival.hunger=20; arena.survival.water=20; arena.survival.sanity=50; arena.survival.food_left=0; eat("watermelon")
	check(arena.survival.hunger==40 and arena.survival.water==35 and arena.survival.sanity==50 and arena.survival.food_left==0,"raw watermelon restores twenty food and fifteen water with no sanity loss or fullness")
	arena.bag.add("watermelon_juice",1); arena.survival.hunger=20; arena.survival.water=20; arena.survival.food_left=123; eat("watermelon_juice")
	check(arena.survival.hunger==30 and arena.survival.water==50 and arena.survival.food_left==123,"juice restores thirty water and ten food without refreshing an existing fullness timer")
	arena.bag.add("watermelon_seeds",1); near(nursery); power.charge=1000; power.loads["load_"+nursery].enabled=true; power.dispatch(arena.world_time)
	check(not system.start_action(nursery,0,"sow","watermelon") and arena.bag.count("watermelon_seeds")==1,"empty warm nursery still rejects temperature-two seed without consumption")
	power.charge=1000; power.loads["load_"+greenhouse].enabled=true; power.dispatch(arena.world_time); near(greenhouse); system.open(greenhouse); arena.ui.selected_plant_slot=5; arena.ui.rebuild(); await process_frame
	var scroll=arena.ui.panel.get_node("CropChoices5"); var choices=scroll.get_child(0)
	check(choices.get_child_count()==13 and scroll.get_v_scroll_bar().max_value>scroll.get_v_scroll_bar().page,"fourteen crop choices use actual overflow scrolling inside slot detail")
	scroll.scroll_vertical=1000; await process_frame; await process_frame; arena.bag.add("watermelon_seeds",1); var button=choices.get_node("CropChoice_watermelon")
	scroll.scroll_vertical=roundi(button.position.y); await process_frame; await process_frame
	await click(button.get_global_rect().get_center()); check(system.jobs.has(system.job_key(greenhouse,5)),"native scroll-and-click starts watermelon in sixth actual greenhouse slot")
	system.cancel_action(system.job_key(greenhouse,5)); arena.ui.back(); arena.set_phase("field"); arena.current_floor=2; arena.apply_floor()
	var found:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="field" and entry.id in ["cucumber_seeds","tomato_seeds","strawberry_seeds","watermelon_seeds"]: found+=entry.quantity
	check(found==4 and arena.drops.seeded.size()==18,"school population provides one seed of each new species at one-run test points")
	arena.drops.populate(load("res://expedition/data/school_ground_loot.json").data,"school-run"); check(arena.drops.seeded.size()==18,"repopulation does not create repeated seed rewards")
	check(not arena.persistence_enabled,"food batch leaves saves off")
	print("FOOD EXPANSION CHECKS PASSED: ",checks); arena.free(); paused=false; quit(1 if failed else 0)
