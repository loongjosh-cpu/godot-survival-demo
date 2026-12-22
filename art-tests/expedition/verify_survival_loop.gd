extends "res://expedition/verify_home_raid.gd"
func choose(panel,rid: String):
	panel.select_recipe(panel.RECIPES.filter(func(r):return r.id==rid)[0])
func find_bag(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:return i
	return -1
func verify():
	await setup();arena.raids.enabled=false
	# Only the fixture's sewing station and one existing adhesive are seeded.
	# School container contents and recipe tables remain unchanged.
	var sewing: String=make("sewing_table",Vector2(600,1104));arena.bag.entries.clear()
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1) # Commit the cleared finite cabinet before asking for it again.
	arena.grid_for_store().add("adhesive",1);arena.sync_store(-1)
	for enemy in arena.zombies:enemy.health=0;enemy.set_physics_process(false)
	near("gate");var energy: float=arena.survival.energy;var now: float=arena.world_time;arena.deploy()
	check(arena.phase=="field" and arena.world_time==now+arena.TRAVEL and arena.survival.energy<energy,"real departure advances outward trip and pays energy once")
	for name in ["102 学生柜","103 学生柜"]:
		var index:=-1
		for i in range(arena.containers.size()):
			if arena.containers[i].name==name:index=i
		check(index>=0,"existing school resource container exists "+name)
		if index<0:continue
		arena.current_floor=int(arena.containers[index].floor);arena.apply_floor();arena.player.position=arena.container_position(index)+Vector2(0,20);arena.player.velocity=Vector2.ZERO;arena.refresh_information()
		arena.begin_search(index);check(arena.searching==index,"actual search begins on visible nearby school container "+name)
		arena._physics_process(float(arena.containers[index].duration)+0.01)
		check(paused and arena.ui.loot_container==index and arena.searching==-1,"search completion opens paused container inventory "+name)
		var frozen: float=arena.world_time;arena._physics_process(5);check(arena.world_time==frozen,"looting menu freezes shared calendar")
		for item in ["cloth","thread"]:
			while arena.current_grid().count(item)>0:arena.transfer_from_store(item)
		arena.ui.back();paused=false
	check(arena.bag.count("cloth")==8 and arena.bag.count("thread")==4,"actual school loot supplies armor and repair-material recipes")
	arena.current_floor=0;arena.apply_floor();arena.player.position=arena.exits[0];arena.player.velocity=Vector2.ZERO;arena.refresh_information();energy=arena.survival.energy;now=arena.world_time
	arena.update_extraction(4.99);check(arena.phase=="field","four-point-nine-nine real seconds cannot extract")
	arena.update_extraction(.01)
	check(arena.phase=="home" and arena.completed_trips==1 and arena.world_time==now+arena.TRAVEL and arena.survival.energy==energy,"actual extraction returns once and consumes return time without energy")
	check(arena.grid_for_store().count("cloth")==8 and arena.grid_for_store().count("thread")==4,"returned school materials enter real shared warehouse")
	near(sewing);var panel=arena.homestead.facilities[sewing];panel.open();choose(panel,"GEAR-006")
	check(panel.approve(),"shared returned materials start approved cloth-armor production")
	panel.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("cloth_armor")==1 and arena.grid_for_store().count("cloth")==2 and arena.grid_for_store().count("thread")==1,"armor output enters bag and consumes only six cloth plus three thread")
	panel.open();choose(panel,"GEAR-040");check(panel.approve(),"remaining school materials plus fixture adhesive start patch manufacture")
	panel.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("basic_armor_patch")==1 and arena.grid_for_store().count("cloth")==0 and arena.grid_for_store().count("thread")==0 and arena.grid_for_store().count("adhesive")==0,"patch output and raw-material totals conserve through second recipe")
	check(arena.backpacks.equip(find_bag("cloth_armor"),1),"freshly manufactured armor equips into existing tool slot")
	arena.raids.enabled=true;arena.ui.back();paused=false;arena.player.position=Vector2(876,1280);start_first();var actor=arena.raids.actors[0]
	check(arena.defending() and actor.kind=="normal","real calendar transition starts configured first raid")
	actor.position=arena.player.position+Vector2(-20,0);actor.target_id="";actor.state="chase";arena.player.velocity=Vector2.ZERO
	var before_health: float=arena.health;actor.simulate(.01);actor.simulate(float(actor.stats.wind)+.01)
	check(is_equal_approx(before_health-arena.health,float(actor.stats.damage)*.85) and is_equal_approx(arena.backpacks.armor_entry.armor.current,80-float(actor.stats.damage)*.5),"actual raid-enemy windup hits equipped armor and uses approved damage/wear")
	near(sewing);var before_time: float=arena.world_time;check(not arena.armor_work.start(sewing,find_bag("basic_armor_patch"),"repair") and arena.world_time==before_time,"defense prevents repair work without spending time")
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	for enemy in arena.raids.actors:enemy.receive_hit(999,Vector2.ZERO,0)
	arena.raids.advance(30*36)
	for enemy in arena.raids.actors:enemy.receive_hit(999,Vector2.ZERO,0)
	arena.raids.advance(1)
	check(not arena.defending() and not arena.home_durability.last_report.is_empty(),"finishing both configured waves produces actual battle report")
	arena.raids.blocked_work=false;arena.medical_pause=false
	var worn_max: float=arena.backpacks.armor_entry.armor.maximum
	check(arena.backpacks.unequip(Vector2i(-1,-1),arena.backpacks.armor_slot()),"post-defense worn armor returns to inventory")
	check(arena.armor_work.start(sewing,find_bag("cloth_armor"),"repair"),"actual worn instance starts post-battle repair")
	arena.armor_work.step(sewing,5)
	check(not arena.armor_work.jobs.has(sewing) and arena.bag.count("basic_armor_patch")==0,"repair finishes once and consumes previously crafted patch")
	check(arena.backpacks.equip(find_bag("cloth_armor")) and is_equal_approx(arena.backpacks.armor_entry.armor.current,worn_max) and is_equal_approx(arena.backpacks.armor_entry.armor.maximum,worn_max) and worn_max<80,"re-equipped repaired armor retains permanent loss from real raid hit")
	check(arena.completed_trips==1 and arena.bag.count("cloth_armor")==0 and arena.backpacks.armor_slot()>=0,"full loop leaves exactly one armor instance and one completed trip")
	check(not arena.persistence_enabled,"integrated loop keeps test saves disabled")
	arena.free();paused=false;await process_frame;print("SURVIVAL LOOP: ",checks," checks; failed=",failed);quit(1 if failed else 0)


