extends "res://expedition/verify_advanced_batch.gd"
const Schedule=preload("res://systems/raid_schedule.gd")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	var planter:=make("small_planter",Vector2(600,1080));near(planter);arena.bag.entries.clear();arena.bag.add("seeds",1)
	check(arena.homestead.start_action(planter,0,"sow","potato"),"peace permits sowing preparation")
	var job: String=arena.homestead.job_key(planter,0);arena.homestead.advance_job(job,2)
	var progress: float=arena.homestead.jobs[job].progress
	var station:=make("wood_box",Vector2(744,1080));var panel=arena.ui.workbench;prepare_fixture(panel,"MAT-001");near("workbench");check(panel.approve(),"peace permits manufacturing")
	panel.order.advance(2,arena.survival,arena.advance_calendar);var work_progress: float=panel.order.progress;var materials: Array=panel.left.entries.duplicate(true)
	near("bed");arena.survival.energy=50;arena.begin_sleep();check(arena.sleeping,"peace permits sleep")
	var initial_sanity: float=arena.survival.sanity
	arena.home_durability.begin_battle()
	check(arena.survival.sanity==initial_sanity-5,"raid start immediately charges five sanity once")
	arena.home_durability.begin_battle()
	check(arena.survival.sanity==initial_sanity-5,"duplicate battle start never charges twice")
	check(arena.defending() and not arena.sleeping and not panel.active,"battle transition cancels sleep and closes labor panel")
	check(panel.order.progress==work_progress and panel.left.entries==materials and arena.homestead.jobs[job].progress==progress,"battle transition retains both jobs and reserved materials")
	var clock: float=arena.world_time;var energy: float=arena.survival.energy
	check(not panel.approve() and panel.advance_work(15)==0 and panel.order.advance(15,arena.survival,arena.advance_calendar)==0,"existing production cannot advance or be restarted during defense")
	check(arena.world_time==clock and arena.survival.energy==energy and panel.left.entries==materials,"rejected labor spends neither time energy nor materials")
	near(planter);check(arena.homestead.advance_job(job,10)==0 and not arena.homestead.start_action(planter,0,"water"),"plant jobs and new actions blocked")
	check(not arena.construction.begin("wood_box",Vector2(840,1080)),"new construction blocked")
	arena.begin_sleep();check(not arena.sleeping,"battle forbids sleeping")
	arena.set_physics_process(false);arena._physics_process(1)
	check(is_equal_approx(arena.world_time-clock,36),"home battle advances exactly thirty-six game seconds per unpaused second")
	clock=arena.world_time;paused=true;arena._physics_process(1);check(arena.world_time==clock,"menu pause freezes defense calendar")
	paused=false;arena.bag.entries.clear();arena.bag.add("can",1);arena.survival.hunger=50;arena.use_item(0)
	check(arena.survival.hunger>50,"food remains usable during defense")
	arena.select_weapon(1);arena.request_attack();check(arena.attack_time==0,"home defense permits weapon switching and attack")
	arena.attack_time=-1
	var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_RIGHT;mouse.pressed=true;arena._unhandled_input(mouse)
	check(arena.attack_time==0,"right mouse attack input works at home during defense")
	arena.attack_time=-1;arena.player.position=arena.home_site.stations[station].position+Vector2(0,24)
	check(arena.home_site.interact(station) and arena.ui.menu_open,"storage remains available during defense")
	arena.ui.back();paused=false;var before: float=arena.survival.sanity
	var result: Dictionary=arena.home_durability.finish_battle(true,0,60)
	check(result.outcome=="cleared" and not arena.defending() and is_equal_approx(before-arena.survival.sanity,0),"clearance ends restrictions without charging raid sanity a second time")
	check(arena.home_durability.finish_battle(true,0,60).is_empty(),"duplicate settlement is ignored")
	restore_body();near("workbench");panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("plank")==1,"retained production completes after battle")
	var schedule=Schedule.new()
	for i in range(7):
		schedule.index=i;var types: Array=schedule.enemy_types(Schedule.TOTALS[i]);check(types.size()==Schedule.TOTALS[i],"approved enemy composition preserves total raid "+str(i+1))
		if i==0:check(types.count("normal")==4,"first attack has four normal enemies")
		if i==3:check(types.count("normal")==20 and types.count("swift")==7 and types.count("brute")==1,"fourth raid uses largest remainder allocation")
	schedule.index=7;var later:=schedule.enemy_types(88);check(later.count("normal")==53 and later.count("swift")==26 and later.count("brute")==9,"approved eighth raid uses largest remainder 60/30/10 composition")
	arena.free();paused=false;await process_frame;print("DEFENSE PERMISSIONS: ",checks," checks; failed=",failed);quit(1 if failed else 0)

