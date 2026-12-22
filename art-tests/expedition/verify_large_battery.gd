extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var power=arena.power; var spec: Dictionary=arena.construction.spec("large_battery")
	check(spec.inputs.size()==3 and int(spec.inputs.plastic)==3 and int(spec.inputs.wire)==2 and int(spec.inputs.power_module)==2 and int(spec.minutes)==60 and int(spec.energy)==8,"large battery uses the authoritative BUILD-041 costs")
	var small:=make("small_battery",Vector2(600,1080)); var large:=make("large_battery",Vector2(744,1080))
	check(arena.home_site.stations[large].foot.size==Vector2(48,48),"large battery uses four grid cells")
	check(power.capacity()==10000 and power.charge==0,"small and large capacities add without free stored electricity")
	check(arena.home_site.stations[large].build_spec.art!=arena.home_site.stations[small].build_spec.art,"battery tiers have distinct actual art resources")
	power.charge=4321; power.toggle(large)
	check(power.capacity()==10000 and power.charge==4321,"battery cannot toggle capacity off or recreate charge")
	var generator:=make("small_generator",Vector2(888,1080)); near(generator); arena.bag.entries.clear(); assert(arena.bag.add("charcoal",6)==0)
	check(power.charge==4321,"new idle generator construction preserves stored charge")
	power.charge=0; power.produced=0; power.spilled=0; power.toggle(generator)
	for i in range(5):
		assert(power.load_fuel(generator)); power.advance(20*3600,22*3600,func(_a,_b): pass)
	check(is_equal_approx(power.charge,10000) and is_equal_approx(power.produced,10000) and power.spilled==0,"five real charcoal units fill combined ten-thousand-Wh storage")
	assert(power.load_fuel(generator)); power.advance(20*3600,21*3600,func(_a,_b): pass)
	check(power.charge==10000 and is_equal_approx(power.spilled,1000),"full mixed storage clamps charge and records excess generation")
	power.toggle(generator); var planter:=make("small_planter",Vector2(1032,1080)); power.mount(planter); power.charge=150
	var supplied: Array=[0.0]; power.advance(20*3600,23*3600,func(a,b):
		if power.lamps[planter].powered: supplied[0]+=(b-a)/3600)
	check(is_equal_approx(supplied[0],1.5) and power.charge==0 and not power.lamps[planter].powered,"combined storage feeds the real lamp then stops at charge exhaustion")
	near(large); power.open(large); check(paused,"large battery opens paused power management")
	var row=arena.ui.panel.get_node("PowerDeviceList").get_child(0).get_node("PowerRow_"+large)
	check(row.get_child(1).text.contains("8000") and row.get_node_or_null("Toggle")==null,"large battery page shows capacity without misleading switch")
	check(not arena.persistence_enabled,"large battery leaves gameplay saves disabled")
	print("LARGE BATTERY CHECKS PASSED: ",checks); arena.free(); paused=false; quit(1 if failed else 0)
