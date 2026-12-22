extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();start_first();var raid=arena.raids
	for actor in raid.actors:actor.health=0
	arena.player.position=arena.home_site.GATE_POINT-Vector2(0,44);raid.begin_gate();arena.advance_calendar(1.4*36)
	check(not raid.gate_open,"player opening respects unfinished 1.5 second action")
	arena.advance_calendar(0.1*36);check(raid.gate_open and arena.home_site.stations.gate.get("no_collision",false),"1.5 second open updates geometry and body")
	arena.player.position=arena.home_site.GATE_RECT.get_center();raid.begin_gate();arena.advance_calendar(1.5*36)
	check(not raid.gate_open and not arena.home_site.stations.gate.get("no_collision",false) and not arena.home_site.stations.gate.foot.grow(7).has_point(arena.player.position),"closing pushes player safely to original side instead of clipping")
	arena.player.position=arena.home_site.GATE_POINT-Vector2(0,44);raid.begin_gate();arena.player.position+=Vector2(2,0);arena.advance_calendar(1)
	check(raid.gate_action<0 and not raid.gate_open,"moving interrupts gate operation")
	arena.player.position=arena.home_site.GATE_POINT-Vector2(0,44);raid.begin_gate();arena.receive_zombie_hit(15,"normal");arena.advance_calendar(0.36)
	check(raid.gate_action<0 and not raid.gate_open,"receiving damage interrupts gate action without opening")
	var enemy=raid.actors[0];enemy.health=60;raid.refresh();enemy.position=Vector2(876,1164);arena.player.position=Vector2(876,1190);enemy.search_time=0
	var hp: float=enemy.health;arena.hit_stun=0;arena.attack_time=-1;arena.facing=Vector2.UP;arena.request_attack()
	for i in range(20):arena._update_attack(0.02)
	check(enemy.health<hp,"normal player weapon really damages home raid enemy")
	arena.attack_time=-1;arena.hit_stun=0;arena.health=100;enemy.health=60;enemy.position=Vector2(876,1176);enemy.state="chase";enemy.search_time=0;enemy.target_id=""
	arena.advance_calendar(1.2*36)
	check(arena.health<100,"raid enemy really attacks player with existing injury pipeline")
	var elapsed: float=raid.schedule.elapsed;var count: int=raid.actors.size();var gate_hp: float=arena.home_site.stations.gate.health
	arena.set_phase("field");arena.set_phase("home")
	check(raid.schedule.elapsed==elapsed and raid.actors.size()==count and arena.home_site.stations.gate.health==gate_hp,"away and return preserves exact ongoing encounter")
	arena.free();paused=false;await process_frame
	await setup();start_first();raid=arena.raids;arena.set_phase("field")
	# Isolate timeout rule from navigation/damage using dead actors and an incomplete batch flag.
	for enemy2 in raid.actors:enemy2.health=0
	raid.schedule.elapsed=359.99;raid.schedule.entered=raid.schedule.plan.size();raid.actors[0].health=60;raid.actors[0].position=Vector2(1600,1400)
	var health_before: float=arena.home_site.stations.storage.health;arena.advance_calendar(1)
	check(raid.last_result.get("outcome","")=="held" and raid.actors.is_empty() and arena.home_site.stations.storage.health==health_before,"timeout withdraws survivors without invented extra losses")
	arena.free();paused=false;await process_frame
	print("RAID INTERACTION: ",checks," checks; failed=",failed);quit(1 if failed else 0)


