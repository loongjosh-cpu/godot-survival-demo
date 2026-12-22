extends "res://expedition/verify_home_raid.gd"
const Weather=preload("res://systems/home_weather.gd")
const Filter=preload("res://expedition/filter_state.gd")
func tick(seconds: float):
	while seconds>.000001:
		restore_body();var amount:=minf(seconds,3600);arena.advance_calendar(amount);seconds-=amount
func close_notice():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	paused=false;arena.ui.menu_open=false
func verify():
	var first=Weather.new(98231);var second=Weather.new(98231);var original: Array=first.forecast(28800)
	check(original.size()==31 and original.back().index==31,"forecast covers remaining today and seven full future days")
	for i in range(32):check(first.at(i*21600)==second.at(i*21600),"seed stable weather and wind segment "+str(i))
	first.forecast(20*86400);check(first.forecast(28800)==original,"forecast queries never reroll existing segments")
	for kind in ["clear","cloudy","rain"]:
		first.force(kind,true);var temp: float=first.temperature(21600)
		check(temp>=4 and temp<=30 and first.temperature(21600)==first.temperature(43199),"approved six-hour Celsius climate bounds "+kind)
	check(first.boundary(21599,30000)==21600,"calendar stops at exact six-hour weather transition")
	await setup();arena.raids.enabled=false
	var rain:=make("rain_collector",Vector2(600,1104));var tank:=make("water_tank",Vector2(744,1104));var wind:=make("wind_generator",Vector2(888,1104));var forecast:=make("weather_station",Vector2(1056,1104));var table:=make("manufacturing_table",Vector2(600,1248));var cabinet:=make("advanced_cabinet",Vector2(744,1248));make("large_battery",Vector2(936,1248));var generator:=make("small_generator",Vector2(1080,1248))
	var sys=arena.utilities;var station: Dictionary=arena.home_site.stations[rain];var grid=station.grid
	check(station.filter.filter_uses==10 and grid.columns==4 and grid.rows==4 and not station.shared,"collector has one paid initial full filter and independent4x4 grid")
	check(arena.home_durability.ledger.assets[rain].maximum==150 and arena.home_durability.ledger.assets[tank].maximum==200,"collector is production150 and tank storage200")
	check(arena.home_durability.ledger.assets[forecast].maximum==150 and arena.power.loads.has("load_"+forecast),"weather station production150 with real50W load")
	check(arena.home_site.stations[cabinet].grid.columns==6 and not arena.home_site.stations[cabinet].shared,"advanced cabinet builds original independent6x8")
	check(arena.homestead.facilities.has(table) and arena.homestead.facilities[table].left!=arena.ui.workbench.left,"new manufacturing table owns its own input and queue")
	check(arena.construction.placement_issue(arena.construction.spec("rain_collector"),Vector2(600,720))!="" and arena.construction.placement_issue(arena.construction.spec("wind_generator"),Vector2(600,720),"",-1)!="","rain and wind refuse enclosed house/basement")
	arena.weather.force("rain",true);arena.world_time=20*3600;arena.power.charge=0;var produced: float=arena.power.produced
	check(arena.power.supply(arena.world_time)==500,"wind supplies500W in rainy night")
	var now: float=arena.world_time;tick(3599);check(grid.count("raw_water")==0,"rain gives no premature first unit");tick(1)
	check(grid.count("raw_water")==1 and is_equal_approx(arena.power.produced-produced,500),"same calendar hour collects one water and500Wh")
	check(arena.home_site.stations[forecast].get("observed_at",-1)>=now,"powered weather station caches real forecast")
	arena.weather.force("cloudy",false);tick(3600);check(grid.count("raw_water")==1 and arena.power.supply(arena.world_time)==0,"cloudy no rain and no wind yields neither source")
	arena.weather.force("rain",false);grid.entries.clear();station.rain_progress=0;tick(900);arena.weather.force("clear",false);tick(7200);arena.weather.force("rain",false);tick(2700)
	check(grid.count("raw_water")==1 and is_zero_approx(station.rain_progress),"partial rain progress survives dry interval without counting dry time")
	grid.entries.clear();grid.add("raw_water",24);station.rain_progress=0;tick(36000);grid.remove(0,1);tick(3599);check(grid.count("raw_water")==23,"full collector cannot bank a hidden catch-up backlog");tick(1);check(grid.count("raw_water")==24,"new vacancy needs fresh full rainy hour")
	check(grid.add("wood",1)==1 and grid.add_at("wood",1,0,0)==1,"rain grid rejects unrelated items through both entry paths")
	var tank_grid=arena.home_site.stations[tank].grid;check(tank_grid.add("raw_water",1)==1 and tank_grid.add("water",55)==1,"tank only accepts net water and has finite54 capacity");tank_grid.entries.clear()
	check(not arena.construction.shared_sources().any(func(source):return source.grid==grid or source.grid==tank_grid),"neither water store leaks into shared crafting network")
	# Filter usage is transaction state, never an interchangeable stack total.
	grid.entries.clear();grid.add("raw_water",5);sys.selected=rain;near(rain);var clock: float=arena.world_time;var energy: float=arena.survival.energy
	check(sys.filter_water(true)==5 and grid.count("water")==5 and station.filter.filter_uses==5,"manual five-water filter consumes five uses exactly")
	check(arena.world_time==clock and arena.survival.energy==energy,"filter inventory action costs no time or energy")
	arena.bag.entries.clear();check(sys.remove_filter() and arena.bag.entries[0].filter_uses==5,"unmount preserves partially used filter")
	check(sys.install_filter() and station.filter.filter_uses==5 and arena.bag.count("filter_module")==0,"remount does not restore used capacity")
	grid.add("raw_water",7);check(sys.filter_water(true)==5 and station.filter.is_empty() and grid.count("raw_water")==2,"depleted filter disappears and cannot over-process")
	arena.bag.entries.clear();arena.bag.add("filter_module",1,-1,{"filter_uses":3});arena.bag.add("filter_module",1,-1,{"filter_uses":8});arena.bag.add("filter_module",1)
	check(arena.bag.entries.size()==3,"unequal filter states never merge")
	arena.bag.organize();check(arena.bag.entries.size()==3 and arena.bag.entries.map(func(e):return e.filter_uses).has(3),"organize preserves every filter remaining count")
	var restored=arena.Bag.new();check(restored.restore(arena.bag.entries) and restored.entries[0].filter_uses==3,"inventory snapshot preserves filter usage")
	check(not arena.bag.drag_entry(0,arena.bag.entries[1].x,arena.bag.entries[1].y,1),"drag cannot merge unequal filter uses")
	check(sys.install_filter() and station.filter.filter_uses==3,"install picks actual component state")
	while arena.bag.add("paper",1)==0:pass
	check(not sys.remove_filter() and station.filter.filter_uses==3,"full bag cannot delete an unmounted component");close_notice()
	# Construction must require full components, not turn used ones into ten-use filters.
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.bag.entries.clear();arena.bag.add("filter_module",1,-1,{"filter_uses":3});arena.bag.add("plastic",2);arena.bag.add("glass",1)
	check(not arena.construction.plan(arena.construction.spec("rain_collector")).missing.is_empty(),"used component cannot satisfy new collector construction")
	arena.bag.add("filter_module",1);check(arena.construction.plan(arena.construction.spec("rain_collector")).missing.is_empty(),"full component satisfies original construction input")
	# Fuel identities and heat all retain their existing accounting rules.
	for fuel in ["charcoal","alcohol","diesel","gasoline"]:
		near(generator);arena.bag.entries.clear();arena.bag.add(fuel,1);var device: Dictionary=arena.power.devices[generator];device.fuel_left=0;device.fuel_id="";device.enabled=false
		check(arena.power.load_fuel(generator,fuel) and device.fuel_left==arena.power.FUEL_HEAT[fuel],"real generator loads proper fuel heat "+fuel)
		check(arena.power.unload_fuel(generator) and arena.bag.count(fuel)==1,"whole unused fuel returns same identity "+fuel)
		arena.power.load_fuel(generator,fuel);device.enabled=true;tick(3600)
		check(is_equal_approx(device.fuel_left,float(arena.power.FUEL_HEAT[fuel])-5),"one hour burns exactly five heat "+fuel)
		check(not arena.power.unload_fuel(generator),"partly spent fuel cannot be recovered whole "+fuel);device.enabled=false
	close_notice();arena.weather.force("clear",true);near(forecast);arena.power.charge=1000;arena.power.dispatch(arena.world_time);sys.open(forecast);await process_frame
	check(paused and arena.ui.page=="forecast","real forecast opens paused page");var before: Array=arena.home_site.stations[forecast].forecast.duplicate(true);arena.ui.back();arena.power.toggle("load_"+forecast);tick(3600)
	check(arena.home_site.stations[forecast].forecast==before,"disabled weather station retains cached forecast without refreshing")
	near(rain);sys.open(rain);await process_frame;check(paused and arena.ui.page=="water" and arena.current_grid()==grid,"real water page routes to correct physical grid");arena.ui.back()
	# Build reservation must consume the full component, leaving the old one intact.
	close_notice();arena.bag.entries.clear();arena.bag.add("filter_module",1,-1,{"filter_uses":3});arena.bag.add("filter_module",1);arena.bag.add("plastic",2);arena.bag.add("glass",1);arena.player.position=arena.home_site.ARRIVAL
	check(arena.construction.begin("rain_collector",Vector2(600,1368)),"second collector begins using full component only")
	var building: String=arena.construction.projects.keys()[0]
	check(arena.bag.count("filter_module")==1 and arena.bag.entries[0].filter_uses==3,"building leaves partially used component untouched");near(building);arena.construction.advance_project(building,15)
	check(arena.home_site.stations[building].filter.filter_uses==10,"completed second collector receives exactly paid full component")
	# Real standalone manufacturing preserves queue separation and ordinary work accounting.
	var panel=arena.homestead.facilities[table];near(table);arena.bag.entries.clear();arena.bag.add("wood",3)
	for i in range(panel.RECIPES.size()):
		if panel.RECIPES[i].id=="MAT-001":panel.choice=i
	check(panel.approve(),"new manufacturing table starts real plank job");panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(panel.order.state=="done" and arena.bag.count("plank")==1 and arena.ui.workbench.order.state=="idle","new table finishes independently of initial table")
	# Changing time step size cannot change wind/solar energy or rain collection.
	make("small_solar",Vector2(1056,1368));arena.power.devices[generator].enabled=false;var readings: Array=[]
	for split in [false,true]:
		arena.weather=Weather.new(4458);arena.power.charge=1000;arena.power.produced=0;arena.power.consumed=0;grid.entries.clear();station.rain_progress=0
		if split:
			for hour in range(48):arena.power.advance(hour*3600,(hour+1)*3600,arena.homestead.advance_plants)
		else:arena.power.advance(0,48*3600,arena.homestead.advance_plants)
		readings.append({"power":arena.power.produced,"used":arena.power.consumed,"charge":arena.power.charge,"water":grid.count("raw_water"),"rain_progress":station.rain_progress})
	check(readings[0]==readings[1],"48-hour fast-forward equals48 hourly steps for weather energy and rain")
	arena.weather.force("rain",true);grid.entries.clear();station.rain_progress=0;arena.home_site.stations[rain].maintenance=true;tick(3600)
	check(grid.count("raw_water")==0,"maintenance suspends collecting rain");arena.home_site.stations[rain].maintenance=false
	arena.set_phase("field");tick(3600);check(grid.count("raw_water")==1,"offsite calendar still collects rain into home grid");arena.set_phase("home")
	# Trading a used component and buying it back must not manufacture new uses.
	var trade=load("res://systems/trade_transaction.gd");var test_bag=arena.Bag.new();test_bag.add("filter_module",1,-1,{"filter_uses":3});var stock: Dictionary={"paper":5,"filter_module":0};var book: Dictionary={};var values: Dictionary={"paper":1,"filter_module":10};var rules: Dictionary={"buy_factor":1,"sell_factor":1}
	var sale: Dictionary=trade.exchange(test_bag,{"filter_module":1},{"paper":1},stock,{},values,rules,{},book)
	check(sale.ok and book.filter_module==[3],"trade retains sold component use count")
	test_bag.entries.clear();test_bag.add("paper",10);var purchase: Dictionary=trade.exchange(test_bag,{"paper":10},{"filter_module":1},stock,{},values,rules,{},book)
	check(purchase.ok and test_bag.entries[0].filter_uses==3,"buyback returns same component capacity rather than fresh10")
	# Grid transfer and mouse drag use the same allowed-item policy.
	near(tank);sys.open(tank);arena.bag.entries.clear();arena.bag.add("raw_water",1);check(not arena.transfer_from_bag(0) and arena.bag.count("raw_water")==1,"real tank transfer refuses raw water without loss");close_notice();sys.open(tank);arena.bag.entries.clear();arena.bag.add("water",1)
	check(arena.transfer_from_bag(0) and tank_grid.count("water")==1,"real tank transfer accepts clean water");check(arena.transfer_from_store("water") and arena.bag.count("water")==1,"real tank withdrawal returns physical water");arena.ui.back()
	# Destruction spills both water and the one installed partially used component.
	near(rain);close_notice();grid.entries.clear();grid.add("water",2);station.filter={"id":"filter_module","quantity":1,"filter_uses":3};arena.home_durability.begin_battle();var result: Dictionary=arena.home_durability.hit(rain,150)
	var matching:=0
	for entry in arena.drops.entries.values():
		if entry.id=="filter_module" and entry.get("filter_uses",10)==3:matching+=int(entry.quantity)
	check(result.get("destroyed",false) and matching==1 and station.filter.is_empty(),"enemy destruction spills exactly one correctly used filter")
	check(not arena.persistence_enabled,"test saves remain disabled")
	arena.free();paused=false;print("HOME UTILITIES: ",checks," checks; failed=",failed);quit(1 if failed else 0)
