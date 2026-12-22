extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();var raid=arena.raids;var home=arena.home_site
	var spec: Dictionary=arena.construction.spec("railgun")
	check(spec.inputs.controller==1 and spec.inputs.power_module==1 and spec.inputs.mechanical_module==1 and spec.inputs.size()==3,"railgun uses BUILD-058 component inputs")
	check(spec.minutes==45 and spec.energy==6 and spec.footprint[0]==3 and spec.footprint[1]==3,"railgun uses forty-five minute six energy three-by-three construction")
	raid.gate_open=true;raid.apply_gate();arena.player.position=Vector2(876,1512)
	check(arena.construction.placement_issue(spec,Vector2(936,1488))=="","railgun may deploy outside gate")
	var battery:=make("small_battery",Vector2(1104,1080));arena.power.charge=1000
	var base_internal: int=arena.home_durability.ledger.internal_count();var id:=make("railgun",Vector2(936,1488));var station: Dictionary=home.stations[id]
	check(station.kind=="railgun" and station.health==250 and raid.turrets.has(id),"completed railgun registers two hundred fifty durability and actual controller")
	check(arena.power.loads["load_"+id].watts==50,"railgun idle load is fifty watts")
	check(arena.home_durability.ledger.internal_count()==base_internal,"railgun does not add internal survival asset")
	raid.gate_open=false;raid.apply_gate();arena.set_phase("field");start_first()
	var actor=raid.actors[0];actor.position=Vector2(972,1740);var second=raid.actors[1];second.position=Vector2(1200,1760)
	raid.prepare_turrets();arena.power.dispatch(arena.world_time)
	check(raid.turret_target(id)==actor,"railgun acquires target beyond eight cells within ten")
	check(arena.power.loads["load_"+id].watts==200,"railgun firing load is two hundred watts")
	var hp: float=actor.health;raid.advance_turrets(.01)
	check(actor.health==hp-20,"single railgun hit deals twenty damage")
	raid.advance_turrets(1.32);check(actor.health==hp-20,"railgun respects longer four-thirds second cooldown")
	raid.advance_turrets(.014);check(actor.health==hp-40,"railgun fires again at point-seven-five shots per second")
	check(raid.turrets[id].visual.head_rect.size==Vector2(40,60) and raid.turrets[id].recoil>0,"railgun has independent head geometry and firing recoil")
	second.position=Vector2(1032,1632)
	check(raid.turret_target(id)==actor,"valid railgun target is retained despite closer new target")
	actor.health=0;check(raid.turret_target(id)==second,"railgun reacquires after target death")
	second.position=Vector2(972,1780);check(raid.turret_target(id)==null,"railgun rejects target outside ten cells")
	second.position=Vector2(876,1392);check(raid.turret_target(id)==null,"closed gate blocks railgun line of sight")
	second.position=Vector2(972,1692);arena.power.charge=0;raid.prepare_turrets();arena.power.dispatch(arena.world_time);hp=second.health
	raid.advance_turrets(2);check(second.health==hp,"unpowered railgun cannot shoot")
	arena.power.charge=1000;raid.prepare_turrets();arena.power.dispatch(arena.world_time);var consumed: float=arena.power.consumed
	arena.homestead.advance_calendar(arena.world_time,arena.world_time+36)
	check(is_equal_approx(arena.power.consumed-consumed,2),"railgun firing draws two Wh per thirty-six game seconds")
	arena.home_durability.hit(id,250)
	check(station.destroyed and not arena.power.loads.has("load_"+id),"destroyed railgun leaves power network")
	arena.free();paused=false;await process_frame
	await setup();raid=arena.raids;home=arena.home_site;raid.gate_open=true;raid.apply_gate()
	spec=arena.construction.spec("barbed_wire")
	check(spec.inputs.sheet==1 and spec.inputs.fasteners==1 and spec.minutes==10 and spec.energy==2,"wire uses BUILD-054 one sheet one fastener ten minutes two energy")
	base_internal=arena.home_durability.ledger.internal_count();id=make("barbed_wire",Vector2(864,1536));station=home.stations[id]
	check(station.health==80 and station.no_collision and station.body.collision_layer==0,"completed wire has eighty health and no solid body")
	home.refresh();check(station.body.collision_layer==0 and not home.geometry().has(station.foot),"refresh preserves wire passability for player and world geometry")
	check(raid.line_clear(Vector2(876,1512),Vector2(876,1596),0),"wire does not block gun or melee line of sight")
	check(not raid.navigation_for(0).is_point_solid(Vector2i(36,64)),"wire tile remains navigable")
	check(arena.construction.placement_issue(arena.construction.spec("sandbag"),Vector2(864,1536))!="","passable wire still occupies building grid")
	check(not arena.power.loads.has("load_"+id),"wire does not consume electricity")
	arena.set_phase("field");start_first();actor=raid.actors[0];actor.position=Vector2(876,1548);raid.actors[1].health=0
	check(raid.movement_factor(actor)==.5,"zombie inside wire receives fifty percent movement")
	var start: Vector2=actor.position;raid.move_actor(actor,Vector2(876,1644),.1)
	check(is_equal_approx(actor.position.distance_to(start),float(actor.stats.speed)*.05),"actual zombie displacement applies wire slowdown")
	actor.position=Vector2(876,1548);home.stations.test_overlap=station.duplicate();home.stations.test_overlap.id="test_overlap"
	check(raid.movement_factor(actor)==.5,"overlapping wire effects do not stack")
	home.stations.erase("test_overlap");actor.position=Vector2(876,1560)
	check(raid.movement_factor(actor)==1,"leaving bottom boundary instantly restores full speed")
	actor.position=Vector2(876,1548);actor.raid_floor=1
	check(raid.movement_factor(actor)==1,"wire has no cross-floor slowdown")
	actor.raid_floor=0;actor.search_time=0
	check(raid.target_for(actor,0).get("id","")!=id,"zombie never chooses passable wire as siege target")
	var wire_hp: float=station.health
	for i in range(60):actor.simulate(1.0/30)
	check(station.health==wire_hp,"actual enemy simulation does not damage wire")
	actor.position=Vector2(876,1548);arena.home_durability.hit(id,80)
	check(raid.movement_factor(actor)==1 and station.destroyed,"removed wire cannot leave stale movement debuff")
	check(arena.home_durability.ledger.internal_count()==base_internal and arena.phase!="ended","wire is excluded from internal survival count")
	arena.free();paused=false;await process_frame
	await setup();raid=arena.raids;home=arena.home_site;raid.gate_open=true;raid.apply_gate()
	battery=make("small_battery",Vector2(1104,1080));arena.power.charge=1000
	id=make("railgun",Vector2(936,1488));var wire:=make("barbed_wire",Vector2(960,1584))
	arena.set_phase("field");start_first();actor=raid.actors[0];second=raid.actors[1]
	actor.position=Vector2(972,1692);second.position=Vector2(972,1716)
	raid.prepare_turrets();arena.power.dispatch(arena.world_time);hp=second.health
	raid.advance_turrets(.01)
	check(actor.health==40 and second.health==hp,"railgun fires through wire but applies damage only to selected target")
	var cooldown: float=raid.turrets[id].cooldown;var clock: float=arena.world_time
	paused=true;raid.advance(36)
	check(raid.turrets[id].cooldown==cooldown and actor.health==40 and arena.world_time==clock,"menu pause freezes actual combined defense")
	paused=false
	for other in raid.actors:other.health=0
	arena.advance_calendar(31*36)
	for other in raid.actors:other.health=0
	arena.advance_calendar(1)
	check(not arena.defending() and raid.turrets[id].flash==0 and raid.turrets[id].recoil==0,"settlement clears railgun shot and recoil state")
	raid.blocked_work=false;arena.home_durability.begin_battle();arena.home_durability.hit(id,120);arena.home_durability.hit(wire,30);arena.home_durability.finish_battle(true,0,1)
	arena.set_phase("home");raid.blocked_work=false;arena.bag.entries.clear();arena.bag.add("repair_kit",2);near(id)
	check(arena.repairs.begin(id),"railgun accepts repair kit in peace")
	arena.repairs.advance_job(id,5)
	check(home.stations[id].health==230,"railgun repair restores fixed hundred")
	near(wire);check(arena.repairs.begin(wire),"damaged wire uses same repair flow")
	arena.repairs.advance_job(wire,5)
	check(home.stations[wire].health==80 and home.stations[wire].body.collision_layer==0,"wire repair clamps health without restoring solid collision")
	arena.free();paused=false;await process_frame;print("DEFENSE EXPANSION: ",checks," checks; failed=",failed);quit(1 if failed else 0)

