extends "res://expedition/verify_home_raid.gd"
func sum_plan(plan: Array) -> int:
	var total:=0
	for amount in plan:total+=amount
	return total
func enemy(point: Vector2):
	var actor=arena.raids.Actor.new();actor.arena=arena;actor.controller=arena.raids;actor.kind="normal";actor.raid_floor=0;actor.position=point;arena.add_child(actor);actor.set_physics_process(false);actor.health=1000;arena.raids.actors.append(actor);return actor
func prime(id: String,heat:=30.0):
	var fire=arena.fire_defense;var state: Dictionary=fire.states[id];state.enabled=true;state.fuel_id="alcohol";state.fuel_left=heat;state.spray_left=0.0;state.ready_at=fire.clock;state.zone=-1
	arena.home_durability.ledger.live=true;arena.raids.schedule.stage="battle"
func verify():
	var schedule=Schedule.new()
	for i in range(12):
		schedule.index=i;check(sum_plan(schedule.make_plan())==(Schedule.TOTALS[i] if i<7 else (i+1)*(i+4)),"approved base total raid "+str(i+1))
		check(schedule.make_plan().size()==(Schedule.BATCHES[i] if i<7 else 9),"approved batch count raid "+str(i+1))
		var types:=schedule.mixed_enemy_types(sum_plan(schedule.make_plan(4)));check(types.size()==sum_plan(schedule.make_plan(4)),"reduction preserves mixed total "+str(i+1))
	schedule.index=6;check(sum_plan(schedule.make_plan(4))==56,"four panels reduce seventy to fifty-six")
	schedule.index=2;check(sum_plan(schedule.make_plan(4))==15,"eighteen reduced with ceil")
	schedule.index=0;check(sum_plan(schedule.make_plan(4))==4,"first four stay four after ceil")
	schedule.index=7;schedule.start(4);schedule.tick(240);check(schedule.entered==9 and not schedule.may_finish(1),"last later batch at240 and live survivors retain tail");schedule.tick(120);check(schedule.may_finish(1),"later raid ends at360")
	await setup();arena.raids.enabled=false
	var panels: Array[String]=[]
	for point in [Vector2(600,720),Vector2(744,720),Vector2(888,720),Vector2(1032,720)]:panels.append(make("acoustic_panel",point))
	check(arena.construction.sound_count()==4 and arena.raids.sound_count()==4,"four completed indoor panels count")
	check(not arena.home_durability.ledger.assets.has(panels[0]) and arena.home_site.stations[panels[0]].body.collision_layer==0,"panel has no combat asset or movement collision")
	check(arena.maintenance.may_demolish(panels[0]),"indestructible panel can be voluntarily demolished")
	check(arena.construction.sound_count(panels[0])==3,"moving panel does not double count")
	check(arena.construction.placement_issue(arena.construction.spec("acoustic_panel"),Vector2(1104,840)).contains("4"),"fifth panel rejected before reservation")
	arena.home_site.stations[panels[0]].maintenance=true;check(arena.raids.sound_count()==3 and arena.construction.sound_count()==4,"maintenance panel reserves slot but grants no reduction");arena.home_site.stations[panels[0]].maintenance=false
	var left:=make("flamethrower",Vector2(600,1104));var right:=make("flamethrower",Vector2(720,1104));var fire=arena.fire_defense
	check(not fire.states[left].enabled and fire.states[left].direction==0,"flamer defaults off facing down")
	fire.set_direction(left,3);fire.set_direction(right,2);near(left);arena.bag.entries.clear();arena.bag.add("alcohol",1)
	check(fire.load_fuel(left,"alcohol") and fire.states[left].fuel_left==30,"one alcohol loads thirty heat")
	check(not fire.load_fuel(left,"charcoal") and not fire.load_fuel(left,"animal_fat"),"unsupported fuels rejected")
	var fuel_before: int=arena.bag.count("alcohol");check(fire.unload_fuel(left) and arena.bag.count("alcohol")==fuel_before+1,"whole unused fuel returns identity")
	var actor=enemy(Vector2(680,1128));arena.player.position=Vector2(888,1200);prime(left);prime(right)
	var direction: int=fire.states[left].direction;fire.set_direction(left,0);check(fire.states[left].direction==direction,"battle cannot rotate emitter")
	var health: float=actor.health;fire.advance(1);check(is_equal_approx(health-actor.health,10),"overlapping flame zones deal ten damage per second total")
	check(is_equal_approx(fire.states[left].fuel_left,29.5),"one second consumes half heat")
	paused=true;var clock: float=fire.clock;fire.advance(5);check(fire.clock==clock,"paused simulation freezes flame timers");paused=false
	check(not fire.unload_fuel(left),"partially consumed fuel cannot become whole item")
	fire.advance(5);check(fire.states[left].spray_left==0 and is_equal_approx(fire.states[left].fuel_left,27),"six-second burst costs exactly three heat")
	var ready: float=fire.states[left].ready_at;fire.toggle(left);fire.toggle(left);check(fire.states[left].ready_at==ready,"toggles cannot reset cooldown")
	check(not fire.zones.is_empty(),"ground remains after emitter stops")
	health=actor.health;fire.advance(5.9);check(absf(health-actor.health-59)<.01,"ground occupancy continues same damage during linger")
	fire.advance(.11);check(fire.zones.is_empty(),"ground expires six seconds after final spray")
	fire.states[right].enabled=false;prime(left,.1);health=actor.health;fire.advance(.3);check(fire.states[left].fuel_left==0 and fire.states[left].spray_left==0 and absf(fire.states[left].ready_at-fire.clock-9.9)<.001,"partial fuel starts and depletion starts ten-second cooldown")
	fire.zones.clear();prime(left);arena.player.position=actor.position;arena.hit_stun=.25;var stop: float=arena.hit_stun;health=arena.health;fire.advance(1);check(absf(health-arena.health-10)<.01 and arena.hit_stun==stop,"friendly fire deals ten per second without hit stop")
	arena.player.position=Vector2(888,1200);fire.end_battle();arena.home_durability.ledger.live=false;arena.raids.schedule.stage="peace";clock=fire.clock;fire.advance(6.1,false);check(fire.clock>clock and fire.zones.is_empty(),"post-battle fire expires on real timer")
	prime(left);actor.raid_floor=1;fire.advance(.1);check(fire.states[left].spray_left==0,"different floor cannot trigger fire");actor.raid_floor=0
	var blocker: String="fire_test_blocker";arena.home_site.stations[blocker]={"id":blocker,"floor":0,"enabled":true,"foot":Rect2(660,1090,8,80)};fire.advance(.1);check(fire.states[left].spray_left==0,"solid obstacle prevents trigger");arena.home_site.stations.erase(blocker)
	fire.advance(.1);check(fire.states[left].spray_left>0,"clear target starts burst");arena.home_site.stations[blocker]={"id":blocker,"floor":0,"enabled":true,"foot":Rect2(660,1090,8,80)};health=actor.health;fire.advance(1);check(is_equal_approx(actor.health,health),"new obstacle blocks existing fire damage");arena.home_site.stations.erase(blocker)
	var facility_health: float=arena.home_site.stations[right].health;arena.home_site.stations[left].destroyed=true;fire.advance(.1);check(not fire.states.has(left) and not fire.zones.is_empty(),"destroyed emitter stops but ground remains");check(arena.home_site.stations[right].health==facility_health,"ground does not damage nearby facilities");fire.advance(6.1);check(fire.zones.is_empty(),"destroyed source ground expires normally")
	arena.home_site.stations[left].destroyed=false;fire.register(left);arena.home_durability.ledger.live=false;arena.raids.schedule.stage="peace"
	near(left);fire.states[left].fuel_id="diesel";fire.states[left].fuel_left=40
	check(arena.maintenance.refund_records(left).any(func(record):return record.id=="diesel" and record.quantity==1),"demolition returns a whole unused fuel")
	fire.states[left].fuel_left=39.5;check(not arena.maintenance.refund_records(left).any(func(record):return record.id=="diesel"),"demolition never rounds partial fuel into whole item")
	prime(left);arena.home_site.stations[left].maintenance=true;fire.advance(.1);check(fire.states[left].spray_left==0,"maintenance prevents firing");arena.home_site.stations[left].maintenance=false
	arena.home_durability.ledger.live=false;arena.raids.schedule.index=6;arena.raids.start_battle();check(arena.raids.schedule.locked_walls==4 and sum_plan(arena.raids.schedule.plan)==56,"real raid locks four panels into reduced seventy-enemy wave")
	arena.home_site.stations[panels[0]].maintenance=true;check(sum_plan(arena.raids.schedule.plan)==56 and arena.raids.sound_count()==3,"panel changes during battle never recompute locked wave");arena.home_site.stations[panels[0]].maintenance=false
	arena.raids.cleanup();arena.home_durability.ledger.live=false;arena.raids.schedule.stage="peace"
	near(left);fire.open(left);await process_frame;check(paused and arena.ui.page=="flamer" and arena.ui.panel.has_node("FlameDirection"),"real flamer controls open paused page");arena.ui.back()
	check(not arena.persistence_enabled,"test saves remain disabled")
	arena.free();paused=false;await process_frame;print("DEFENSE FINISH: ",checks," checks; failed=",failed);quit(1 if failed else 0)


