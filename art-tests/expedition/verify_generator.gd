extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var power=arena.power
	var generator:=make("small_generator",Vector2(600,1080)); var device: Dictionary=power.devices[generator]
	check(not device.enabled and device.fuel_left==0 and power.supply(20*3600)==0,"new generator starts switched off and empty")
	check(arena.home_site.stations[generator].foot.size==Vector2(48,48),"generator construction uses two-by-two collision footprint")
	var battery:=make("small_battery",Vector2(744,1080)); near(generator); arena.bag.entries.clear(); arena.grid_for_store().entries.clear()
	check(not power.load_fuel(generator) and device.fuel_left==0,"missing charcoal cannot create fuel")
	assert(arena.bag.add("charcoal",2)==0); check(power.load_fuel(generator) and arena.bag.count("charcoal")==1 and device.fuel_left==10,"loading consumes exactly one real charcoal")
	check(not power.load_fuel(generator) and arena.bag.count("charcoal")==1,"cannot overwrite remaining fuel")
	check(power.unload_fuel(generator) and arena.bag.count("charcoal")==2 and device.fuel_left==0,"unused whole charcoal can be returned once")
	check(not power.unload_fuel(generator) and arena.bag.count("charcoal")==2,"repeated unload cannot duplicate charcoal")
	assert(power.load_fuel(generator)); power.toggle(generator)
	check(power.supply(20*3600)==1000,"generator runs at night without solar")
	power.charge=0; power.produced=0; power.spilled=0; power.advance(20*3600,21*3600,func(_a,_b): pass)
	check(is_equal_approx(device.fuel_left,5) and is_equal_approx(power.charge,1000),"one hour converts five heat into one thousand Wh")
	check(not power.unload_fuel(generator) and device.fuel_left==5,"partly consumed charcoal cannot return as full item")
	power.toggle(generator); power.advance(21*3600,22*3600,func(_a,_b): pass)
	check(device.fuel_left==5 and power.charge==1000,"switched-off generator retains fuel and stops generation")
	power.toggle(generator); power.advance(22*3600,26*3600,func(_a,_b): pass)
	check(is_zero_approx(device.fuel_left) and is_equal_approx(power.produced,2000) and is_equal_approx(power.charge,2000),"long interval stops exactly at fuel exhaustion without free electricity")
	check(power.supply(26*3600)==0,"exhausted enabled generator supplies zero")
	assert(power.load_fuel(generator)); power.advance(26*3600,27*3600,func(_a,_b): pass)
	check(device.fuel_left==5 and is_equal_approx(power.spilled,1000),"full battery still burns fuel and records discarded generation")
	near(battery); arena.player.position=Vector2(1300,1300)
	check(not power.load_fuel(generator) and not power.unload_fuel(generator),"remote fuel inventory actions are rejected")
	near(generator); power.open(generator); check(paused,"generator management pauses the world")
	var content=arena.ui.panel.get_node("PowerDeviceList").get_child(0)
	check(content.find_child("LoadFuel_"+generator,true,false)!=null and content.find_child("UnloadFuel_"+generator,true,false)!=null,"management page exposes fuel controls")
	arena.ui.back(); near(generator); power.toggle(generator); arena.world_time=27*3600; var before: float=device.fuel_left; advance(3600)
	check(device.fuel_left==before,"shared calendar respects switched-off generator")
	power.toggle(generator); power.charge=0; arena.world_time=28*3600; advance(1800)
	check(is_equal_approx(device.fuel_left,2.5) and is_equal_approx(power.charge,500),"live shared calendar burns fuel and stores actual generation")
	near(generator); power.open(generator); var fuel_before: float=device.fuel_left; var clock: float=arena.world_time
	await process_frame; await process_frame
	check(arena.world_time==clock and device.fuel_left==fuel_before,"open management page neither burns fuel nor advances time")
	var toggle=arena.ui.panel.get_node("PowerDeviceList").get_child(0).get_node("PowerRow_"+generator).get_node("Toggle")
	await click(toggle.get_global_rect().get_center()); check(not device.enabled,"native management toggle actually stops generator")
	arena.ui.back()
	var planter:=make("small_planter",Vector2(912,1080)); power.mount(planter)
	power.devices[battery].capacity=0; power.charge=0; device.fuel_left=2.5; device.enabled=true
	var powered_hours: Array=[0.0]; power.advance(20*3600,22*3600,func(a,b):
		if power.lamps[planter].powered: powered_hours[0]+=(b-a)/3600)
	check(is_equal_approx(powered_hours[0],0.5) and not power.lamps[planter].powered,"fuel exhaustion splits actual lamp supply at half an hour without battery")
	check(not arena.persistence_enabled,"generator integration leaves saves disabled")
	print("GENERATOR CHECKS PASSED: ",checks); arena.free(); paused=false; quit(1 if failed else 0)
