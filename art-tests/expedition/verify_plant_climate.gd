extends "res://expedition/verify_home_raid.gd"
const Weather=preload("res://systems/home_weather.gd")
const Plant=preload("res://systems/plant_state.gd")
class FixedWeather:
	extends "res://systems/home_weather.gd"
	var fixed:=18.0
	func temperature(_time: float) -> float:return fixed
	func scene_temperature(_time: float,_floor: int,_indoor: bool) -> float:return fixed
func clear_ui():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	arena.ui.menu_open=false;paused=false
func stock(part: String):
	clear_ui();restore_body();arena.bag.entries.clear()
	for item in arena.thermal.SPECS.data[part].inputs:arena.bag.add(item,arena.thermal.SPECS.data[part].inputs[item])
func finish_work(id: String):
	for i in range(20):
		if not arena.homestead.jobs.has(arena.thermal.key(id)):return
		restore_body();arena.homestead.advance_job(arena.thermal.key(id),15)
	check(false,"bounded thermal work completes")
func install(id: String,part: String) -> bool:
	stock(part);near(id)
	if not arena.thermal.start(id,part):return false
	finish_work(id);return arena.home_site.stations[id].thermal.parts.has(part)
func verify():
	var w=Weather.new(20261026);var other=Weather.new(20261026);var previous: Dictionary={};var repeats:=0
	for i in range(80):
		var t: float=i*21600;var current: Dictionary=w.sample(t)
		check(current==other.sample(t) and w.temperature(t)==w.temperature(t+21599),"seeded Celsius stays fixed in six-hour segment "+str(i))
		if not previous.is_empty():
			check(absf(current.outside-previous.outside)<=6.000001 and absf(current.room-previous.room)<=2.000001 and absf(current.basement-previous.basement)<=.500001,"scene thermal response caps "+str(i))
			if w.at(t).kind==w.at(t-21600).kind:repeats+=1
		previous=current.duplicate(true)
	check(repeats>0,"six-hour boundaries permit unchanged weather")
	var before: Dictionary=w.sample(28800).duplicate(true);w.forecast(30*86400)
	check(w.sample(28800)==before and w.sample(28800)==other.sample(28800),"future forecast cannot reroll current scene temperatures")
	check(w.scene_temperature(12*3600,1,false)>=w.temperature(12*3600),"balcony follows outside plus possible sunshine")
	await setup();arena.raids.enabled=false
	for crop in arena.homestead.CROPS.data:
		check(crop.has_all(["temperature_min","temperature_max"]) and not crop.has("temperature") and not crop.has("optimum"),"crop uses one Celsius range only: "+crop.id)
		for temp in [float(crop.temperature_min),float(crop.temperature_max),float(crop.temperature_min)-.01,float(crop.temperature_max)+.01]:
			var plant=Plant.new();plant.sow(crop);plant.water_until=100000
			plant.advance(0,3600,func(_t):return {"temperature":temp,"light_level":0 if crop.get("dark_only",false) else 2})
			var expected:=1.0 if temp>=float(crop.temperature_min) and temp<=float(crop.temperature_max) else 0.0
			check(is_equal_approx(plant.growth,expected),"full speed or pause at Celsius boundary: "+crop.id+" "+str(temp))
	var fixed=FixedWeather.new();fixed.force("clear",false);arena.weather=fixed
	var pot:=make("small_planter",Vector2(600,1104));var large:=make("large_planter",Vector2(720,1104));var glass:=make("greenhouse",Vector2(888,1104));var nursery:=make("nursery",Vector2(1056,1104));var mushroom:=make("mushroom_bed",Vector2(600,1248));make("large_battery",Vector2(720,1248))
	var work=arena.thermal;var sys=arena.homestead;var power=arena.power;var station: Dictionary=arena.home_site.stations[pot]
	for device in power.loads.values():device.enabled=false
	power.charge=4000;power.dispatch(arena.world_time)
	stock("cover");near(pot);var material_before: Dictionary=arena.bag.totals();check(work.start(pot,"cover"),"cover starts through actual material reservation")
	var reserved: Dictionary={}
	for line in sys.jobs[work.key(pot)].sources:reserved[line.id]=int(reserved.get(line.id,0))+int(line.quantity)
	var reserved_correct: bool=reserved.size()==work.SPECS.data.cover.inputs.size()
	for item in work.SPECS.data.cover.inputs:reserved_correct=reserved_correct and int(reserved.get(item,0))==int(work.SPECS.data.cover.inputs[item])
	check(reserved_correct and not station.thermal.parts.has("cover"),"one real set of cover materials is reserved without installing early")
	var clock: float=arena.world_time;paused=true;check(sys.advance_job(work.key(pot),15)==0 and arena.world_time==clock,"paused installation spends no time");paused=false
	await key(true);var held_clock: float=arena.world_time;sys.advance_work(1)
	check(arena.world_time>held_clock and sys.jobs[work.key(pot)].progress>0,"real held E routes to mounted attachment work")
	var held_progress: float=sys.jobs[work.key(pot)].progress;arena.player.velocity=Vector2(1,0);sys.advance_work(2)
	check(sys.jobs[work.key(pot)].progress==held_progress,"movement pauses attachment work even while E is held")
	arena.player.velocity=Vector2.ZERO;await key(false);sys.advance_work(2)
	check(sys.jobs[work.key(pot)].progress==held_progress,"releasing E pauses attachment work")
	sys.advance_job(work.key(pot),4);sys.cancel_action(work.key(pot));check(arena.bag.totals()==material_before and not station.thermal.parts.has("cover"),"cancelled half-install returns exact reserved inputs")
	check(install(pot,"cover") and install(pot,"pad") and install(pot,"shade"),"cover pad and shade coexist on one planter")
	check(not work.start(pot,"cover"),"duplicate attachment rejected");clear_ui()
	check(not work.allowed(arena.home_site.stations[glass],"pad") and not work.allowed(arena.home_site.stations[nursery],"cover"),"integrated greenhouse and nursery reject duplicate thermal hardware")
	check(work.allowed(arena.home_site.stations[mushroom],"pad") and not work.allowed(arena.home_site.stations[mushroom],"shade"),"mushroom supports heating without shading or light")
	var s: Dictionary=station.thermal
	check(not power.loads["load_"+work.pad_id(pot)].enabled and not s.shaded,"new heater defaults off and shade retracted")
	fixed.fixed=8;arena.world_time=floorf(arena.world_time/86400)*86400+18*3600;s.index=floori(arena.world_time/21600)-1;s.passive=20
	work.sync_station(station,arena.world_time);check(is_equal_approx(s.passive,14),"night cover retains half of stored solar heat")
	work.sync_station(station,arena.world_time+21600);check(is_equal_approx(s.passive,11),"second cold segment continues passive heat loss")
	s.index=floori(arena.world_time/21600);near(pot);work.toggle(pot,"cover");work.toggle(pot,"cover")
	check(s.passive==8,"opening and reclosing a cover cannot restore discarded solar heat")
	s.index=floori(arena.world_time/21600);s.passive=14;near(pot);work.set_temperature(pot,22);work.toggle(pot,"pad")
	check(sys.climate(station,arena.world_time).temperature==22,"cover plus heater reaches setpoint when within eight degrees")
	var used: float=power.consumed;restore_body();clear_ui();arena.advance_calendar(3600)
	check(is_equal_approx(power.consumed-used,50),"mounted heater consumes exactly fifty Wh per game hour")
	near(pot);work.toggle(pot,"cover");check(sys.climate(station,arena.world_time).temperature==16,"uncovered heater has an eight-degree capability limit")
	power.charge=0;power.dispatch(arena.world_time);check(sys.climate(station,arena.world_time).temperature==8 and s.setpoint==22,"blackout removes active heat and retains setting")
	power.charge=4000;power.dispatch(arena.world_time);work.toggle(pot,"pad");work.toggle(pot,"cover");var natural: float=s.passive
	for i in range(4):work.toggle(pot,"pad");work.toggle(pot,"pad")
	check(s.passive==natural,"heater toggling cannot create stored free electrical heat")
	fixed.fixed=30;arena.world_time=floorf(arena.world_time/86400)*86400+12*3600;work.toggle(pot,"cover")
	check(sys.climate(station,arena.world_time).temperature==33,"uncovered sunny planter has three-degree radiation gain")
	work.toggle(pot,"shade");check(sys.climate(station,arena.world_time).temperature==30 and sys.climate(station,arena.world_time).light_level==1,"shade removes radiation gain at the cost of one natural light level")
	power.mount(pot,"small");power.lamps[pot].enabled=true;power.dispatch(arena.world_time)
	check(sys.climate(station,arena.world_time).light_level==2,"shade never subtracts artificial lamp light")
	power.lamps[pot].enabled=false
	fixed.fixed=8;near(pot);work.toggle(pot,"shade");work.toggle(pot,"pad")
	station.plants[0].sow(sys.crop("chili"));station.plants[0].water_until=arena.world_time+10000
	power.charge=25;power.dispatch(arena.world_time);used=power.consumed;restore_body();clear_ui();arena.advance_calendar(3600)
	check(is_equal_approx(station.plants[0].growth,.5) and is_equal_approx(power.consumed-used,25),"actual crop grows only through paid half-hour heat before blackout while daylight remains")
	station.plants[0].clear();power.charge=4000
	fixed.fixed=8;arena.world_time=floorf(arena.world_time/86400)*86400+18*3600;var greenhouse: Dictionary=arena.home_site.stations[glass];greenhouse.thermal.passive=8;greenhouse.thermal.index=floori(arena.world_time/21600)
	var seedbed: Dictionary=arena.home_site.stations[nursery];seedbed.thermal.passive=8;seedbed.thermal.index=floori(arena.world_time/21600)
	power.loads["load_"+glass].enabled=true;power.loads["load_"+nursery].enabled=true;power.dispatch(arena.world_time)
	check(sys.climate(greenhouse,arena.world_time).temperature==20 and sys.climate(seedbed,arena.world_time).temperature==16,"existing greenhouse and nursery have distinct twelve/eight-degree heating capability")
	check(sys.climate(greenhouse,arena.world_time).growth_multiplier==1.2 and greenhouse.plants.size()==6,"existing greenhouse retains speed bonus and six shared-temperature slots")
	for device in power.loads.values():device.enabled=false
	fixed.fixed=18;near(pot);power.dispatch(arena.world_time);arena.bag.entries.clear();arena.bag.add("beet_seeds",1);restore_body()
	check(sys.start_action(pot,0,"sow","beet"),"ordinary planter can sow former T1 crop when actual Celsius permits")
	fixed.fixed=40;sys.advance_job(sys.job_key(pot,0),15)
	check(sys.jobs.has(sys.job_key(pot,0)) and station.plants[0].crop.is_empty(),"sowing rechecks final temperature and retains paid seed when weather becomes unsuitable")
	fixed.fixed=18;sys.advance_job(sys.job_key(pot,0),1)
	check(not sys.jobs.has(sys.job_key(pot,0)) and station.plants[0].crop.id=="beet","completed sow resumes at suitable temperature without consuming another seed")
	station.plants[0].clear();clear_ui();near(pot)
	work.open(pot);await process_frame;check(paused and arena.ui.page=="plant_climate" and arena.ui.panel.has_node("PlantSetpoint"),"real climate menu renders setpoint and pauses")
	work.set_temperature(pot,26);check(s.setpoint==26,"paused setpoint changes without advancing calendar");arena.ui.back()
	near(pot);power.loads["load_"+work.pad_id(pot)].enabled=true;power.dispatch(arena.world_time);check(work.start(pot,"pad",true),"real heater dismantling starts")
	used=power.consumed;sys.advance_job(work.key(pot),2.5);power.toggle("load_"+work.pad_id(pot))
	check(not power.loads["load_"+work.pad_id(pot)].enabled and power.consumed==used,"dismantling suspends heater and power page cannot reactivate it")
	sys.cancel_action(work.key(pot));check(s.parts.has("pad") and power.loads["load_"+work.pad_id(pot)].enabled,"cancel dismantling restores installed heater and requested switch")
	clear_ui();near(pot);arena.bag.entries.clear();restore_body();check(work.start(pot,"pad",true),"heater dismantling can restart")
	arena.survival.energy=0;sys.advance_job(work.key(pot),15)
	check(not s.parts.has("pad") and not power.loads.has("load_"+work.pad_id(pot)) and arena.bag.count("wire")==1,"zero-energy dismantling refunds fifty percent rounded down exactly once")
	check(install(large,"cover") and install(large,"pad"),"second planter gets independent thermal state")
	var large_state: Dictionary=arena.home_site.stations[large].thermal;large_state.setpoint=24;var passive: float=large_state.passive;near(large)
	check(arena.maintenance.begin(large,"move",Vector2(744,1320),0),"real maintenance starts relocation of decorated planter")
	arena.maintenance.progress(large,15)
	check(arena.home_site.stations[large].thermal==large_state and large_state.setpoint==24 and large_state.passive==passive,"relocation preserves attachment identity setpoint and passive state")
	stock("shade");near(large);work.start(large,"shade");var payload: Array=arena.home_durability.payload(large);var reserved_count:=0
	for record in payload:reserved_count+=int(record.quantity)
	check(reserved_count==4,"destruction payload contains only reserved new accessory inputs, not installed hardware")
	arena.home_durability.begin_battle();arena.home_durability.hit(large,100)
	check(not sys.jobs.has(work.key(large)),"destruction removes interrupted accessory work after spilling inputs once")
	check(arena.home_site.stations[large].destroyed and not power.loads.has("load_"+work.pad_id(large)),"enemy destruction removes attached power load without refunding built hardware")
	arena.home_durability.ledger.live=false;clear_ui();arena.set_phase("field");arena.current_floor=0;arena.apply_floor();fixed.force("rain",false)
	check(arena.exposure_environment().danger,"school courtyard rain uses live exposure adapter")
	arena.current_floor=1;arena.apply_floor();check(not arena.exposure_environment().danger,"school building shields rain without temperature illness")
	arena.travelling=true;arena.garage.trip_vehicle="gas_car";check(not arena.exposure_environment().danger,"car travel shields rain")
	arena.garage.trip_vehicle="motorcycle";check(arena.exposure_environment().danger,"motorcycle travel remains exposed to rain")
	for vehicle in ["walk","bicycle","motorcycle","gas_car","electric_car"]:
		arena.garage.trip_vehicle=vehicle;arena.medical.cold_exposure=0;arena.medical.cold_safe=0;arena.medical.diseases.erase("cold");restore_body();arena.advance_calendar(3600)
		check(arena.medical.cold_exposure==(0 if vehicle in ["gas_car","electric_car"] else 3600),"actual travel clock rain exposure: "+vehicle)
	arena.travelling=false;check(not arena.persistence_enabled,"integrated climate keeps test save disabled")
	arena.free();paused=false;await process_frame;print("PLANT CLIMATE: ",checks," checks; failed=",failed);quit(1 if failed else 0)
