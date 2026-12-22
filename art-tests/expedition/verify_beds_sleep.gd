extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup()
	var builds=["wood_bed","iron_bed","comfortable_bed","luxury_bed"]
	var rates=[20,30,40,60]
	for index in range(4):
		var spec: Dictionary=arena.construction.spec(builds[index]);var valid:=true
		for item in spec.inputs:valid=valid and not arena.Items.info(item).is_empty()
		check(valid,"bed recipe uses existing item ids: "+builds[index])
		var id:=make(builds[index],Vector2(600+index*144,1104));var station: Dictionary=arena.home_site.stations[id]
		check(station.kind=="bed" and station.health==100,"completed bed is living asset: "+builds[index])
		near(id);restore_body();arena.survival.energy=0;arena.begin_sleep(id,1)
		check(arena.sleeping and arena.sleep_rate()==rates[index],"bed starts with corresponding recovery: "+builds[index])
		arena.update_sleep(2.5);check(arena.survival.energy==0,"half hour grants no partial energy: "+builds[index])
		arena.update_sleep(2.5)
		check(is_equal_approx(arena.survival.energy,float(rates[index])) and not arena.sleeping,"one selected hour restores and stops: "+builds[index]+" energy=%s progress=%s" % [arena.survival.energy,arena.sleep_progress])
	near("bed");restore_body();arena.survival.energy=10;arena.begin_sleep("bed",2);var clock: float=arena.world_time
	arena.update_sleep(5);check(arena.sleeping and arena.survival.energy==30 and arena.sleep_hours_left==1,"two-hour sleep continues after first hour")
	arena.update_sleep(5);check(not arena.sleeping and arena.survival.energy==50 and is_equal_approx(arena.world_time-clock,7200),"two-hour sleep ends after exact two game hours")
	arena.survival.energy=90;arena.begin_sleep("bed",3);arena.update_sleep(5)
	check(not arena.sleeping and arena.survival.energy==100,"full energy ends sleep before requested hours exhausted")
	arena.survival.energy=10;arena.begin_sleep("bed",2);arena.update_sleep(2);arena.stop_sleep()
	check(arena.survival.energy==10 and arena.sleep_progress==0,"manual interruption discards incomplete hour")
	near("bed");arena.open_sleep("bed");await process_frame
	check(paused and arena.ui.page=="sleep" and not arena.ui.is_character_page(),"bed interaction opens paused dedicated sleep selection")
	arena.ui.back();check(not paused,"Escape closes sleep selection and resumes")
	var id: String="build_4";near(id);restore_body();arena.survival.energy=10;arena.begin_sleep(id,2)
	arena.home_durability.ledger.live=true;arena.home_durability.hit(id,100);arena.home_durability.ledger.live=false
	check(not arena.sleeping and arena.home_site.stations[id].destroyed,"destroying selected built bed immediately interrupts sleep")
	arena.begin_sleep(id,1);check(not arena.sleeping,"destroyed bed cannot be reused")
	arena.free();paused=false;await process_frame;print("BEDS AND SLEEP: ",checks," checks; failed=",failed);quit(1 if failed else 0)
