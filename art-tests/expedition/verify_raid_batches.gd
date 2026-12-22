extends "res://expedition/verify_home_raid.gd"
func verify():
	var schedule=Schedule.new()
	for i in range(7):
		schedule.index=i;var ordinary: Array=schedule.enemy_types(Schedule.TOTALS[i]);var mixed: Array=schedule.mixed_enemy_types(Schedule.TOTALS[i])
		check(mixed.size()==ordinary.size(),"mixed order preserves total "+str(i+1))
		for kind in ["normal","swift","brute"]:check(mixed.count(kind)==ordinary.count(kind),"mixed order preserves exact "+kind+" count "+str(i+1))
		check(mixed==schedule.mixed_enemy_types(Schedule.TOTALS[i]),"distribution deterministic and not rerolled "+str(i+1))
	await setup();var raid=arena.raids;raid.schedule.index=1;raid.schedule.stage="lockdown";arena.world_time=Schedule.FIRST+Schedule.INTERVAL;arena.merchant.sync(arena.world_time);raid.sync(arena.world_time)
	var kinds: Array=[]
	for actor in raid.actors:kinds.append(actor.kind);actor.receive_hit(999,Vector2.ZERO,0)
	check(kinds.size()==5 and kinds.count("swift")==1,"second raid first real batch mixes one swift and four normal")
	arena.advance_calendar(30*36);kinds.clear()
	for i in range(5,raid.actors.size()):kinds.append(raid.actors[i].kind)
	check(kinds.size()==5 and kinds.count("swift")==1,"second real batch retains same balanced composition")
	for actor in raid.actors:actor.receive_hit(999,Vector2.ZERO,0)
	arena.advance_calendar(1);check(raid.last_result.get("outcome","")=="cleared","mixed raid uses normal completion and cleanup")
	arena.free();paused=false;await process_frame;print("MIXED RAID: ",checks," checks; failed=",failed);quit(1 if failed else 0)
