extends "res://expedition/verify_home_raid.gd"
func obstacle(id: String,rect: Rect2):
	var home=arena.home_site;var spec: Dictionary=arena.construction.spec("sandbag")
	home.current_root=home.levels[0];home.add_station(id,"测试沙包",Vector2(rect.get_center().x,rect.end.y),rect,spec.art,Vector2(26,28),0)
	home.stations[id].kind="sandbag";home.stations[id].build_spec=spec
	home.add_body(rect,0);home.stations[id].body=home.bodies.back();arena.home_durability.sync();home.refresh()
func verify():
	await setup();var raid=arena.raids
	var old_nav=raid.navigation_for(0);obstacle("screen",Rect2(792,1440,168,48))
	check(raid.navigation_for(0)!=old_nav,"adding solid facility invalidates existing raid navigation")
	arena.set_phase("field");start_first();var actor=raid.actors[0];actor.position=Vector2(876,1632);raid.actors[1].health=0
	check(raid.facility_target(actor,"gate").is_empty(),"fixture blocks every reachable gate attack position")
	var target: Dictionary=raid.target_for(actor,0)
	check(target.get("id","")=="screen" and target.has("approach"),"unreachable gate selects accessible blocking barricade instead of empty target")
	for i in range(240):actor.simulate(1.0/30)
	check(arena.home_site.stations.screen.health<400,"enemy actually approaches and attacks blocking barricade")
	raid.hit_facility("screen",999)
	check(not raid.target_for(actor,0).is_empty(),"destroyed blocker immediately releases next siege target")
	var hp: float=arena.home_site.stations.gate.health
	for i in range(240):actor.simulate(1.0/30)
	check(arena.home_site.stations.gate.health<hp,"enemy continues through cleared obstacle and attacks gate")
	arena.free();paused=false;await process_frame
	await setup();raid=arena.raids;raid.gate_open=true;raid.apply_gate()
	var id:=make("wood_box",Vector2(840,1104));start_first();arena.set_phase("field");actor=raid.actors[0];raid.actors[1].health=0
	actor.position=Vector2(900,1080);actor.facility_goal={"id":"workbench","floor":0,"approach":Vector2(1032,540),"point":Vector2(1032,512)}
	obstacle("enclosure",Rect2(984,480,144,96))
	var next: Dictionary=raid.target_for(actor,0)
	check(next.get("id","")!="workbench","stale cached attack position inside new obstruction is discarded")
	check(not next.is_empty(),"blocked cached objective resolves to another reachable facility")
	arena.set_phase("home");arena.player.position=actor.position+Vector2(25,0);actor.search_time=0
	check(raid.target_for(actor,0).get("id","")=="player","fresh visible player still preempts every siege recovery")
	arena.free();paused=false;await process_frame
	await setup();raid=arena.raids;obstacle("corner",Rect2(840,1554,24,24));arena.set_phase("field");start_first();actor=raid.actors[0];raid.actors[1].health=0;actor.position=Vector2(800,1550)
	check(raid.line_clear(actor.position,Vector2(950,1550),0) and not raid.movement_clear(actor.position,Vector2(950,1550),0),"corner fixture distinguishes vision ray from physical body clearance")
	var safe:=true
	for i in range(240):
		raid.move_actor(actor,Vector2(950,1550),1.0/30)
		if arena.home_site.stations.corner.foot.grow(7).has_point(actor.position):safe=false
	check(safe and actor.position.distance_to(Vector2(950,1550))<3,"enemy actually rounds corner without clipping or oscillating forever")
	actor.position=Vector2(876,1510);raid.actors[1].health=60;raid.actors[1].position=Vector2(900,1510)
	actor.simulate(.01);raid.actors[1].simulate(.01)
	check(actor.reserved_approach.is_finite() and raid.actors[1].reserved_approach.is_finite() and actor.reserved_approach.distance_to(raid.actors[1].reserved_approach)>=14,"gate attackers reserve separate approach positions")
	arena.free();paused=false;await process_frame;print("RAID OBSTACLES: ",checks," checks; failed=",failed);quit(1 if failed else 0)
