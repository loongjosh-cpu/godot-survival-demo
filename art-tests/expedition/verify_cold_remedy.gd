extends "res://expedition/verify_gut_illness.gd"
func verify():
	var state=Injury.new();state.roll=func():return 0.15
	check(not state.catch_cold(0),"explicit cold exposure fails at15percent boundary")
	state.roll=func():return 0.1499
	check(state.catch_cold(0) and state.diseases.cold==172800,"successful cold lasts48 game hours")
	check(state.stamina_scale(172799)==0.8 and state.sanity_rate(172799)==1 and state.damage_rate(0)==0,"cold reduces capacity and sanity but adds no direct damage")
	state.infect("parasites",0,false);state.treat("stimulant",100,0)
	check(is_equal_approx(state.stamina_scale(1),1.2) and state.sanity_rate(1)==2,"cold capacity multiplies with stimulant while illness sanity losses sum")
	state.treat("medicine",100,1)
	check(state.diseases.has("cold") and not state.diseases.has("parasites"),"ordinary medicine cannot cure cold")
	check(state.preview("herbal_decoction",100,1).effective,"targeted remedy works without missing health")
	state.treat("herbal_decoction",50,1)
	check(not state.diseases.has("cold") and state.stamina_scale(1)==1.5,"remedy removes cold only")
	check(not state.preview("herbal_decoction",50,1).effective,"no cold refuses remedy rather than healing")
	state=Injury.new();state.catch_cold(0,false)
	check(state.next_boundary(1,200000)==172800,"calendar splits at exact cold recovery")
	state.resolve(172800);check(state.diseases.is_empty() and state.sanity_rate(172800)==0 and state.stamina_scale(172800)==1,"natural recovery removes cold penalties exactly once")
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	clean();arena.stamina=100;arena.medical.catch_cold(arena.world_time,false)
	check(arena.stamina_limit()==80,"runtime capacity uses cold modifier")
	arena.survival.hunger=100;arena.survival.water=100;arena.survival.sanity=50;arena.advance_calendar(3600)
	check(arena.survival.sanity==49 and arena.stamina==80,"real calendar drains one sanity and clamps current stamina")
	paused=true;var clock: float=arena.world_time;var deadline: float=arena.medical.diseases.cold;await process_frame
	check(arena.world_time==clock and arena.medical.diseases.cold==deadline,"pause freezes cold game-calendar progress")
	paused=false;arena.bag.add("herbal_decoction",2);use("herbal_decoction")
	check(arena.bag.count("herbal_decoction")==1 and not arena.medical.diseases.has("cold") and arena.stamina==80,"real use consumes one without restoring stamina")
	use("herbal_decoction");check(arena.bag.count("herbal_decoction")==1,"ineffective real use preserves remedy")
	var item: Dictionary=arena.Items.info("herbal_decoction")
	check(item.stack==3 and item.size==Vector2i.ONE and arena.Items.quality("herbal_decoction")==2,"approved remedy dimensions stack and green quality")
	var id:=make("basic_kitchen",Vector2(600,1080));var panel=arena.homestead.kitchens[id]
	prepare_fixture(panel,"FOOD-030");near(id);panel.fuel_left=10
	check(panel.approve(),"real charcoal kitchen starts original herbal recipe")
	panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(panel.order.state=="done" and arena.bag.count("herbal_decoction")==1 and arena.bag.count("herb")==0 and arena.bag.count("raw_water")==0,"herb2 raw water1 produces exactly one remedy")
	check(is_equal_approx(panel.fuel_left,7),"herbal recipe charges existing three heat")
	prepare_fixture(panel,"FOOD-030");arena.bag.entries.clear();arena.bag.add("herb",2);arena.bag.add("water",1);near(id);panel.fuel_left=10
	check(panel.approve(),"safe water substitutes for raw water in existing kitchen path")
	panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("herbal_decoction")==1 and arena.bag.count("water")==0,"safe-water recipe conserves inputs and output")
	make("small_battery",Vector2(720,1080));var electric_id:=make("electric_kitchen",Vector2(840,1080));var electric=arena.homestead.facilities[electric_id]
	prepare_fixture(electric,"FOOD-030");near(electric_id);arena.power.charge=500;var spent: float=arena.power.consumed
	check(electric.approve(),"powered kitchen starts the same canonical remedy recipe")
	electric.order.advance(5,arena.survival,arena.advance_calendar)
	check(electric.order.state=="done" and arena.bag.count("herbal_decoction")==1 and is_equal_approx(arena.power.consumed-spent,100),"electric remedy uses100Wh without charcoal or duplicate charge")
	check(arena.ui.icon("herbal_decoction")!=null and arena.ui.icon("status_cold")!=null,"runtime remedy and cold status have readable item art")
	check(not arena.persistence_enabled,"cold remedy keeps saves off")
	arena.free();paused=false;await process_frame;print("COLD REMEDY: ",checks," checks; failed=",failed);quit(1 if failed else 0)

