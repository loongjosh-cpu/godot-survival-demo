extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();arena.raids.enabled=true;arena.ui.menu_open=false;arena.ui.sync_pause();start_first()
	var tool=arena.traps;var raid=arena.raids
	check(raid.schedule.stage=="battle" and raid.actors.size()>0,"actual automatic battle supplies real living enemies")
	var point: Vector2=raid.actors[0].position;var uid: int=tool.add_mine(point,"home",0);tool.mines[uid].arming=0
	arena.set_phase("field");arena.current_floor=0;arena.apply_floor();var before: float=arena.health;raid.advance(36.0/30)
	check(not tool.mines.has(uid) and raid.actors[0].health==0,"real offline raid substep triggers pre-armed home mine")
	check(arena.health==before,"offline home blast cannot hurt player in school")
	check(tool.clock>0,"same raid substep advances global portable action clock once")
	arena.free();paused=false;await process_frame;print("TRAP RAID: ",checks," checks; failed=",failed);quit(1 if failed else 0)
