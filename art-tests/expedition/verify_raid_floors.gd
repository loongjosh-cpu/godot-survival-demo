extends "res://expedition/verify_advanced_batch.gd"
const Schedule=preload("res://systems/raid_schedule.gd")
func fixture(home_upper: bool):
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	for actor in arena.zombies:actor.set_physics_process(false)
	arena.world_time=Schedule.FIRST;restore_body()
	if home_upper:arena.home_site.change_level(1,Vector2(1104,876))
	else:arena.set_phase("field")
	arena.raids.schedule.stage="lockdown";arena.raids.sync(arena.world_time)
func snapshot() -> Array:
	var result: Array=[]
	for actor in arena.raids.actors:result.append([actor.position,actor.raid_floor,actor.health,actor.timer])
	result.append(arena.home_site.stations.gate.health);return result
func verify():
	await fixture(true);arena.advance_calendar(10*36);var onscreen: Array=snapshot();arena.free();paused=false;await process_frame
	await fixture(false);arena.advance_calendar(10*36);var offline: Array=snapshot()
	check(onscreen==offline,"same simulation produces identical gate damage and actor state when upstairs or away")
	arena.free();paused=false;await process_frame
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	arena.home_site.level=1;arena.home_site.refresh();var box:=make("wood_box",Vector2(600,408));arena.set_phase("field")
	arena.world_time=Schedule.FIRST;arena.raids.schedule.stage="lockdown";arena.raids.sync(arena.world_time);var raid=arena.raids
	for id in ["bed","storage","workbench"]:raid.hit_facility(id,10000)
	raid.hit_facility("gate",250)
	for actor in raid.actors:actor.position=Vector2(1000,880);actor.search_time=0
	arena.advance_calendar(10*36)
	var upper:=false
	for actor in raid.actors:
		if actor.raid_floor==1:upper=true
	check(upper,"enemies use existing stair entrances to reach upper-floor assets")
	var elapsed: float=raid.schedule.elapsed;arena.set_phase("home");arena.home_site.change_level(1,Vector2(1104,876))
	check(raid.schedule.elapsed==elapsed,"returning upstairs does not restart raid")
	var showing:=false
	for actor in raid.actors:
		if actor.raid_floor==1 and actor.visible:showing=true
	check(showing,"upper-floor raid actors become visible on matching level")
	arena.player.position=Vector2(1200,900);arena.advance_calendar(40*36)
	check(arena.home_site.stations[box].get("destroyed",false),"enemies actually navigate upper balcony entrance and destroy upper storage")
	arena.free();paused=false;await process_frame;print("RAID FLOORS: ",checks," checks; failed=",failed);quit(1 if failed else 0)
