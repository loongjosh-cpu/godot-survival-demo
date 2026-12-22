extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();var battery:=make("small_battery",Vector2(600,1080));arena.power.charge=500
	arena.power.register_worker("workbench",20)
	check(arena.power.workers.workbench.watts==20 and arena.power.workers.workbench.standby_watts==20,"worker retains approved idle load")
	var before: float=arena.power.consumed;arena.homestead.advance_calendar(arena.world_time,arena.world_time+1800)
	check(is_equal_approx(arena.power.consumed-before,10),"idle twenty watts consumes ten Wh over half hour")
	check(arena.power.can_work("workbench",200) and arena.power.workers.workbench.watts==20,"start preflight restores idle load after checking total demand")
	before=arena.power.consumed
	arena.power.work_clock(1800,false,0,true,"workbench",200,arena.advance_calendar)
	check(is_equal_approx(arena.power.consumed-before,110) and arena.power.workers.workbench.watts==20,"active work charges one hundred Wh plus ten Wh idle and restores standby")
	arena.power.toggle("workbench");before=arena.power.consumed
	check(not arena.power.can_work("workbench",200),"one disabled device rejects work")
	arena.homestead.advance_calendar(arena.world_time,arena.world_time+1800)
	check(arena.power.consumed==before,"same switch also disables standby consumption")
	arena.free();paused=false;await process_frame;print("STANDBY WORKER: ",checks," checks; failed=",failed);quit(1 if failed else 0)
