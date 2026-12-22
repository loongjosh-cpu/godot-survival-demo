extends "res://expedition/verify_defense_finish.gd"
const ToolState=preload("res://expedition/fire_item_state.gd")
const Trade=preload("res://systems/trade_transaction.gd")
func clear_ui():
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	for panel in arena.homestead.all_panels():panel.close()
	arena.ui.menu_open=false;arena.ui.sync_pause();paused=false
func find_item(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:return i
	return -1
func aim(id: String,point: Vector2) -> bool:
	var ok: bool=arena.fire_items.begin(find_item(id))
	if ok:arena.fire_items.target=point;arena.fire_items.queued=true
	return ok
func press(code: int):
	for held in [true,false]:
		var event:=InputEventKey.new();event.physical_keycode=code;event.pressed=held;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func freeze_with_b(stage: String):
	var fire=arena.fire_defense;var tool=arena.fire_items;var before: float=fire.clock;var calendar: float=arena.world_time;var elapsed: float=tool.elapsed;var bag: Array=arena.bag.entries.duplicate(true);var flight: String=JSON.stringify(tool.flights)
	await press(KEY_B)
	check(paused and arena.ui.menu_open and arena.ui.is_character_page(),"B opens paused inventory during "+stage)
	if stage=="spray recovery":
		arena.ui.show_item("bag","extinguisher",find_item("extinguisher"))
		var action: Button
		for child in arena.ui.details.get_children():
			if child is Button and child.text=="灭火":action=child
		check(is_instance_valid(action) and action.disabled and action.tooltip_text.contains("关闭背包"),"paused recovery explains why another use must wait")
	fire.advance(2,false);arena._physics_process(2)
	check(fire.clock==before and arena.world_time==calendar and tool.elapsed==elapsed and arena.bag.entries==bag and JSON.stringify(tool.flights)==flight,"inventory freezes calendar/action/flight/materials during "+stage)
	await press(KEY_B);check(not paused and not arena.ui.menu_open,"B closes inventory and resumes "+stage)
func verify():
	await setup();arena.raids.enabled=false;var tool=arena.fire_items;var fire=arena.fire_defense
	check(arena.Items.info("molotov").size==Vector2i(1,2) and arena.Items.info("molotov").stack==3 and arena.Items.info("extinguisher").size==Vector2i(1,3) and arena.Items.info("extinguisher").stack==1,"approved fire-item inventory sizes and limits")
	for rid in ["GEAR-017","GEAR-020"]:
		for source in arena.construction.shared_sources():source.grid.entries.clear()
		arena.sync_store(-1);arena.bag.entries.clear();restore_body();arena.survival.hunger=70;near("workbench")
		var panel=arena.ui.workbench;var recipe: Dictionary=panel.RECIPES.filter(func(r):return r.id==rid)[0];panel.order=panel.create_order()
		for id in recipe.inputs:arena.bag.add(id,recipe.inputs[id])
		panel.select_recipe(recipe);check(panel.approve(),"real manufacturing starts "+rid)
		var clock: float=arena.world_time;var energy: float=arena.survival.energy;panel.order.advance(15,arena.survival,arena.advance_calendar)
		check(panel.order.state=="done" and arena.bag.count(recipe.outputs.keys()[0])==1 and is_equal_approx(arena.world_time-clock,float(recipe.minutes)*60) and is_equal_approx(energy-arena.survival.energy,float(recipe.energy)),"original recipe output/time/energy "+rid)
		if rid=="GEAR-020":check(ToolState.uses(arena.bag.entries[0])==3,"newly manufactured extinguisher has three uses")
	clear_ui();arena.bag.entries.clear();arena.bag.add("molotov",3);arena.bag.add("extinguisher",1);arena.player.position=Vector2(888,1128);arena.player.velocity=Vector2.ZERO
	var point:=Vector2(984,1128);var actor=enemy(point)
	check(tool.begin(find_item("molotov")) and tool.stage=="aim" and not paused,"selecting portable fire closes inventory before live aim")
	await freeze_with_b("aim")
	check(tool.issue(Vector2(1104,1128))!="","out-of-range target is rejected")
	tool.target=point;tool.queued=true;fire.advance(.2,false)
	check(tool.stage=="windup" and arena.bag.count("molotov")==3,"pre-release windup reserves no consumable")
	await freeze_with_b("windup")
	arena.player.velocity=Vector2(1,0);fire.advance(.1,false);arena.player.velocity=Vector2.ZERO
	check(tool.stage=="idle" and arena.bag.count("molotov")==3,"movement interrupts windup without charging bottle")
	check(aim("molotov",point),"restart cancelled aim");fire.advance(.2,false);arena.receive_damage(1);arena.hit_stun=0
	check(tool.stage=="idle" and arena.bag.count("molotov")==3,"being hit cancels before release without consuming")
	check(aim("molotov",point),"restart throw for release boundary");fire.advance(.4,false)
	check(arena.bag.count("molotov")==2 and tool.flights.size()==1 and fire.zones.is_empty(),"bottle charged exactly on release, not on selecting or impact")
	await freeze_with_b("flight")
	var health: float=actor.health;fire.advance(.3,false)
	check(tool.flights.is_empty() and fire.zones.size()==1 and is_equal_approx(actor.health,health),"impact starts six-second fire without retroactive flight damage")
	fire.advance(.5,false);check(absf(health-actor.health-5)<.001,"portable fire uses ten damage per real second")
	await freeze_with_b("ground fire")
	fire.advance(5.5,false);check(fire.zones.is_empty() and absf(health-actor.health-60)<.001,"pause cannot age or extend six-second ground fire")
	# Cancel input and attack priority; empty target never consumes extinguisher.
	check(aim("extinguisher",point),"extinguisher can enter aim");fire.advance(.3,false)
	check(tool.stage=="aim" and ToolState.uses(arena.bag.entries[find_item("extinguisher")])==3,"no-fire target consumes no charge")
	await press(KEY_ESCAPE);check(tool.stage=="idle" and not arena.ui.settings.opened,"Escape cancels aiming before opening settings")
	tool.begin(find_item("molotov"));var attack: float=arena.attack_time;arena.request_attack();check(arena.attack_time==attack,"aiming cannot also start melee")
	await press(KEY_ESCAPE)
	# Each committed spray consumes one, clears only its area, and has recovery.
	for remaining in [2,1,0]:
		fire.zones.clear();fire.add_ground(point,"home",0,6)
		check(aim("extinguisher",point-Vector2(24,0)),"spray target reachable "+str(remaining))
		fire.advance(.2,false)
		check((find_item("extinguisher")==-1 if remaining==0 else ToolState.uses(arena.bag.entries[find_item("extinguisher")])==remaining) and tool.stage=="recovery","charge consumed at valid spray commit "+str(remaining))
		check(fire.clear_patches(point-Vector2(24,0),"home",0,false)==0 and not fire.zones.is_empty(),"spray clears only aimed subarea and leaves outside fire")
		if remaining==2:
			await freeze_with_b("spray recovery")
			await press(KEY_ESCAPE);check(tool.stage=="recovery","Escape cannot skip already committed spray recovery")
			check(not tool.begin(find_item("extinguisher")),"reselecting item cannot skip recovery")
		fire.advance(.3,false);check(tool.stage=="idle","spray recovery completes at half-second total")
	check(find_item("extinguisher")==-1,"third spray consumes whole extinguisher without invented empty item")
	# Overlap, friendly damage, walls and active flame re-ignition all share the same patches.
	fire.zones.clear();fire.add_ground(point,"home",0,6);fire.add_ground(point,"home",0,6);health=actor.health;fire.advance(1,false)
	check(absf(health-actor.health-10)<.001,"overlapping thrown fire does not double damage")
	arena.player.position=point;arena.health=100;arena.hit_stun=.25;fire.advance(1,false)
	check(absf(arena.health-90)<.001 and arena.hit_stun==.25,"player takes same fire damage without armor or hit-stop pathway")
	arena.player.position=Vector2(888,1128);arena.hit_stun=0;fire.zones.clear();tool.cancel()
	arena.home_site.stations["test_wall"]={"id":"test_wall","floor":0,"enabled":true,"foot":Rect2(936,1080,8,100)}
	check(tool.begin(find_item("molotov")),"wall fixture starts an actual aim");check(tool.issue(point)!="","new wall blocks throw selection");tool.cancel();arena.home_site.stations.erase("test_wall")
	check(aim("molotov",point),"flight obstruction fixture starts actual throw");fire.advance(.4,false);arena.home_site.stations["test_wall"]={"id":"test_wall","floor":0,"enabled":true,"foot":Rect2(936,1080,8,100)}
	fire.advance(.3,false);check(tool.flights.is_empty() and fire.zones.values().all(func(z):return z.visibility_origin.x<936),"obstacle added in flight causes near-side impact")
	arena.home_site.stations.erase("test_wall");fire.zones.clear()
	# Native aimed clicks must not leak into movement, searches or melee.
	arena.bag.add("molotov",1);check(tool.begin(find_item("molotov")),"native click fixture starts actual aim")
	arena.camera.zoom=Vector2.ONE;arena.camera.global_position=arena.player.position+Vector2(48,0);arena.camera.reset_smoothing();arena.camera.force_update_scroll()
	await click(arena.get_global_transform_with_canvas()*point)
	check(tool.queued and arena.intent=="" and tool.target.distance_to(point)<.1,"native aimed click targets correct camera-transformed point without movement/search")
	fire.advance(.4,false);check(tool.flights.size()==1,"native confirmation follows delayed release path");fire.advance(.3,false);fire.zones.clear()
	# Live equipment can re-ignite after the one-time clear operation.
	var emitter: String=make("flamethrower",Vector2(600,1104));var live_point:=Vector2(624,1176);var live_actor=enemy(live_point);prime(emitter)
	arena.bag.entries.clear();arena.bag.add("extinguisher",1);arena.player.position=Vector2(624,1236);arena.player.velocity=Vector2.ZERO
	fire.advance(.1,true);check(fire.states[emitter].spray_left>0,"live emitter produces extinguishable patches")
	check(aim("extinguisher",live_point),"live emitter fixture starts actual spray");fire.advance(.2,true)
	check(fire.clear_patches(live_point,"home",0,false)==0 and fire.states[emitter].spray_left>0,"spray removes patches without stopping active emitter")
	fire.advance(1.0/30,true);check(fire.clear_patches(live_point,"home",0,false)>0 and fire.states[emitter].fuel_left<30,"continued emitter re-ignites using original fuel")
	fire.end_battle();arena.home_durability.ledger.live=false;arena.raids.schedule.stage="peace";fire.zones.clear();tool.cancel()
	# Field target adaptation: no scene/floor leakage.
	arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=Vector2(168,408);var field_point:=Vector2(240,408)
	var zombie=arena.zombies[0];zombie.set_physics_process(false);zombie.position=field_point;zombie.health=100;arena.enemy_floors[0]=0
	check(fire.add_ground(field_point,"field",0,6)>=0,"field ground fire has valid courtyard patches")
	fire.advance(1,false);check(absf(zombie.health-90)<.001,"field zombie receives same shared fire damage")
	arena.current_floor=1;arena.apply_floor();arena.player.position=field_point;arena.health=100;fire.advance(1,false)
	check(arena.health==100 and absf(zombie.health-80)<.001,"changing floors preserves remote fire but prevents cross-floor player damage")
	# A real school door may close before release or while a bottle is airborne.
	fire.zones.clear();tool.cancel();arena.current_floor=1;arena.apply_floor();arena.player.position=Vector2(276,360);arena.player.velocity=Vector2.ZERO;arena.hit_stun=0
	var door: Dictionary=arena.doors.entries[0];door.open=true;arena.doors.refresh();arena.room_visibility.refresh();arena.bag.add("molotov",2);var door_target:=Vector2(276,292)
	check(aim("molotov",door_target),"actual open school door allows aimed throw")
	fire.advance(.4,false);check(tool.flights.size()==1,"school-door fixture releases real bottle")
	door.open=false;arena.doors.refresh();arena.room_visibility.refresh();fire.advance(.3,false)
	check(tool.flights.is_empty() and not fire.zones.is_empty() and fire.zones.values().all(func(z):return z.visibility_origin.y>=door.rect.end.y),"door closing in flight impacts on original side")
	fire.zones.clear();door.open=true;arena.doors.refresh();arena.room_visibility.refresh();var bottles: int=arena.bag.count("molotov")
	check(aim("molotov",door_target),"second real door fixture begins windup");fire.advance(.2,false)
	door.open=false;arena.doors.refresh();arena.room_visibility.refresh();fire.advance(.2,false)
	check(tool.stage=="idle" and arena.bag.count("molotov")==bottles,"door closing before release cancels without charging")
	# Distinct partially used tools survive ordinary grid and trade state paths.
	var pack=arena.Bag.new(4,5);pack.add("extinguisher",1,-1,{"extinguisher_uses":1});pack.add("extinguisher",1,-1,{"extinguisher_uses":3});check(pack.organize(),"partial extinguishers organize without resetting uses")
	var amounts: Array=[]
	for e in pack.entries:amounts.append(ToolState.uses(e))
	amounts.sort();check(amounts==[1,3],"independent spray counts survive organize")
	var stock={"water":1};var stock_states: Dictionary={};var values={"extinguisher":10,"water":1,"gold":100};var needs: Dictionary={}
	check(Trade.exchange(pack,{"extinguisher":1},{"water":1},stock,needs,values,{}, {0:1},stock_states).ok and stock_states.extinguisher==[1],"trade preserves selected spray amount without adding production quote")
	pack.add("gold",1);check(Trade.exchange(pack,{"gold":1},{"extinguisher":1},stock,needs,values,{}, {},stock_states).ok and pack.entries.any(func(e):return e.id=="extinguisher" and ToolState.uses(e)==1),"repurchasing a partial tool does not refill it")
	for n in [0,-1,4,1.5,"2",true]:check(not pack.restore([{"id":"extinguisher","quantity":1,"x":0,"y":0,"extinguisher_uses":n}]),"invalid spray state rejected "+str(n))
	arena.set_phase("home");arena.home_site.level=0;arena.home_site.refresh();arena.player.position=Vector2(840,1104);arena.bag.entries.clear();arena.bag.add("extinguisher",1,-1,{"extinguisher_uses":1});clear_ui()
	check(arena.drops.discard(0),"partly used extinguisher drops as one physical instance")
	var uid: int=arena.drops.entries.keys().back();arena.player.position=arena.drops.entries[uid].position
	check(arena.drops.pick(uid)==1 and ToolState.uses(arena.bag.entries[0])==1,"ground pickup never replenishes spray charge")
	near("storage");arena.home_site.interact("storage")
	check(arena.transfer_from_bag(0) and arena.transfer_from_store("extinguisher") and ToolState.uses(arena.bag.entries[0])==1,"warehouse roundtrip never replenishes spray charge")
	clear_ui();arena.hit_stun=0;arena.bag.add("molotov",1);arena.ui.toggle_character();arena.ui.show_item("bag","molotov",find_item("molotov"));await process_frame
	var action: Button
	for child in arena.ui.details.get_children():
		if child is Button and child.text=="投掷":action=child
	check(paused and is_instance_valid(action),"real backpack action is available only inside paused inventory")
	await click(action.get_global_rect().get_center())
	check(not paused and not arena.ui.menu_open and tool.stage=="aim" and not tool.queued,"inventory action closes backpack into live aim without accidental throw")
	await press(KEY_ESCAPE)
	check(not arena.persistence_enabled,"portable fire retains no-save prototype policy")
	arena.free();paused=false;await process_frame;print("PORTABLE FIRE: ",checks," checks; failed=",failed);quit(1 if failed else 0)
