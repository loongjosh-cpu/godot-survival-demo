extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	check(arena.world_time==28800 and arena.raids.schedule.stage=="peace" and not arena.defending(),"normal entry remains day one with future automatic raids")
	check(arena.raids.turrets.is_empty() and arena.power.devices.is_empty(),"normal entry does not inherit defensive test turret or battery")
	arena.free();paused=false;await process_frame
	arena=load("res://expedition/raid_test.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	check(arena.world_time==arena.raids.Schedule.FIRST-600 and arena.raids.schedule.stage=="lockdown","dedicated test scene starts ten game minutes before first attack")
	check(arena.raids.turrets.size()==1 and arena.home_site.stations.test_defense_turret.foot==Rect2(arena.home_site.GATE_RECT.end+Vector2(0,48),Vector2(48,48)),"test scene starts with exactly one real exterior turret")
	check(arena.power.devices.has("test_defense_battery") and arena.power.capacity()==2000 and arena.power.charge==2000,"test battery provides finite precharged two-thousand Wh power")
	var turret: Rect2=arena.home_site.stations.test_defense_turret.foot;var overlaps:=false
	for rect in arena.home_site.structure(0):overlaps=overlaps or turret.intersects(rect)
	check(not overlaps and not turret.intersects(arena.home_site.stations.gate.foot),"test turret does not intersect gate or perimeter structure")
	var fresh:=true;var found:=false
	for station in arena.home_site.stations.values():
		if not station.has("grid"):continue
		for item in station.grid.entries:
			if item.has("expires_at"):found=true;fresh=fresh and item.expires_at>arena.world_time
	check(arena.bag.count("can")==1 and found and fresh,"time-jump fixture rebases perishable food and keeps initial can")
	arena.world_time=arena.raids.Schedule.FIRST-0.05;arena._physics_process(0.02)
	check(arena.defending() and arena.raids.actors.size()==2,"actual home physics loop crosses 18:00 and starts enemies automatically")
	var elapsed: float=arena.raids.schedule.elapsed;var hp: float=arena.home_site.stations.gate.health
	arena.home_durability.begin_battle()
	check(arena.raids.schedule.elapsed==elapsed and arena.home_site.stations.gate.health==hp,"repeated ledger entry does not reset live encounter")
	var health:=0.0
	for actor in arena.raids.actors:health+=actor.health
	var consumed: float=arena.power.consumed
	for i in range(90):
		arena.advance_calendar(36)
		var hurt:=false
		for actor in arena.raids.actors: hurt=hurt or actor.health<actor.max_health
		if hurt:break
	var remaining:=0.0
	for actor in arena.raids.actors:remaining+=actor.health
	check(remaining<health and arena.power.consumed>consumed,"preplaced turret actually damages attacking zombies and consumes power")
	arena.free();paused=false;await process_frame;print("RAID ENTRY: ",checks," checks; failed=",failed);quit(1 if failed else 0)
