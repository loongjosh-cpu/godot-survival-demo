extends SceneTree
class GrowthWeather:
	extends "res://systems/home_weather.gd"
	func temperature(_time: float) -> float:return 18.0
	func scene_temperature(_time: float,_floor: int,_indoor: bool) -> float:return 18.0
var arena
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(ok: bool,title: String):
	if ok: checks+=1; print("PASS: ",title)
	else: failed=true; printerr("FAIL: ",title)
func restore_body():
	arena.health=100; arena.survival.hunger=100; arena.survival.water=100; arena.survival.energy=100; arena.survival.sanity=50; arena.survival.food_left=0
func near(id: String):
	var foot: Rect2=arena.home_site.stations[id].foot;arena.player.velocity=Vector2.ZERO
	for point in [Vector2(foot.get_center().x,foot.end.y+24),Vector2(foot.end.x+24,foot.get_center().y),Vector2(foot.position.x-24,foot.get_center().y),Vector2(foot.get_center().x,foot.position.y-24)]:
		arena.player.position=point
		if arena.home_site.accessible(id):return
func make(id: String,point: Vector2) -> String:
	restore_body(); arena.bag.entries.clear()
	arena.player.position=arena.home_site.ARRIVAL if arena.home_site.level==0 else Vector2(888,710)
	for item in arena.construction.spec(id).inputs: assert(arena.bag.add(item,arena.construction.spec(id).inputs[item])==0)
	assert(arena.construction.begin(id,point)); var key: String=arena.construction.projects.keys()[0]; near(key); arena.construction.advance_project(key,15); return key
func advance(seconds: float):
	restore_body(); arena.advance_calendar(seconds)
func key(pressed: bool):
	var event:=InputEventKey.new(); event.physical_keycode=KEY_E; event.pressed=pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func click(point: Vector2):
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.position=root.get_final_transform()*point; event.global_position=event.position; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); arena.weather=GrowthWeather.new(); arena.weather.force("clear",false); await process_frame
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
	var power=arena.power
	check(power.devices.is_empty() and power.capacity()==0 and power.charge==0,"normal entry grants no free generators, batteries or stored electricity")
	var solar:=make("small_solar",Vector2(600,1080)); var battery:=make("small_battery",Vector2(720,1080))
	check(power.devices.has(solar) and power.capacity()==2000 and power.charge==0,"real construction registers solar and empty two-thousand-Wh battery")
	check(power.supply(12*3600)==100 and power.supply(20*3600)==0,"outdoor small solar provides one hundred watts only during daylight")
	power.sunny=false; check(power.supply(12*3600)==0,"rain/cloud interface suppresses solar without inventing weather schedules"); power.sunny=true
	power.produced=0; arena.world_time=17*3600; advance(2*3600)
	check(is_equal_approx(power.charge,100) and is_equal_approx(power.produced,100),"large time step splits at sunset and charges for only one daylight hour")
	var before: float=power.charge; near(battery); arena.home_site.interact(battery); await process_frame
	check(paused and arena.ui.page=="power" and arena.ui.panel.has_node("PowerDeviceList"),"battery opens actual paused home electricity page")
	var toggle=arena.ui.panel.get_node("PowerDeviceList").get_child(0).get_node("PowerRow_"+solar).get_node("Toggle")
	await click(toggle.get_global_rect().get_center()); check(not power.devices[solar].enabled,"native electricity-page toggle changes actual solar state without advancing calendar"); power.toggle(solar)
	arena._physics_process(60); check(power.charge==before,"opening power menu freezes world charging rather than producing during pause")
	arena.ui.back(); power.toggle(solar); arena.world_time=12*3600; advance(3600)
	check(power.charge==before,"disabled solar never generates power"); power.toggle(solar)
	var indoor:=make("small_solar",Vector2(720,720))
	check(power.supply(12*3600)==100,"indoor solar receives no full daylight and does not generate")
	arena.home_site.change_level(1,Vector2(888,710)); var balcony:=make("small_solar",Vector2(600,480))
	check(power.supply(12*3600)==200,"balcony solar contributes across floors to the same home grid")
	arena.home_site.change_level(0,Vector2(888,1080)); var planter:=make("large_planter",Vector2(864,1080)); near(planter)
	arena.bag.entries.clear(); check(not power.start_lamp(planter) and not arena.homestead.jobs.has(arena.homestead.job_key(planter,-1)),"missing lamp materials do not start an installation")
	arena.homestead.open(planter); check(arena.ui.panel.get_node("GrowLampAction").disabled,"planter page greys out missing-material installation and explains requirements"); arena.ui.back()
	for item in power.LAMP.data.inputs: arena.bag.add(item,power.LAMP.data.inputs[item])
	arena.survival.energy=0; arena.homestead.open(planter); check(arena.ui.panel.get_node("GrowLampAction").disabled,"planter page also blocks installation at zero energy with a recovery hint"); arena.ui.back()
	restore_body(); var lamp_expected_energy: float=arena.survival.energy-3*arena.survival.energy_cost_scale(); arena.homestead.open(planter); check(power.start_lamp(planter) and not paused,"install confirmation reserves real exported materials and closes paused page")
	var key: String=arena.homestead.job_key(planter,-1); var start: float=arena.world_time
	await key(true); check(arena.homestead.advance_work(5)>0,"real held E advances installation through normal home work routing"); await key(false)
	check(is_equal_approx(arena.world_time-start,600) and not power.lamps.has(planter),"half installation spends ten game minutes but creates no early lamp")
	check(arena.homestead.validate_action(planter,0,"sow")!="","lamp installation excludes conflicting crop work on the same facility")
	arena.homestead.open(planter); before=arena.world_time; arena.homestead.advance_work(30)
	check(arena.world_time==before,"installation does not progress while its management page is paused"); arena.ui.back()
	arena.homestead.advance_job(key,5)
	check(power.lamps.has(planter) and not arena.homestead.jobs.has(key) and is_equal_approx(arena.survival.energy,lamp_expected_energy),"completed installation applies current modifiers to base3 energy and mounts one lamp for entire planter")
	check(not power.start_lamp(planter),"installed lamp cannot be duplicated on the same host")
	check(not power.lamps[planter].enabled,"new installation defaults off")
	power.toggle(planter)
	var station: Dictionary=arena.home_site.stations[planter]
	for plant in station.plants: plant.sow(arena.homestead.crop("potato")); plant.water_until=40*3600
	arena.world_time=18*3600; power.charge=150; power.produced=0; power.consumed=0; advance(3*3600)
	check(is_equal_approx(power.charge,0) and is_equal_approx(power.consumed,150),"night demand stops exactly when one hundred fifty Wh is exhausted")
	check(is_equal_approx(station.plants[0].growth,1.5) and is_equal_approx(station.plants[1].growth,1.5),"one mounted lamp gives both slots only actual one-and-half powered growth hours")
	check(not power.lamps[planter].powered and arena.homestead.climate(station,arena.world_time).light_level==0,"battery exhaustion restores natural darkness and preserves crop progress")
	power.charge=100; power.toggle(planter); advance(3600)
	check(power.charge==100 and is_equal_approx(station.plants[0].growth,1.5),"manually disabled night lamp costs no energy and grants no growth"); power.toggle(planter)
	arena.world_time=5*3600; power.charge=200; advance(2*3600)
	check(is_equal_approx(power.charge,200) and is_equal_approx(station.plants[0].growth,3.5),"manual lamp stays on through sunrise while solar joins the grid; charge=%s growth=%s climate=%s" % [power.charge,station.plants[0].growth,arena.homestead.climate(station,arena.world_time)])
	power.charge=1990; arena.world_time=12*3600; var old_spill: float=power.spilled; advance(3600)
	check(is_equal_approx(power.charge,2000) and is_equal_approx(power.spilled-old_spill,90),"full battery caps energy and accounts for discarded surplus without hidden storage")
	var second:=make("small_planter",Vector2(1008,1080)); near(second)
	for item in power.LAMP.data.inputs: arena.bag.add(item,power.LAMP.data.inputs[item])
	assert(power.start_lamp(second)); var second_key: String=arena.homestead.job_key(second,-1); arena.homestead.advance_job(second_key,5); var spent: float=arena.survival.energy
	arena.homestead.cancel_action(second_key)
	check(not power.lamps.has(second) and not arena.homestead.jobs.has(second_key) and arena.bag.count("glass")==1 and arena.bag.count("wire")==1 and arena.bag.count("plastic")==1 and arena.survival.energy==spent,"cancelled half installation refunds real inputs once without restoring used labor")
	check(power.start_lamp(second),"cancelled installation can restart from returned materials")
	arena.homestead.advance_job(second_key,10);power.toggle(second);power.charge=0
	power.lamps[planter].priority=1; power.lamps[second].priority=3; power.allocate(100,false)
	check(power.lamps[second].powered and not power.lamps[planter].powered,"allocation helper serves high-priority lamp first under one-lamp power budget")
	power.lamps[planter].priority=2; power.lamps[second].priority=2; power.allocate(100,false)
	check(power.lamps[planter].powered and not power.lamps[second].powered,"equal priority uses installation order deterministically")
	power.toggle(planter);power.toggle(second)
	arena.set_phase("field"); arena.world_time=12*3600; power.charge=0; advance(3600)
	check(is_equal_approx(power.charge,200),"home solar continues advancing on shared calendar while player explores school")
	check(not arena.persistence_enabled,"power integration does not enable gameplay saves")
	arena.free(); paused=false; print("HOME POWER CHECKS PASSED: ",checks); quit(1 if failed else 0)
