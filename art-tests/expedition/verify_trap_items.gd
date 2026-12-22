extends "res://expedition/verify_fire_items.gd"
func shot(_label: String):await process_frame
func actor(point: Vector2,kind: String="normal"):
	var a=arena.raids.Actor.new();a.arena=arena;a.controller=arena.raids;a.kind=kind;a.raid_floor=0;a.position=point;arena.add_child(a);a.set_physics_process(false)
	a.health=float(a.stats.health);arena.raids.actors.append(a);arena.zombies.append(a);arena.enemy_floors.append(-99);return a
func clean():
	clear_ui();arena.traps.cancel();arena.fire_items.cancel();arena.traps.mines.clear();arena.traps.lures.clear();arena.traps.flights.clear();arena.fire_defense.zones.clear();arena.hit_stun=0;arena.attack_time=-1;restore_body();arena.player.velocity=Vector2.ZERO
	for a in arena.raids.actors:
		if a.health<=0:a.hide()
func use_trap(id: String,point: Vector2) -> bool:
	if not arena.traps.begin(find_item(id)):return false
	arena.traps.target=point;arena.traps.queued=true;return true
func freeze(label: String):
	var traps=arena.traps;var snapshot:=JSON.stringify([traps.mines,traps.lures,traps.flights,traps.elapsed,traps.stage,arena.bag.entries]);var calendar: float=arena.world_time;var t: float=traps.clock
	await press(KEY_B);check(paused,"B opens paused inventory in "+label)
	arena.fire_defense.advance(2,false);arena._physics_process(2)
	check(traps.clock==t and arena.world_time==calendar and JSON.stringify([traps.mines,traps.lures,traps.flights,traps.elapsed,traps.stage,arena.bag.entries])==snapshot,"paused state/action/flight/arming/lure freeze in "+label)
	await press(KEY_B);check(not paused,"B resumes "+label)
func verify():
	await setup();arena.raids.enabled=false;var tool=arena.traps;var fire=arena.fire_defense
	check(arena.Items.info("lure").size==Vector2i(1,2) and arena.Items.info("mine").size==Vector2i(2,2) and arena.Items.info("mine").stack==3,"approved inventory sizes and stack limits")
	for rid in ["GEAR-021","GEAR-022"]:
		clean();arena.survival.hunger=70
		for source in arena.construction.shared_sources():source.grid.entries.clear()
		arena.sync_store(-1);arena.bag.entries.clear();near("workbench")
		var p=arena.ui.workbench;var recipe: Dictionary=p.RECIPES.filter(func(r):return r.id==rid)[0];p.order=p.create_order();p.batch_count=1
		for id in recipe.inputs:arena.bag.add(id,int(recipe.inputs[id]))
		p.select_recipe(recipe);check(p.approve(),"approved original manufacturing starts "+rid)
		var t: float=arena.world_time;var e: float=arena.survival.energy;p.order.advance(15,arena.survival,arena.advance_calendar)
		check(p.order.state=="done" and arena.bag.count(recipe.outputs.keys()[0])==1 and is_equal_approx(arena.world_time-t,float(recipe.minutes)*60) and is_equal_approx(e-arena.survival.energy,float(recipe.energy)),"original ingredients output time and energy "+rid)
	clean();arena.player.position=Vector2(888,1128);arena.bag.entries.clear();arena.bag.add("lure",3);arena.bag.add("mine",3)
	arena.ui.menu_open=true;arena.ui.page="character";arena.ui.rebuild();arena.ui.show_item("bag","lure",find_item("lure"));await shot("backpack")
	var action: Button
	for child in arena.ui.details.get_children():
		if child is Button and child.text=="投掷":action=child
	await click(action.get_global_rect().get_center());check(not paused and tool.stage=="aim","native backpack action resumes realtime aim")
	await freeze("lure aim");tool.target=Vector2(960,1128);tool.queued=true;fire.advance(.2,false)
	check(tool.stage=="windup" and arena.bag.count("lure")==3,"throw windup reserves no item yet")
	await freeze("lure windup");arena.player.velocity=Vector2.RIGHT;fire.advance(.01,false);arena.player.velocity=Vector2.ZERO
	check(tool.stage=="idle" and arena.bag.count("lure")==3,"movement cancels windup without cost")
	check(use_trap("lure",Vector2(960,1128)),"lure can restart after cancelled windup");fire.advance(.4,false)
	check(arena.bag.count("lure")==2 and tool.flights.size()==1,"release consumes one physical lure")
	await shot("lure-flight");await freeze("lure flight");fire.advance(.3,false)
	check(tool.flights.is_empty() and tool.lures.size()==1,"landing creates one active lure")
	await shot("lure-active");await freeze("active lure")
	var lure_id: int=tool.lures.keys()[0];var a=actor(Vector2(984,1128));arena.player.position=Vector2(744,1248)
	var memory: float=4;a.search_time=memory;var target: Dictionary=arena.raids.target_for(a,.25)
	check(str(target.id).begins_with("lure:") and is_equal_approx(a.search_time,memory-.25),"lure overrides old search while original memory decays")
	var before: Vector2=a.position;a.simulate(.1);check(a.position.distance_to(tool.lures[lure_id].position)<before.distance_to(tool.lures[lure_id].position),"raid enemy actually moves toward lure")
	a.position=tool.lures[lure_id].position;a.simulate(.1);check(a.state!="attack","arrived enemy waits instead of attacking lure or player")
	arena.player.position=a.position+Vector2(16,0);target=arena.raids.target_for(a,.1);check(target.id=="player","directly detected player takes precedence")
	arena.player.position=Vector2(744,1248);a.state="attack";a.target_id="player";a.attack_goal={"id":"player","point":a.position+Vector2(16,0),"floor":0}
	check(arena.raids.target_for(a,.1).id=="player","lure does not cancel an already started attack")
	a.state="chase";tool.lures.clear();var first: int=tool.add_lure(Vector2(960,1104),"home",0);tool.add_lure(Vector2(1008,1104),"home",0)
	check(tool.lure_target(Vector2(984,1104),"home",0).id=="lure:"+str(first),"equidistant lures use stable oldest choice")
	check(tool.lure_target(Vector2(984,1104),"home",1).is_empty() and tool.lure_target(Vector2(984,1104),"field",0).is_empty(),"lures never cross floor or scene")
	arena.home_site.stations["test_wall"]={"id":"test_wall","floor":0,"enabled":true,"foot":Rect2(970,1080,8,100)}
	check(tool.lure_target(Vector2(984,1104),"home",0).id!="lure:"+str(first),"walls block lure selection")
	arena.home_site.stations.erase("test_wall");arena.set_phase("field");fire.advance(12,false)
	check(tool.lures.is_empty(),"leaving scene does not freeze lure lifetime")
	arena.set_phase("home");a.health=0;clean();arena.player.position=Vector2(888,1128);arena.bag.entries.clear();arena.bag.add("mine",3)
	arena.ui.page="character";arena.ui.menu_open=true;arena.ui.rebuild();arena.ui.show_item("bag","mine",find_item("mine"));await shot("mine-backpack")
	for child in arena.ui.details.get_children():
		if child is Button and child.text=="放置":action=child
	await click(action.get_global_rect().get_center());check(not paused and tool.stage=="aim","native mine backpack action opens realtime placement")
	arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await click(tool.get_global_transform_with_canvas()*Vector2(900,1116));check(tool.queued,"native world placement uses camera-correct target")
	fire.advance(.4,false);await freeze("mine placement")
	check(arena.bag.count("mine")==3,"placement still owns no deployed mine before completion");fire.advance(.4,false)
	check(tool.mines.size()==1 and arena.bag.count("mine")==2,"completed placement commits one mine")
	if tool.mines.is_empty():arena.free();paused=false;quit(1);return
	await shot("mine-arming");await freeze("mine arming");fire.advance(1,false)
	var uid: int=tool.mines.keys()[0];check(tool.mines[uid].arming==0,"mine arms after actual delay")
	var probe: Vector2=tool.mines[uid].position;tool.begin(find_item("mine"));check(tool.issue(probe)!="","same mine cell cannot be stacked");tool.cancel()
	await shot("mine-armed");arena.player.position=probe;fire.advance(.1,false);check(tool.mines.has(uid),"player standing on mine cannot trigger it")
	var health: float=arena.health;var diseases: Dictionary=arena.medical.diseases.duplicate(true)
	var normal=actor(probe);var swift=actor(probe+Vector2(12,0),"swift");var brute=actor(probe+Vector2(0,24),"brute");var other=actor(probe,"normal");other.raid_floor=1
	fire.advance(.01,false)
	check(not tool.mines.has(uid) and normal.health==0 and swift.health==0 and brute.health==20,"single blast deals eighty to each same-floor enemy once")
	check(other.health==60,"explosion never crosses floors")
	check(arena.health==health-80 and arena.hit_stun>0 and arena.medical.diseases==diseases,"player receives blast injury and interruption without new disease rolls")
	await shot("blast");health=arena.health;fire.advance(.1,false);check(arena.health==health and brute.health==20,"spent mine cannot repeatedly hurt actors")
	brute.health=0;other.health=0;clean();arena.player.position=Vector2(888,1128);uid=tool.add_mine(Vector2(924,1116),"home",0);tool.mines[uid].arming=0
	var runner=actor(Vector2(984,1116),"swift");tool.scan_actor(runner,"home",0,Vector2(864,1116),Vector2(984,1116))
	check(runner.health==0 and not tool.mines.has(uid),"swept trajectory catches fast crossing even beyond end-of-step blast radius")
	clean();uid=tool.add_mine(Vector2(924,1116),"home",0);tool.mines[uid].arming=0
	arena.player.position=Vector2(900,1116);arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();arena.camera.force_update_scroll();await click(tool.get_global_transform_with_canvas()*tool.mines[uid].position)
	check(paused and arena.ui.page=="mine" and not arena.ui.is_character_page(),"native placed-mine click opens paused explicit recovery page")
	await shot("mine-recovery-menu")
	for child in arena.ui.panel.get_children():
		if child is Button and child.text=="回收地雷":action=child
	await click(action.get_global_rect().get_center());check(not paused and tool.stage=="recover","explicit native recovery action resumes world")
	await key(true);fire.advance(.5,false);await freeze("mine recovery");fire.advance(.5,false);await key(false)
	check(not tool.mines.has(uid) and arena.bag.count("mine")==3,"held recovery returns exactly one physical mine")
	check(not tool.start_recovery(uid),"already recovered identity cannot be collected twice")
	# Full bag, released E, movement, and a competing trigger must never duplicate a mine.
	clean();arena.player.position=Vector2(900,1116);arena.bag.entries.clear();arena.bag.add("paper",60);uid=tool.add_mine(Vector2(924,1116),"home",0)
	check(tool.start_recovery(uid),"full backpack may attempt explicit recovery")
	await key(true);fire.advance(1,false);await key(false)
	check(tool.mines.has(uid) and arena.bag.count("mine")==0,"full bag aborts recovery commit without losing ground mine")
	arena.bag.entries.clear();check(tool.start_recovery(uid),"failed capacity attempt can retry same identity")
	await key(true);fire.advance(.5,false);await key(false);fire.advance(.01,false)
	check(tool.elapsed==0 and tool.mines.has(uid),"releasing E clears incomplete recovery without giving item")
	arena.player.position+=Vector2(2,0);fire.advance(.01,false);check(tool.stage=="idle","movement cancels recovery")
	arena.player.position=Vector2(900,1116);tool.start_recovery(uid);await key(true);fire.advance(.3,false)
	var competition=actor(Vector2(924,1116));fire.advance(1,false);await key(false)
	check(not tool.mines.has(uid) and arena.bag.count("mine")==0 and tool.stage=="idle","enemy trigger wins competing recovery without refunding exploded device")
	competition.health=0
	# Armor absorbs the original raw external damage and wears by existing rules only.
	clean();arena.player.position=Vector2(924,1116);arena.bag.entries.clear();arena.bag.add("military_armor",1);check(arena.backpacks.equip(0),"actual armor equips for blast test")
	uid=tool.add_mine(arena.player.position,"home",0);var collateral: int=tool.add_mine(arena.player.position+Vector2(24,0),"home",0)
	var durability: float=arena.backpacks.armor_entry.armor.current;health=arena.health;tool.detonate(uid)
	check(is_equal_approx(arena.health,health-20) and is_equal_approx(arena.backpacks.armor_entry.armor.current,durability-40),"mine uses existing seventy-five percent armor and raw-hit wear")
	check(tool.mines.has(collateral),"blast does not chain-detonate other mines")
	arena.backpacks.slots[arena.backpacks.armor_slot()]="";arena.backpacks.armor_entry={}
	clean();arena.player.position=Vector2(888,1128);uid=tool.add_mine(Vector2(924,1116),"home",0);var protected=actor(Vector2(960,1116));var protected_hp: float=protected.health
	arena.home_site.stations["test_wall"]={"id":"test_wall","floor":0,"enabled":true,"foot":Rect2(936,1080,8,100)}
	tool.detonate(uid);check(protected.health==protected_hp,"wall blocks blast despite target being within radius")
	arena.home_site.stations.erase("test_wall");protected.health=0
	# Exact scene and layer lifecycles survive school transitions and home offline simulation.
	clean();uid=tool.add_mine(Vector2(924,1116),"home",0);tool.mines[uid].arming=0
	var offline=actor(Vector2(924,1116));arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=Vector2(168,408);fire.advance(.01,false)
	check(offline.health==0 and not tool.mines.has(uid),"home mine triggers while player is away in school")
	clean();arena.player.position=Vector2(168,408);arena.bag.entries.clear();arena.bag.add("mine",1);tool.begin(find_item("mine"))
	check(tool.issue(Vector2(180,396))=="","school open ground accepts mine placement")
	check(tool.issue(arena.portals[0].position)!="","school portal footprint rejects mine placement")
	tool.cancel();uid=tool.add_mine(Vector2(240,408),"field",0);tool.mines[uid].arming=0
	var school_enemy=arena.zombies[0];school_enemy.set_physics_process(false);arena.enemy_floors[0]=0;school_enemy.position=Vector2(408,408);school_enemy.health=60
	var lure: int=tool.add_lure(Vector2(336,408),"field",0);school_enemy.state="search";school_enemy.search_time=4;school_enemy.last_seen=Vector2(456,408)
	before=school_enemy.position;school_enemy._physics_process(.1)
	check(school_enemy.position.distance_to(tool.lures[lure].position)<before.distance_to(tool.lures[lure].position) and is_equal_approx(school_enemy.search_time,3.9),"ordinary school AI follows lure while retaining real memory countdown")
	school_enemy.state="attack";school_enemy.timer=0;school_enemy._physics_process(.1);check(school_enemy.state=="attack","school lure cannot interrupt attack action")
	school_enemy.position=Vector2(408,408);school_enemy.state="search";arena.player.position=school_enemy.position+Vector2(40,0);school_enemy._physics_process(.01)
	check(school_enemy.last_seen==arena.player.position and school_enemy.search_time==8,"school direct detection overrides lure")
	arena.current_floor=1;arena.apply_floor();school_enemy.set_physics_process(false);fire.advance(1,false)
	check(tool.mines.has(uid) and tool.mines[uid].floor==0,"changing floors keeps deployed school mine identity")
	arena.set_phase("home");check(tool.mines.has(uid),"returning home does not refund or erase school mine")
	arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=Vector2(168,408);school_enemy.set_physics_process(false)
	check(tool.mines.has(uid),"returning to school retains original mine without rebuilding it")
	var door: Dictionary=arena.doors.entries[0];arena.current_floor=door.floor;arena.apply_floor();arena.player.position=door.rect.get_center()+Vector2(0,36);arena.bag.entries.clear();arena.bag.add("mine",1);tool.begin(find_item("mine"));door.open=true;arena.doors.refresh()
	check(tool.issue(door.rect.get_center())!="","even open real doorway rejects mine footprint")
	tool.cancel();tool.lures.clear();var near_side: Vector2=door.rect.get_center()+Vector2(0,36);var far_side: Vector2=door.rect.get_center()-Vector2(0,36);tool.add_lure(far_side,"field",door.floor)
	check(not tool.lure_target(near_side,"field",door.floor).is_empty(),"open real door permits lure targeting")
	door.open=false;arena.doors.refresh();check(tool.lure_target(near_side,"field",door.floor).is_empty(),"closing real door blocks lure without spawning noise AI")
	arena.set_phase("home");clean();near("workbench");arena.bag.entries.clear()
	var panel=arena.ui.workbench;panel.order=panel.create_order();panel.left.entries.clear()
	for id in panel.spec().inputs:panel.left.add(id,int(panel.spec().inputs[id]))
	panel.order.configure(panel.spec(),1,panel.left,arena.bag);panel.order.deliver=panel.deliver_outputs;panel.order.begin_unit()
	uid=tool.add_mine(tool.snap(arena.player.position+Vector2(12,0)),"home",0)
	check(tool.start_recovery(uid),"recovery can begin beside workstation without starting its queue")
	var base_clock: float=arena.world_time;var base_energy: float=arena.survival.energy
	await key(true)
	for i in range(4):arena._physics_process(.25)
	await key(false)
	check(panel.order.progress==0 and panel.order.completed==0 and arena.bag.count("mine")==1,"held recovery E never leaks into simultaneous manufacturing")
	check(is_equal_approx(arena.world_time-base_clock,6) and is_equal_approx(arena.survival.energy,base_energy),"recovery world stays realtime without extra labor energy")
	panel.order.cancel();clean();arena.player.position=Vector2(888,1128);arena.bag.entries.clear();arena.bag.add("mine",2)
	check(use_trap("mine",Vector2(900,1116)),"interrupt fixture begins valid placement");fire.advance(.3,false);arena.receive_damage(1)
	check(tool.stage=="idle" and arena.bag.count("mine")==2,"damage interrupts placement without deducting item")
	arena.hit_stun=0;use_trap("mine",Vector2(900,1116));fire.advance(.3,false);arena.bag.entries[0].quantity=1;fire.advance(.5,false)
	check(tool.stage=="idle" and tool.mines.is_empty() and arena.bag.count("mine")==1,"changed source stack cannot produce a ghost mine")
	clean();arena.player.position=Vector2(888,1128);arena.bag.entries.clear();arena.bag.add("lure",2);use_trap("lure",Vector2(984,1128));fire.advance(.4,false)
	arena.home_site.stations["test_wall"]={"id":"test_wall","floor":0,"enabled":true,"foot":Rect2(936,1080,8,100)};fire.advance(.3,false)
	check(tool.flights.is_empty() and tool.lures.size()==1 and tool.lures.values()[0].position.x<936,"lure flight collides near-side of new obstruction")
	arena.home_site.stations.erase("test_wall")
	check(not arena.persistence_enabled,"trap slice keeps prototype gameplay saves disabled")
	arena.free();paused=false;await process_frame;print("TRAP ITEMS: ",checks," checks; failed=",failed);quit(1 if failed else 0)
