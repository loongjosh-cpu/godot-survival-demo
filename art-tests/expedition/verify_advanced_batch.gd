extends "res://expedition/verify_home_power.gd"
func reset_inventory():
	arena.bag.entries.clear()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1); restore_body()
func select(panel,id: String):
	for i in range(panel.RECIPES.size()):
		if panel.RECIPES[i].id==id: panel.choice=i; return
	assert(false,"recipe missing "+id)
func prepare_fixture(panel,id: String,count:=1):
	reset_inventory(); panel.left.entries.clear(); panel.order=panel.create_order(); select(panel,id); panel.batch_count=count
	for item in panel.RECIPES[panel.choice].inputs: assert(arena.bag.add(item,int(panel.RECIPES[panel.choice].inputs[item])*count)==0)
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var power=arena.power; var battery:=make("small_battery",Vector2(600,1080)); var kitchen_id:=make("electric_kitchen",Vector2(720,1080)); var kitchen=arena.homestead.facilities[kitchen_id]
	check(arena.home_site.stations[kitchen_id].foot.size==Vector2(72,48) and power.workers.has(kitchen_id),"electric kitchen registers a three-by-two powered workplace")
	near(kitchen_id); kitchen.open(); check(paused and kitchen.active and kitchen.RECIPES.size()==21,"electric kitchen opens existing paused twenty-one-recipe production layout")
	reset_inventory(); arena.bag.add("potato",2); var snapshot: Array=arena.bag.entries.duplicate(true)
	check(not kitchen.approve() and arena.bag.entries==snapshot,"zero available power rejects start without moving materials")
	power.charge=25; check(kitchen.approve() and not paused,"partial charge starts without requiring all one hundred Wh")
	var spent: float=power.consumed; kitchen.order.advance(15,arena.survival,arena.advance_calendar)
	check(is_equal_approx(kitchen.order.progress,0.25) and kitchen.order.state=="working" and power.charge==0 and arena.bag.count("cooked_meal")==0,"twenty-five Wh reaches exactly quarter progress then pauses without output")
	var locked:=0
	for entry in kitchen.left.entries:
		if entry.id=="potato": locked+=int(entry.get("locked",0))
	check(is_equal_approx(power.consumed-spent,25) and locked==2,"partial work charges once and retains locked original inputs")
	var clock: float=arena.world_time; var energy: float=arena.survival.energy; kitchen.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.world_time==clock and arena.survival.energy==energy,"power outage spends no labor or time on the blocked work")
	power.charge=75; kitchen.order.advance(15,arena.survival,arena.advance_calendar)
	check(kitchen.order.state=="done" and arena.bag.count("cooked_meal")==1 and is_equal_approx(power.consumed-spent,100),"restoring seventy-five Wh finishes the same item for exactly hundred total")
	check(kitchen.fuel_left==0,"electric kitchen never also charges charcoal heat")
	prepare_fixture(kitchen,"WATER-001",2); power.charge=200; near(kitchen_id); check(kitchen.approve(),"two-batch water queue prepares ten real raw water")
	spent=power.consumed; kitchen.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("water")==10 and kitchen.order.completed==2 and is_equal_approx(power.consumed-spent,200),"water pays per recipe batch rather than per five water outputs")
	prepare_fixture(kitchen,"MAT-006"); power.charge=100; near(kitchen_id); check(kitchen.approve(),"clean cloth can be boiled in electric kitchen")
	kitchen.order.advance(7.5,arena.survival,arena.advance_calendar); check(kitchen.order.state=="done" and arena.bag.count("clean_cloth")==1,"fifteen-minute clean-cloth recipe produces its real material")
	prepare_fixture(kitchen,"MAT-006"); arena.bag.entries.clear(); arena.bag.add("cloth",2); arena.bag.add("water",1); power.charge=100
	check(kitchen.approve() and kitchen.order.recipe.inputs.has("water") and not kitchen.order.recipe.inputs.has("raw_water"),"clean water can replace missing raw water with visible actual input")
	kitchen.order.advance(3.75,arena.survival,arena.advance_calendar); var used: float=power.consumed; var retained: float=power.charge; kitchen.cancel()
	check(kitchen.left.count("cloth")==2 and kitchen.left.count("water")==1 and power.consumed==used and power.charge==retained,"cancelling half work unlocks inputs without refunding spent electricity")
	var generator:=make("small_generator",Vector2(864,1080)); near(generator); reset_inventory(); arena.bag.add("charcoal",1); assert(power.load_fuel(generator)); power.toggle(generator)
	prepare_fixture(kitchen,"FOOD-003"); near(kitchen_id); power.charge=0; spent=power.consumed; var fuel: float=power.devices[generator].fuel_left
	check(kitchen.approve(),"running generator can start work with zero stored electricity")
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.order.state=="done" and is_equal_approx(power.consumed-spent,100) and is_equal_approx(fuel-power.devices[generator].fuel_left,5.0/6.0),"live generation and job energy share one clock and fuel accounting")
	check(power.workers[kitchen_id].watts==0 and power.dispatch(arena.world_time)==0,"release/completion leaves no phantom job electricity demand")
	power.toggle(generator); prepare_fixture(kitchen,"FOOD-003"); near(kitchen_id); power.charge=100; assert(kitchen.approve()); power.toggle(kitchen_id)
	clock=arena.world_time; kitchen.order.advance(5,arena.survival,arena.advance_calendar); check(kitchen.order.progress==0 and arena.world_time==clock,"disabled kitchen preserves queued job without free progress")
	power.toggle(kitchen_id); kitchen.open(); await key(true); check(kitchen.advance_work(5)==0,"open production page cannot advance held-E work"); await key(false); kitchen.close(); kitchen.cancel()
	var bench=arena.ui.workbench
	for rid in ["MAT-015","MAT-016","MAT-017"]:
		prepare_fixture(bench,rid); near("workbench"); assert(bench.approve()); bench.order.advance(15,arena.survival,arena.advance_calendar)
		var output: String=bench.order.recipe.outputs.keys()[0]
		check(bench.order.state=="done" and arena.bag.count(output)==1 and arena.ui.icon(output)!=null,"advanced material real craft and icon: "+rid)
	var sewing_id:=make("sewing_table",Vector2(720,720)); var sewing=arena.homestead.facilities[sewing_id]
	for tier in [["GEAR-014","tactical_pack",35],["GEAR-015","expedition_pack",40]]:
		prepare_fixture(sewing,tier[0]); near(sewing_id); assert(sewing.approve()); sewing.order.advance(15,arena.survival,arena.advance_calendar)
		check(sewing.order.state=="done" and arena.bag.count(tier[1])==1,"advanced backpack craft: "+tier[0])
		var index: int=-1
		for i in range(arena.bag.entries.size()):
			if arena.bag.entries[i].id==tier[1]: index=i
		check(arena.backpacks.equip(index,3) and arena.bag.columns*arena.bag.rows==tier[2] and arena.backpacks.slots.count("")==3,"advanced backpack equips into one tool slot at correct capacity")
		arena.bag.entries.clear(); check(arena.backpacks.unequip() and arena.bag.columns==4,"advanced backpack safely returns to base twenty")
	var planter:=make("small_planter",Vector2(1032,1080)); power.mount(planter); power.devices[generator].enabled=true; power.devices[generator].fuel_left=10; power.charge=0; arena.world_time=20*3600
	power.lamps[planter].priority=3; power.workers[kitchen_id].priority=1
	check(not power.can_work(kitchen_id,1000) and power.lamps[planter].powered,"higher-priority real lamp blocks oversized work demand under limited generation")
	power.workers[kitchen_id].priority=3; power.lamps[planter].priority=1; power.workers[kitchen_id].watts=1000
	check(power.dispatch(arena.world_time)==1000 and power.workers[kitchen_id].powered and not power.lamps[planter].powered,"higher-priority work receives supply before real lamp")
	power.workers[kitchen_id].watts=0; power.dispatch(arena.world_time)
	var thermal_id:=make("basic_kitchen",Vector2(1056,1248)); var thermal=arena.homestead.kitchens[thermal_id]; near(thermal_id)
	prepare_fixture(thermal,"MAT-006"); arena.bag.add("charcoal",1); assert(thermal.load_fuel()); check(thermal.approve(),"simple kitchen also accepts newly added clean-cloth recipe")
	thermal.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(thermal.order.state=="done" and arena.bag.count("clean_cloth")==1 and is_equal_approx(thermal.fuel_left,7),"simple kitchen clean cloth costs three heat without a second electric fee")
	check(not arena.persistence_enabled,"batch integration keeps saves off")
	print("ADVANCED BATCH CHECKS PASSED: ",checks); arena.free(); paused=false; quit(1 if failed else 0)



