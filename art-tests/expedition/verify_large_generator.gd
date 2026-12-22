extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var power=arena.power; var home=arena.home_site
	var spec: Dictionary=arena.construction.spec("large_generator")
	check(spec.recipe=="BUILD-037" and spec.inputs.size()==3 and spec.inputs.sheet==3 and spec.inputs.wire==2 and spec.inputs.mechanical_module==1 and spec.minutes==75 and spec.energy==10,"large generator cost and labor come from sole recipe table")
	var large:=make("large_generator",Vector2(600,1080)); var d: Dictionary=power.devices[large]
	check(home.stations[large].foot.size==Vector2(72,72) and d.watts==3000 and d.heat_per_hour==15,"real 3x3 generator registers 3000W and 15 heat/hour")
	check(home.stations[large].size.x>60 and home.stations[large].size.y<=62,"industrial artwork uses own size rather than small generator limit")
	check("40游戏分钟" in load("res://expedition/construction_menu.gd").describe(spec),"construction description derives forty-minute fuel runtime")
	check(not d.enabled and d.fuel_left==0,"new industrial generator is off and empty")
	var battery:=make("large_battery",Vector2(768,1080)); near(large); arena.bag.entries.clear(); arena.bag.add("charcoal",3)
	check(power.load_fuel(large) and d.fuel_left==10 and arena.bag.count("charcoal")==2,"shared generator loader consumes exactly one charcoal")
	check(power.unload_fuel(large) and arena.bag.count("charcoal")==3,"unused fuel can return without duplication")
	assert(power.load_fuel(large)); power.toggle(large); power.charge=0; power.produced=0
	arena.world_time=20*3600; advance(1200)
	check(is_equal_approx(d.fuel_left,5) and is_equal_approx(power.charge,1000),"twenty game minutes burns five heat and yields 1000Wh")
	check(not power.unload_fuel(large),"partly consumed charcoal cannot be returned whole")
	advance(7200)
	check(is_zero_approx(d.fuel_left) and is_equal_approx(power.charge,2000) and is_equal_approx(power.produced,2000),"one charcoal powers exactly forty minutes and 2000Wh even across a long interval")
	check(power.supply(arena.world_time)==0,"exhaustion removes 3000W supply")
	near(large); assert(power.load_fuel(large)); power.charge=8000; var spilled: float=power.spilled; advance(2400)
	check(is_zero_approx(d.fuel_left) and is_equal_approx(power.spilled-spilled,2000),"full battery still consumes fuel and records 2000Wh spill")
	var small:=make("small_generator",Vector2(888,1080)); near(large); arena.bag.entries.clear(); arena.bag.add("charcoal",2); assert(power.load_fuel(large)); near(small); assert(power.load_fuel(small)); power.toggle(small)
	check(power.supply(22*3600)==4000,"small and large generators sum into one shared grid")
	power.toggle(large); power.toggle(small)
	var cold:=make("fridge",Vector2(1008,1080)); power.charge=35; arena.world_time=20*3600
	var summary: Dictionary=power.overview(arena.world_time)
	check(summary.served==70 and summary.requested==70 and summary.net==-70 and is_equal_approx(summary.estimate_seconds,1800),"35Wh at 70W shows thirty game minutes at current rate")
	power.charge=0; summary=power.overview(arena.world_time)
	check(summary.unserved==70 and summary.waiting==1 and summary.estimate_seconds<0,"empty grid reports real missing demand and waiting appliance")
	power.toggle("load_"+cold); summary=power.overview(arena.world_time)
	check(summary.requested==0 and summary.waiting==0 and summary.disabled==1,"disabled load is not misreported as missing power")
	near(large); power.toggle(large); power.charge=0; summary=power.overview(arena.world_time)
	check(is_equal_approx(summary.change_seconds,2400),"forecast warns about fuel exhaustion before an impossible full-charge estimate")
	check(summary.net==3000 and is_equal_approx(summary.estimate_seconds,9600),"charging forecast uses actual 8000Wh capacity and current surplus")
	power.open(large); await process_frame
	var column=arena.ui.panel.get_node("PowerDeviceList").get_child(0)
	var correct:=false
	for label in column.find_children("*","Label",true,false):
		if "消耗15/游戏小时" in label.text: correct=true
	check(correct,"industrial fuel row shows fifteen rather than hardcoded five")
	check("余电 3000W" in arena.ui.panel.get_node("PowerFlow").text,"power overview renders current flow")
	var before: float=d.fuel_left; var time: float=arena.world_time; await process_frame; await process_frame
	check(d.fuel_left==before and arena.world_time==time and paused,"management page freezes fuel and calendar")
	check(not arena.persistence_enabled,"development saves remain off")
	print("LARGE GENERATOR: ",checks," checks; failed=",failed); arena.free(); paused=false; quit(1 if failed else 0)
