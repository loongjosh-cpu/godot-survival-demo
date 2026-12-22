extends "res://expedition/verify_home_raid.gd"
func field():
	await setup();arena.set_phase("field");arena.player.position=Vector2(168,240);arena.player.velocity=Vector2.ZERO
	for enemy in arena.zombies:enemy.health=0
func dispose():
	arena.free();paused=false;await process_frame
func verify():
	await field();arena.map_elapsed=100;arena.searching=0;arena.containers[0].progress=float(arena.containers[0].duration)-0.01
	var progress: float=arena.containers[0].progress;var now: float=arena.world_time;var elapsed: float=arena.map_elapsed
	arena.medical.diseases.zombie_infection=now+1
	arena._physics_process(0.1)
	check(arena.phase=="ended" and arena.health==0,"infection deadline ends actual exploration frame")
	check(arena.world_time==now+1 and arena.map_elapsed==elapsed,"terminal frame stops calendar at exact medical deadline and does not advance map afterwards")
	check(arena.containers[0].progress==progress and arena.ui.loot_container==-1 and arena.searching==-1,"same-frame death cannot finish search or reopen loot")
	now=arena.world_time;var energy: float=arena.survival.energy;var count: int=arena.completed_trips
	check(arena.advance_calendar(86400,true,5)==0 and arena.world_time==now and arena.survival.energy==energy,"ended run refuses further shared calendar and costs")
	arena.extract();arena.deploy();arena.begin_search(0)
	check(arena.phase=="ended" and arena.completed_trips==count and arena.world_time==now and arena.ui.loot_container==-1,"ended run cannot extract depart or search")
	await dispose()
	await field();arena.map_elapsed=arena.SEARCH_LIMIT-0.01;arena.searching=0;arena.containers[0].progress=0
	arena._physics_process(0.1)
	check(arena.searching==-1 and arena.containers[0].progress==0,"search cutoff stops ongoing container work without extra progress")
	check(arena.phase=="field" and arena.map_elapsed<arena.MAP_LIMIT,"search cutoff preserves original escape buffer")
	await dispose()
	await field();arena.player.position=arena.exits[0];arena.map_elapsed=arena.MAP_LIMIT-0.01;arena.update_extraction(0)
	check(arena.extraction_eligible,"entering before deadline qualifies for original countdown")
	arena.map_elapsed=arena.MAP_LIMIT+1;now=arena.world_time;energy=arena.survival.energy
	arena.update_extraction(4.99);check(arena.phase=="field","eligible crossing of deadline can continue countdown")
	arena.update_extraction(0.01)
	check(arena.phase=="home" and arena.completed_trips==1 and arena.world_time==now+arena.TRAVEL,"five real seconds completes return and charges only original return time")
	check(arena.survival.energy==energy,"return consumes no energy")
	await dispose()
	await field();arena.player.position=arena.exits[0];arena.map_elapsed=arena.MAP_LIMIT;arena.update_extraction(0)
	check(arena.phase=="ended" and arena.completed_trips==0,"first entry at exact deadline is too late")
	await dispose()
	await field();arena.player.position=arena.exits[0];arena.map_elapsed=arena.MAP_LIMIT-1;arena.update_extraction(2)
	arena.player.position=Vector2(168,240);arena.map_elapsed=arena.MAP_LIMIT+1;arena.update_extraction(0)
	check(arena.phase=="ended" and arena.extraction_elapsed==0,"leaving qualified exit after deadline loses exception")
	await dispose()
	await field();now=arena.world_time;elapsed=arena.map_elapsed;paused=true;arena._physics_process(20)
	check(arena.world_time==now and arena.map_elapsed==elapsed,"inventory pause freezes actual exploration clock")
	await dispose()
	await setup();near("gate");now=arena.world_time;energy=arena.survival.energy;var fee: float=arena.departure_energy();arena.deploy()
	check(arena.phase=="field" and arena.world_time==now+arena.TRAVEL,"approved departure is one button calendar transaction")
	check(is_equal_approx(arena.survival.energy,energy-fee),"departure energy is charged once")
	check(not arena.persistence_enabled,"boundary work preserves saves off")
	await dispose();print("RUN BOUNDARIES: ",checks," checks; failed=",failed);quit(1 if failed else 0)

