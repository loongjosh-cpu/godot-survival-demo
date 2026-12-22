extends "res://expedition/verify_home_raid.gd"
func close_notice():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
func install(id: String,kind: String) -> bool:
	near(id);restore_body();arena.survival.hunger=30
	for item in arena.power.lamp_change(id,kind).inputs:arena.bag.add(item,arena.power.lamp_change(id,kind).inputs[item])
	if not arena.power.start_lamp(id,kind):return false
	arena.homestead.advance_job(arena.homestead.job_key(id,-1),10);return true
func verify():
	await setup();arena.raids.enabled=false
	var outside:=make("small_planter",Vector2(600,1104));var inside:=make("large_planter",Vector2(600,720));make("small_battery",Vector2(888,1104));var fungus:=make("mushroom_bed",Vector2(1008,1104))
	var power=arena.power;var home=arena.home_site;var sys=arena.homestead
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1);arena.bag.entries.clear();arena.world_time=12*3600;power.charge=1000
	for weather in ["clear","cloudy","rain"]:
		check(home.set_light_weather(weather),"explicit light-weather input: "+weather)
		for location in [[Vector2(600,1104),0,2],[Vector2(600,720),0,1],[Vector2(600,720),-1,0]]:
			var penalty: int={"clear":0,"cloudy":1,"rain":2}[weather]
			check(home.environment_at(location[0],location[1],12*3600).light_level==maxi(0,int(location[2])-penalty),"daytime natural-light matrix "+weather+str(location[1])+str(location[2]))
		check(home.environment_at(Vector2(600,1104),0,20*3600).light_level==0,"night naturally dark "+weather)
	check(not home.set_light_weather("unknown") and home.light_weather=="rain","invalid weather cannot silently create a new state")
	home.set_light_weather("clear");check(not power.start_lamp(fungus,"small") and not power.start_lamp(fungus,"strong"),"both lamp variants reject shaded mushroom bed");close_notice()
	near(inside);check(not power.start_lamp(inside,"small") and not power.lamps.has(inside),"missing materials refuse atomically")
	check(install(inside,"small") and power.lamps[inside].kind=="small" and not power.lamps[inside].enabled,"small attachment installs and defaults off")
	check(not power.start_lamp(inside,"small") and power.lamps.size()==1,"same lamp cannot duplicate on one host")
	var station: Dictionary=home.stations[inside]
	for plant in station.plants:plant.sow(sys.crop("potato"));plant.water_until=arena.world_time+172800
	check(sys.climate(station,arena.world_time).light_level==1,"disabled lamp does not supplement indoor light")
	power.toggle(inside);power.charge=1000;var now: float=arena.world_time;var start: float=power.consumed;arena.advance_calendar(3600)
	check(is_equal_approx(power.consumed-start,50) and sys.climate(station,arena.world_time).light_level==2,"manual small lamp adds one and consumes50Wh per hour")
	check(is_equal_approx(station.plants[0].growth,1) and is_equal_approx(station.plants[1].growth,1),"one attachment serves both planter slots")
	arena.world_time=18*3600;start=power.consumed;arena.advance_calendar(3600)
	check(power.lamps[inside].enabled and is_equal_approx(power.consumed-start,50) and sys.climate(station,arena.world_time).light_level==1,"small lamp stays requested through sunset but cannot meet night growth threshold")
	var change: Dictionary=power.lamp_change(inside,"strong");check(change.inputs=={"plastic":1} and change.returns.is_empty(),"small to strong requires only original recipe difference")
	near(inside);restore_body();arena.survival.hunger=30;arena.bag.entries.clear();arena.bag.add("plastic",1);power.start_lamp(inside,"strong")
	check(power.lamps[inside].kind=="small" and power.lamps[inside].enabled and not power.lamps[inside].powered,"replacement preserves old type/switch but suspends its supply")
	var key: String=sys.job_key(inside,-1);sys.advance_job(key,5);sys.cancel_action(key)
	check(power.lamps[inside].kind=="small" and power.lamps[inside].enabled and arena.bag.count("plastic")==1,"cancel refunds delta and resumes original lamp")
	check(install(inside,"strong") and power.lamps[inside].kind=="strong" and not power.lamps[inside].enabled and power.lamps.size()==1,"complete replacement keeps one attachment and defaults off")
	power.toggle(inside);power.charge=25;var growth: float=station.plants[0].growth;start=power.consumed;arena.advance_calendar(3600)
	check(is_equal_approx(power.consumed-start,25) and is_equal_approx(power.charge,0) and is_equal_approx(station.plants[0].growth-growth,.25),"strong lamp consumes100W and splits at actual battery exhaustion")
	check(power.lamps[inside].enabled and not power.lamps[inside].powered,"power loss preserves manual requested state")
	power.charge=1000;power.dispatch(arena.world_time);check(power.lamps[inside].powered and sys.climate(station,arena.world_time).light_level==2,"power restoration supplies the still-requested strong lamp")
	check(install(inside,"small") and arena.bag.count("plastic")>=1 and not power.lamps[inside].enabled,"downgrade refunds recipe difference only on completion")
	check(install(outside,"strong"),"second host supports a different variant")
	power.toggle(outside);arena.world_time=12*3600;power.charge=1000;power.dispatch(arena.world_time)
	check(sys.climate(home.stations[outside],arena.world_time).light_level==2,"natural light plus artificial bonus caps at two")
	home.set_light_weather("rain");check(sys.climate(home.stations[outside],arena.world_time).light_level==2,"rain subtracts natural light but not powered strong bonus")
	power.toggle(outside);check(not power.lamps[outside].enabled and sys.climate(home.stations[outside],arena.world_time).light_level==0,"manual off immediately removes bonus")
	arena.world_time=5*3600;arena.advance_calendar(7200);check(not power.lamps[outside].enabled,"sunrise does not automatically turn disabled lamp on")
	home.set_light_weather("clear");near(inside);sys.open(inside);await process_frame
	check(paused and arena.ui.panel.has_node("GrowLampKind") and arena.ui.panel.has_node("GrowLampAction"),"actual planter page exposes type chooser and attachment action")
	var clock: float=arena.world_time;await process_frame;check(arena.world_time==clock,"attachment page freezes calendar");arena.ui.back()
	var sprite=power.lamps[inside].sprite;near(inside);restore_body();close_notice();arena.player.position=home.ARRIVAL;var destination:=Vector2.ZERO
	for point in [Vector2(744,720),Vector2(1008,720),Vector2(864,840),Vector2(600,840)]:
		if arena.maintenance.move_issue(inside,point,0)=="":destination=point;break
	check(destination!=Vector2.ZERO and arena.maintenance.begin(inside,"move",destination,0),"host can move with its typed attachment")
	near(inside);arena.maintenance.progress(inside,5);check(power.lamps[inside].kind=="small" and power.lamps[inside].sprite==sprite and sprite.position==home.stations[inside].position+Vector2(18,-4),"moving retains lamp identity and grounding")
	near(outside);restore_body();close_notice();arena.ui.menu_open=false;arena.ui.sync_pause();arena.home_durability.begin_battle();arena.home_durability.hit(outside,100)
	check(not power.lamps.has(outside),"destroyed host removes attached lamp and power request")
	check(not arena.persistence_enabled,"test saves stay off")
	arena.free();paused=false;print("GROW LAMPS: ",checks," checks; failed=",failed);quit(1 if failed else 0)
