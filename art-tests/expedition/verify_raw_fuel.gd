extends "res://expedition/verify_preserved_food.gd"
var rolls:=0
func infection_roll() -> float:rolls+=1;return 0.0
func text_of(node: Node) -> String:
	var result: String=node.text if node is Label else ""
	for child in node.get_children():result+="\n"+text_of(child)
	return result
func verify():
	await setup();arena.raids.enabled=false
	var digits:=RegEx.new();digits.compile("[0-9%％]")
	for id in arena.Items.DATA.data:
		check(not arena.Items.info(id).description.is_empty() and digits.search(arena.Items.info(id).description)==null,"qualitative item description: "+str(id))
	arena.bag.entries.clear();arena.bag.add("raw_meat",3,arena.world_time+259200);arena.survival.hunger=20;arena.survival.sanity=50;arena.medical.roll=infection_roll
	var clock: float=arena.world_time;arena.use_item(0)
	check(arena.bag.count("raw_meat")==2 and arena.survival.hunger==40 and arena.survival.sanity==48,"raw meat consumes one and applies approved nutrition")
	check(rolls==1 and arena.medical.diseases.parasites==clock+172800 and arena.world_time==clock,"actual raw meal rolls once and disease lasts two game days")
	check(not is_instance_valid(arena.ui.active_dialog),"raw meal creates no confirmation or warning popup")
	arena.survival.hunger=100;arena.use_item(0);check(rolls==1 and arena.bag.count("raw_meat")==2,"full hunger neither consumes nor rolls")
	arena.use_item(-1);arena.use_item(999);check(rolls==1,"invalid use never rolls infection")
	arena.survival.hunger=20;arena.world_time+=3600;arena.use_item(0)
	check(rolls==2 and arena.medical.diseases.parasites==arena.world_time+172800 and arena.medical.diseases.size()==1,"repeat infection refreshes max deadline without stacking")
	arena.medical.roll=func():return .15
	arena.medical.diseases.clear();arena.survival.hunger=20;arena.use_item(0)
	check(arena.bag.count("raw_meat")==0 and not arena.medical.diseases.has("parasites"),"fifteen percent boundary fails infection but still consumes meal")
	arena.bag.add("raw_meat",1,arena.world_time-1);arena.medical.roll=infection_roll;arena.use_item(0)
	check(rolls==2 and arena.bag.count("spoiled_food")==1,"expired meat cannot use stale menu to infect or feed")
	arena.bag.entries.clear();arena.bag.add("raw_meat",1);arena.ui.toggle_character();arena.ui.show_item("bag","raw_meat",0)
	check("寄生虫" in text_of(arena.ui.details) and digits.search(text_of(arena.ui.details))==null,"click detail exposes qualitative risk without probability")
	var tip=load("res://expedition/item_tooltip.gd").build(arena.ui,"raw_meat","15%",arena.bag.entries[0]);check(digits.search(text_of(tip))==null and "寄生虫" in text_of(tip),"hover detail also hides injected numeric extras");tip.free();arena.ui.back();paused=false
	arena.medical.infect("parasites",arena.world_time,false);var deadline: float=arena.medical.diseases.parasites
	check("×2" in arena.medical.statuses(arena.world_time).filter(func(s):return s.id=="parasites")[0].text,"active disease retains numeric effect description")
	arena.medical.resolve(deadline-1);check(arena.medical.diseases.has("parasites"),"parasites remain before48 hours");arena.medical.resolve(deadline);check(not arena.medical.diseases.has("parasites"),"parasites expire exactly at48 hours")
	var kitchen_id:=make("basic_kitchen",Vector2(600,1200));var kitchen=arena.homestead.kitchens[kitchen_id]
	fixture(kitchen,"FOOD-012");arena.bag.add("animal_fat",1);kitchen.fuel_left=0;kitchen.fuel_id=""
	check(kitchen.load_fuel("animal_fat") and kitchen.fuel_left==25 and kitchen.fuel_id=="animal_fat" and arena.bag.count("animal_fat")==0,"manual fat loading gives25 heat")
	check(not kitchen.load_fuel() and kitchen.fuel_left==25,"cannot overwrite loaded fat with charcoal")
	check(kitchen.unload_fuel() and arena.bag.count("animal_fat")==1 and kitchen.fuel_left==0,"unused fat unloads original item")
	check(kitchen.load_fuel("animal_fat") and kitchen.approve(),"fat starts normal kitchen work")
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.order.state=="done" and is_equal_approx(kitchen.fuel_left,22) and arena.bag.count("roast_meat")==1,"recipe still burns three heat from fat")
	check(not kitchen.unload_fuel() and kitchen.fuel_left==22 and arena.bag.count("animal_fat")==0,"partial fat cannot become full item")
	check(not kitchen.load_fuel("iron") and kitchen.fuel_left==22,"invalid fuel leaves state untouched")
	fixture(kitchen,"FOOD-012");arena.survival.hunger=30;kitchen.fuel_left=1;kitchen.fuel_id="animal_fat";kitchen.approve()
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.order.state=="working" and is_zero_approx(kitchen.fuel_left) and is_equal_approx(kitchen.order.progress,1.0/3),"last heat pauses recipe at exact affordable fraction")
	arena.bag.add("animal_fat",1);check(kitchen.load_fuel("animal_fat"),"exhausted fat can be explicitly refilled")
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.order.state=="done" and is_equal_approx(kitchen.fuel_left,23) and arena.bag.count("roast_meat")==1,"resume only burns remaining two heat and produces once")
	kitchen.fuel_left=0;kitchen.fuel_id="";arena.bag.add("animal_fat",1)
	check(not kitchen.load_fuel() and arena.bag.count("animal_fat")==1,"charcoal selection never auto burns available fat")
	kitchen.load_fuel("animal_fat");while arena.bag.add("paper",1)==0:pass
	check(not kitchen.unload_fuel() and kitchen.fuel_left==25,"full backpack leaves untouched fuel in device atomically")
	var still_id:=make("distiller",Vector2(744,1200));var still=arena.homestead.facilities[still_id];fixture(still,"FUEL-001")
	# Use the actual unique distillation recipe, independent of its display ordering.
	clean(still.RECIPES[0].id);arena.bag.add("animal_fat",1)
	check(still.load_fuel("animal_fat") and still.approve(),"distiller accepts manually selected fat")
	still.order.advance(15,arena.survival,arena.advance_calendar)
	check(still.order.state=="done" and is_equal_approx(still.fuel_left,22) and arena.bag.count("alcohol")==1,"fat distillation preserves original recipe and heat charge")
	# Existing maintenance returns only untouched fuel, preserving the source type.
	still.fuel_left=25;still.fuel_id="animal_fat";var returns: Array=arena.maintenance.refund_records(still_id)
	check(returns.filter(func(r):return r.id=="animal_fat" and r.quantity==1).size()==1,"demolition returns unused original fat once")
	still.fuel_left=22;returns=arena.maintenance.refund_records(still_id)
	check(returns.filter(func(r):return r.id=="animal_fat").is_empty(),"demolition does not refund partly consumed fat")
	check(not arena.persistence_enabled,"test saves stay off")
	arena.free();paused=false;print("RAW FUEL: ",checks," checks; failed=",failed);quit(1 if failed else 0)
