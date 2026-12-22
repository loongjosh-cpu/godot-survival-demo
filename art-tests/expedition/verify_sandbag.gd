extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();var raid=arena.raids;var home=arena.home_site
	var spec: Dictionary=arena.construction.spec("sandbag")
	check(spec.inputs.size()==2 and spec.inputs.cloth==2 and spec.inputs.wood==1 and spec.minutes==10 and spec.energy==2,"sandbag reads approved BUILD-052 costs")
	check(spec.footprint.size()==2 and spec.footprint[0]==1 and spec.footprint[1]==1,"sandbag footprint is one tile")
	raid.gate_open=true;raid.apply_gate();arena.player.position=Vector2(876,1536)
	check(arena.construction.placement_issue(spec,Vector2(864,1488))=="","sandbag may deploy outside gate")
	check(arena.construction.placement_issue(spec,Vector2(864,1752))!="","sandbag cannot extend into spawn buffer")
	var id:=make("sandbag",Vector2(864,1488));var station: Dictionary=home.stations[id]
	check(not station.get("build_site",false) and station.kind=="sandbag","real construction produces passive sandbag without production panel")
	check(station.health==400 and station.max_health==400,"sandbag registers four hundred durability")
	check(not arena.power.loads.has("load_"+id) and not raid.turrets.has(id),"sandbag neither consumes power nor shoots")
	var internal: int=arena.home_durability.ledger.internal_count()
	check(arena.home_durability.category(id,station)=="sandbag" and internal==3,"sandbag does not count toward internal survival assets")
	check(not raid.line_clear(Vector2(876,1550),Vector2(876,1460),0),"sandbag participates in existing solid obstacle geometry")
	var nav=raid.navigation_for(0)
	check(nav.is_point_solid(Vector2i(36,62)),"sandbag blocks actual navigation cell")
	raid.gate_open=false;raid.apply_gate();arena.set_phase("field");start_first()
	var actor=raid.actors[0];actor.position=Vector2(876,1524);actor.search_time=0
	for other in raid.actors:
		if other!=actor:other.health=0
	var target: Dictionary=raid.target_for(actor,0)
	check(target.get("id","")==id,"enemy attacks sandbag blocking route to gate")
	var health: float=station.health
	for i in range(100):actor.simulate(0.02)
	check(station.health<health,"actual enemy attack animation pipeline damages sandbag")
	arena.set_phase("home");arena.player.position=Vector2(900,1524);actor.search_time=0
	check(raid.target_for(actor,0).get("id","")=="player","visible nearby player preempts sandbag")
	arena.home_durability.hit(id,999)
	check(station.destroyed and station.no_collision and not station.sprite.visible,"destroyed sandbag removes visible body and collision")
	check(not raid.navigation_for(0).is_point_solid(Vector2i(36,62)),"destruction invalidates navigation and restores passage")
	check(arena.home_durability.ledger.internal_count()==internal and arena.phase!="ended","losing sandbag cannot end surviving home")
	for other in raid.actors:other.health=0
	arena.advance_calendar(31*36)
	for other in raid.actors:other.health=0
	arena.advance_calendar(1)
	check(arena.home_durability.last_report.after.facilities[id].health==0,"battle report includes sandbag destruction")
	arena.free();paused=false;await process_frame
	await setup();raid=arena.raids;raid.gate_open=true;raid.apply_gate()
	id=make("sandbag",Vector2(864,1488));station=arena.home_site.stations[id]
	arena.home_durability.begin_battle();arena.home_durability.hit(id,150);arena.home_durability.finish_battle(true,0,1)
	arena.bag.entries.clear();arena.bag.add("repair_kit",1);near(id)
	check(arena.repairs.begin(id),"damaged sandbag accepts existing repair kit")
	arena.repairs.advance_job(id,5)
	check(station.health==350 and arena.bag.count("repair_kit")==0,"one kit repairs fixed hundred durability without consuming construction materials")
	arena.free();paused=false;await process_frame;print("SANDBAG: ",checks," checks; failed=",failed);quit(1 if failed else 0)
