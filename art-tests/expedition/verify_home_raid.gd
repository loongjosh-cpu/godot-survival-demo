extends "res://expedition/verify_home_power.gd"
const Schedule=preload("res://systems/raid_schedule.gd")
func setup():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame;arena.weather.force("clear",false);restore_body()
func start_first():
	arena.raids.schedule.stage="lockdown";arena.world_time=Schedule.FIRST;arena.merchant.sync(arena.world_time);arena.raids.sync(arena.world_time)
func verify():
	await setup();var raid=arena.raids
	arena.world_time=Schedule.FIRST-Schedule.WARNING_LEAD-60
	var spent: float=arena.advance_calendar(600,false,3,true)
	check(spent==60 and raid.schedule.stage=="warning" and raid.blocked_work,"real accelerated clock stops at warning rather than crossing it")
	check(arena.advance_calendar(600,false,3,true)==0,"held work cannot bypass acknowledged warning")
	raid.blocked_work=false;arena.world_time=Schedule.FIRST-Schedule.LOCKDOWN_LEAD-1;arena.advance_calendar(1)
	check(raid.schedule.stage=="lockdown" and raid.departure_blocked(),"real calendar triggers day six 05:45 blockade")
	arena.player.position=arena.home_site.ARRIVAL;var energy: float=arena.survival.energy;var clock: float=arena.world_time;arena.deploy()
	check(arena.phase=="home" and arena.world_time==clock and arena.survival.energy==energy,"blocked departure spends no time or resources")
	start_first();check(arena.defending() and raid.actors.size()==2 and raid.schedule.entered==1,"18:00 starts real first two enemies")
	check(raid.actors[0].kind=="normal" and raid.actors[0].search_time==0,"first enemies use approved stats and no false player memory")
	check(arena.zombies.size()==arena.enemy_floors.size(),"school and home enemy metadata stay aligned")
	paused=true;var pos: Vector2=raid.actors[0].position;raid.advance(36)
	check(raid.actors[0].position==pos and raid.schedule.elapsed==0,"pause freezes both enemy simulation and batches")
	paused=false
	for actor in raid.actors:actor.receive_hit(999,Vector2.ZERO,0)
	arena.advance_calendar(29*36)
	check(raid.schedule.stage=="battle" and raid.actors.size()==2,"clearing first batch does not end encounter")
	arena.advance_calendar(36)
	check(raid.actors.size()==4 and raid.schedule.entered==2,"second batch arrives at thirty real seconds exactly")
	for actor in raid.actors:actor.receive_hit(999,Vector2.ZERO,0)
	arena.advance_calendar(1)
	check(not arena.defending() and raid.last_result.outcome=="cleared" and raid.actors.is_empty(),"all actual enemies cleared produces settlement and cleanup")
	check(arena.zombies.size()==arena.enemy_floors.size() and raid.schedule.index==1,"cleanup preserves school arrays and advances raid index once")
	arena.free();paused=false;await process_frame
	await setup();arena.world_time=Schedule.FIRST-Schedule.WARNING_LEAD-100;arena.player.position=Vector2(600,576);arena.survival.energy=50;arena.begin_sleep();arena.sleep_progress=3500;arena.sleep_energy_pending=20.0*3500/3600 # Seed the same already-slept interval in both progress and deferred recovery.
	arena.update_sleep(100.0/720.0)
	check(not arena.sleeping and arena.sleep_progress==0,"warning interrupts sleep and discards only partial hour")
	check(is_equal_approx(arena.survival.energy,70),"whole sleep hour completed exactly at warning still restores energy")
	arena.free();paused=false;await process_frame
	await setup();raid=arena.raids;arena.set_phase("field");start_first()
	arena.advance_calendar(90*36)
	check(arena.home_site.stations.gate.health==0 and raid.gate_open,"actual offscreen enemies break only the yard gate")
	check(not arena.home_site.gate_visual.visible,"broken gate artwork disappears")
	var broken:=0
	for id in ["bed","storage","workbench"]:
		if arena.home_site.stations[id].get("destroyed",false):broken+=1
	check(broken>0,"enemies navigate through house entrance and damage actual internal assets")
	# Finite test racks add real durable facilities; do not assume the old three-asset clear time.
	for step in range(30):
		if arena.phase=="ended":break
		arena.advance_calendar(30*36)
	check(arena.phase=="ended" and arena.home_durability.ledger.internal_count()==0,"offscreen destruction ends run without waiting for return")
	check(not arena.persistence_enabled,"automatic raids preserve test save policy")
	arena.free();paused=false;await process_frame;print("AUTOMATIC RAID: ",checks," checks; failed=",failed);quit(1 if failed else 0)
