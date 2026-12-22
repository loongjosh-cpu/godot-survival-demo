extends "res://expedition/verify_advanced_batch.gd"
const Injury=preload("res://systems/injury_state.gd")
func clean():
	arena.medical=Injury.new();arena.survival=arena.Survival.new();arena.health=100;arena.medical_pause=false;arena.bag.entries.clear()
func fed_hours(hours: int):
	for i in range(hours):
		arena.survival.hunger=100;arena.survival.water=100;arena.advance_calendar(3600)
func use(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:arena.use_item(i);return
	assert(false,"missing item "+id)
func verify():
	for test in [["gastro",0.1999,true],["gastro",0.2,false],["food_poisoning",0.2499,true],["food_poisoning",0.25,false],["parasites",0.1499,true],["parasites",0.15,false]]:
		var state=Injury.new();state.roll=func():return float(test[1])
		check(state.infect(test[0],0)==test[2],"ordinary illness fixed probability boundary "+str(test))
	var state=Injury.new();check(not state.infect("unknown",0,false),"unknown illness cannot be silently introduced")
	state.infect("gastro",0,false);state.infect("gastro",3600,false)
	check(state.diseases.size()==1 and state.diseases.gastro==90000,"repeated disease refreshes by maximum rather than adding durations")
	state.infect("food_poisoning",0,false);state.infect("parasites",0,false);var body=load("res://systems/survival.gd").new();body.modifiers.other={"water_cost":1.25};state.sync_modifiers(body,3600)
	check(body.product("hunger_cost")==3 and body.product("water_cost")==1.875,"different illnesses multiply and keep independent modifiers")
	state.treat("medicine",100,3600);state.sync_modifiers(body,3600)
	check(body.product("hunger_cost")==1 and body.product("water_cost")==1.25,"medicine removes disease modifiers without deleting unrelated modifiers")
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	clean();arena.survival.water=20;arena.bag.add("raw_water",2);arena.medical.roll=func():return 0.0
	use("raw_water")
	check(arena.survival.water==60 and arena.bag.count("raw_water")==1 and arena.medical.diseases.has("gastro"),"real untreated-water use restores prototype forty water and can cause gastrointestinal illness")
	check(arena.survival.product("water_cost")==1.5,"drinking immediately applies disease water multiplier")
	arena.survival.water=100;var deadline: float=arena.medical.diseases.gastro;use("raw_water")
	check(arena.bag.count("raw_water")==1 and arena.medical.diseases.gastro==deadline,"full-water refusal neither consumes item nor rerolls illness")
	clean();arena.survival.water=20;arena.bag.add("water",1);arena.medical.roll=func():return 0.0
	use("water");check(not arena.medical.diseases.has("gastro") and arena.survival.water==60,"safe water never enters untreated-water infection roll")
	clean();arena.survival.water=20;arena.bag.add("raw_water",1);arena.medical.roll=func():return 1.0
	use("raw_water");check(arena.medical.diseases.is_empty() and arena.bag.count("raw_water")==0,"failed untreated-water illness roll still drinks exactly one")
	clean();arena.medical.infect("gastro",arena.world_time,false);arena.medical.sync_modifiers(arena.survival,arena.world_time);fed_hours(12)
	check(arena.health==88 and arena.medical.damage_rate(arena.world_time)==0 and arena.survival.product("water_cost")==1.5,"gastrointestinal damage ends at twelve hours while thirst penalty continues")
	var info: String=arena.medical.statuses(arena.world_time)[0].text
	check("已停止" in info,"status text distinguishes stopped damage from ongoing thirst")
	fed_hours(12);check(arena.health==88 and not arena.medical.diseases.has("gastro") and arena.survival.product("water_cost")==1,"twenty-four-hour natural recovery removes multiplier without more damage")
	clean();arena.medical.infect("food_poisoning",arena.world_time,false);fed_hours(24)
	check(arena.health==76 and arena.medical.damage_rate(arena.world_time)==0 and arena.survival.product("hunger_cost")==1.5,"food poisoning damage ends after twenty-four hours")
	fed_hours(24);check(arena.health==76 and arena.survival.product("hunger_cost")==1,"food poisoning naturally ends at forty-eight hours")
	clean();arena.medical.infect("parasites",arena.world_time,false);arena.medical.infect("food_poisoning",arena.world_time,false);arena.medical.infect("gastro",arena.world_time,false);arena.advance_calendar(3600,true)
	check(arena.survival.hunger==85 and arena.survival.water==92.5 and arena.survival.sanity==99,"field hour applies hunger x3, water x1.5 and one sanity loss")
	check(arena.health==98,"independent two disease damage rates add rather than multiply")
	arena.medical.add_wound("bite",arena.world_time);arena.medical.diseases.wound_infection=arena.world_time+259200
	check(arena.medical.damage_rate(arena.world_time)==11,"bite bleeding and three disease damage sources add independently")
	arena.health=50;arena.bag.add("medicine",2);use("medicine")
	check(arena.health==100 and arena.bag.count("medicine")==1 and arena.medical.diseases.size()==1 and arena.medical.diseases.has("wound_infection"),"one real medicine heals and cures all three ordinary diseases while retaining wound infection")
	check(arena.survival.product("hunger_cost")==1 and arena.survival.product("water_cost")==1,"all ordinary disease modifiers disappear immediately after treatment")
	clean();arena.medical.infect("parasites",arena.world_time,false);arena.bag.add("medicine",1);use("medicine")
	check(arena.health==100 and arena.medical.diseases.is_empty() and arena.bag.count("medicine")==0,"full-health disease-only treatment consumes one medicine")
	arena.bag.add("medicine",1);use("medicine");check(arena.bag.count("medicine")==1,"no-effect medicine is still not consumed")
	clean();arena.medical.diseases.parasites=arena.world_time+1800;arena.advance_calendar(3600,true)
	check(is_equal_approx(arena.survival.hunger,92.5) and is_equal_approx(arena.survival.sanity,99.5),"mid-interval parasite expiry prorates both hunger and sanity correctly")
	clean();arena.medical.diseases.food_poisoning=arena.world_time+24*3600+1800;arena.advance_calendar(3600)
	check(is_equal_approx(arena.health,99.5) and arena.survival.product("hunger_cost")==1.5,"mid-interval end of harmful stage stops damage but retains food penalty")
	clean();arena.medical.infect("parasites",arena.world_time,false);arena.survival.sanity=81;arena.advance_calendar(7200,false,10)
	check(is_equal_approx(arena.survival.energy,87.4) and arena.survival.sanity==79,"energy cost splits exactly across high-sanity threshold")
	clean();arena.medical.infect("parasites",arena.world_time,false);arena.survival.sanity=20;arena.advance_calendar(3600,false,10)
	check(is_equal_approx(arena.survival.energy,73) and arena.survival.sanity==19,"crossing low-sanity cap clamps before work rather than hiding its energy cost")
	clean();arena.medical.infect("parasites",arena.world_time,false);arena.survival.sanity=81
	check(is_equal_approx(arena.departure_energy(),19.6),"button-only travel cost previews the same sanity-threshold integration")
	clean();arena.medical.infect("gastro",arena.world_time,false);arena.health=21;var actual: float=arena.advance_calendar(7200,false,0,true)
	check(arena.health==20 and actual==3600 and arena.medical_pause,"disease damage interrupts accelerated work at health twenty")
	clean();arena.medical.infect("parasites",arena.world_time,false);arena.medical.infect("food_poisoning",arena.world_time,false);arena.medical.infect("gastro",arena.world_time,false);arena.ui.toggle_character();await process_frame
	var button=arena.ui.panel.get_node("HealthPageButton");await click(button.get_global_rect().get_center())
	check(arena.ui.page=="health" and paused and arena.ui.menu_open,"native character-page button opens paused health overview")
	check("×3.00" in arena.ui.panel.get_node("HealthTotals").text and "×1.50" in arena.ui.panel.get_node("HealthTotals").text,"health page shows final combined hunger and water multipliers")
	var list=arena.ui.panel.get_node("HealthStatusList");check(list.get_child(0).has_node("Health_gastro") and list.get_child(0).has_node("Health_food_poisoning") and list.get_child(0).has_node("Health_parasites"),"all ordinary diseases have individual scrollable rows")
	var now: float=arena.world_time;await process_frame;await process_frame;check(now==arena.world_time,"reading health overview freezes all disease clocks")
	arena.ui.back();check(arena.ui.page=="character" and arena.ui.menu_open,"health back returns to character page")
	arena.ui.back();await process_frame
	var strip
	for child in arena.ui.get_children():
		if child.get_script()==load("res://expedition/injury_hud.gd"):strip=child
	await click(strip.get_node("Injury_gastro").get_global_rect().get_center());check(arena.ui.page=="health" and paused,"native disease icon opens health page")
	for id in ["gastro","food_poisoning","parasites"]:check(arena.ui.icon("status_"+id)!=null,"dedicated ordinary illness icon: "+id)
	check(not arena.persistence_enabled,"disease development leaves saves off")
	print("ORDINARY ILLNESS: ",checks," checks; failed=",failed);arena.free();paused=false;quit(1 if failed else 0)
