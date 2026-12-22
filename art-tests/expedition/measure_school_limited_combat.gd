extends "res://expedition/measure_school_pressure.gd"
## Bounded input driver. Every hit, cost, interruption and kill is produced by normal gameplay.
var policy: String="club"
var engaged: Dictionary={}
var combat_seconds:=0.0
var retreating:=false
var observed_health: Array=[]
var attack_baseline:=0
func combat_disengage_requested() -> bool:
	return false

func nearest_threat() -> int:
	var best: int=-1;var distance: float=30 if retreating else 70
	for i in range(arena.zombies.size()):
		var actor=arena.zombies[i]
		if actor.health<=0 or arena.enemy_floors[i]!=arena.current_floor or not arena.can_observe(actor.position):continue
		var gap: float=actor.position.distance_to(arena.player.position)
		if gap<distance:distance=gap;best=i
	return best
func defend() -> bool:
	if policy=="none" or paused or arena.phase!="field":return false
	var index:=nearest_threat()
	if index<0 or combat_seconds>=30:return false
	if not engaged.has(index):
		if engaged.size()>=3:return false
		engaged[index]=true
	var actor=arena.zombies[index]
	event("combat_engaged",{"enemy":index,"type":actor.kind,"health":actor.health,"weapon":arena.equipment[arena.active_slot],"stamina":arena.stamina})
	arena.cancel_command()
	var start: float=arena.map_elapsed
	for frame in range(1200):
		await physics_frame;sample_trace()
		if arena.phase!="field":break
		if combat_disengage_requested():break
		if actor.health<=0 or arena.enemy_floors[index]!=arena.current_floor or not arena.can_observe(actor.position):break
		if actor.position.distance_to(arena.player.position)>115 or combat_seconds+(arena.map_elapsed-start)>=30:break
		# One normal auto-approach/attack command per completed swing, never direct damage.
		if arena.hit_stun<=0 and arena.attack_time<0 and arena.intent!="enemy":
			arena.cancel_command();arena.target_enemy=actor;arena.intent="enemy"
	combat_seconds+=arena.map_elapsed-start
	event("combat_resolved",{"enemy":index,"dead":actor.health<=0,"enemy_health":actor.health,"player_health":arena.health,"stamina":arena.stamina})
	arena.cancel_command()
	return true
func movement_command(goal: Vector2):
	if arena.hit_stun>0 or arena.attack_time>=0:return
	arena.cancel_command();arena.destination=goal;arena.intent="move"
func wait_door(index: int) -> bool:
	targeted_door=index
	var door: Dictionary=arena.doors.entries[index]
	var previous: Vector2=arena.player.position;var still:=0
	for frame in range(3600):
		await physics_frame;sample_trace()
		if arena.phase!="field":targeted_door=-1;return false
		if combat_disengage_requested():targeted_door=-1;return false
		if door.open:trip.doors+=1;targeted_door=-1;return true
		if await defend():still=0;continue
		if arena.hit_stun<=0 and arena.attack_time<0 and arena.doors.operation(arena.player)<0:
			if arena.doors.accessible(index,arena.player):
				arena.cancel_command();arena.doors.begin(index,arena.player)
			elif arena.intent=="":movement_command(arena.doors.player_approach(index,arena.player.position))
		still=still+1 if arena.player.position.distance_squared_to(previous)<.001 and arena.doors.operation(arena.player)<0 and arena.hit_stun<=0 else 0
		previous=arena.player.position
		if still>240:break
	targeted_door=-1;event("door_attempt_stopped",{"door":index});return false
func walk(goal: Vector2,label: String) -> bool:
	var start: Vector2=arena.player.position;var elapsed: float=arena.map_elapsed
	for attempt in range(60):
		var grid: AStarGrid2D=arena.static_navigation()
		var a: Vector2i=arena.nearest_cell(grid,arena.player.position);var b: Vector2i=arena.nearest_cell(grid,goal)
		if a.x<0 or b.x<0:return false
		var path: PackedVector2Array=grid.get_point_path(a,b)
		if path.is_empty():return false
		path[0]=arena.player.position;path[-1]=goal
		var door_index: int=-1
		for step in range(1,path.size()):
			for i in range(arena.doors.entries.size()):
				var door: Dictionary=arena.doors.entries[i]
				if door.floor==arena.current_floor and not door.open and arena.room_visibility.intersects(door.rect.grow(4),path[step-1],path[step]):door_index=i;break
			if door_index>=0:break
		if door_index<0:break
		if not await wait_door(door_index):return false
	movement_command(goal)
	var previous: Vector2=arena.player.position;var still:=0
	for frame in range(15000):
		await physics_frame;sample_trace()
		if arena.phase!="field":return false
		if await defend():movement_command(goal);still=0;continue
		if arena.player.position.distance_to(goal)<=5:
			arena.cancel_command();arena.player.velocity=Vector2.ZERO
			trip.legs.append({"label":label,"zone":arena.current_floor,"from":[start.x,start.y],"to":[goal.x,goal.y],"seconds":arena.map_elapsed-elapsed})
			return true
		if arena.intent=="" and arena.hit_stun<=0 and arena.attack_time<0:movement_command(goal)
		still=still+1 if arena.player.position.distance_squared_to(previous)<.001 and arena.hit_stun<=0 else 0
		previous=arena.player.position
		if still>240:break
	event("movement_attempt_stopped",{"label":label,"goal":[goal.x,goal.y],"intent":arena.intent});return false
func visit(id: String) -> bool:
	var index: int=-1
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:index=i;break
	if index<0 or arena.container_gates.locked(index):return false
	var point: Vector2=arena.container_position(index)+Vector2(0,18)
	if not await walk(point,"container "+id):return false
	for frame in range(1800):
		await physics_frame;sample_trace()
		if arena.phase!="field":return false
		if arena.ui.menu_open and arena.ui.loot_container==index:
			arena.ui.sync_pause()
			assert_invariant(paused,"actual loot session pauses world "+id)
			var grid=arena.current_grid()
			if grid==null or grid.entries.is_empty():return false
			var item: String=grid.entries[0].id
			var before: int=owned_total(item)
			var bag_count: int=arena.bag.count(item)
			var moved: bool=arena.transfer_from_store(item,Vector2i(-1,-1),1)
			assert_invariant(moved and arena.bag.count(item)==bag_count+1 and owned_total(item)==before,"one existing item transfers without duplication "+id)
			trip.pickup={"container":id,"item":item,"quantity":1,"owned_before":before}
			arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause();trip.searches+=1
			return moved
		if await defend():continue
		if arena.player.position.distance_to(point)>5:
			if not await walk(point,"return to search "+id):return false
		if arena.searching<0 and arena.hit_stun<=0 and arena.attack_time<0:
			arena.cancel_command();arena.player.velocity=Vector2.ZERO;arena.begin_search(index)
	return false
func observe():
	super.observe()
	if not monitoring or not is_instance_valid(arena) or paused:return
	for i in range(arena.zombies.size()):
		var actor=arena.zombies[i]
		if actor.health<observed_health[i]:
			event("enemy_health_loss",{"enemy":i,"amount":observed_health[i]-actor.health,"health":actor.health,"exposure":arena.exposure,"stamina":arena.stamina})
		observed_health[i]=actor.health
func run_combat_case(route: String,weapon: String):
	seed(11092026);policy=weapon;engaged.clear();combat_seconds=0;retreating=false
	case_data={"route":route,"policy":weapon,"events":[],"steps":[],"max_alerted":0,"max_swift_memories":0,"door_competition_seconds":0.0}
	await setup(route+"/"+weapon)
	arena.mode="walk"
	if weapon=="club":arena.select_weapon(1)
	previous_health=arena.health;tick=0;event_seen.clear();actor_zones=arena.enemy_floors.duplicate();actor_states=[];observed_health=[]
	for actor in arena.zombies:actor_states.append(actor.state);observed_health.append(actor.health)
	attack_baseline=arena.attack_count
	monitoring=true
	var source: String=JSON.stringify(arena.Layout.DATA.data)
	var equipment: Array=arena.equipment.duplicate()
	var entered: bool=await portal(1,1)
	if entered and route=="electronics":entered=await portal(2,0)
	var objective:=false
	if entered:objective=await visit("C06" if route=="medical" else "C10")
	case_data.objective_opened=objective;case_data.objective_time=arena.map_elapsed
	event("objective_opened" if objective else "objective_interrupted",{"health":arena.health})
	retreating=true
	var escaped: bool=await retreat()
	monitoring=false
	var killed:=0
	for actor in arena.zombies:
		if actor.health<=0:killed+=1
	case_data.escaped=escaped;case_data.final_phase=arena.phase;case_data.final_health=arena.health;case_data.elapsed=arena.map_elapsed
	case_data.attacks=arena.attack_count-attack_baseline;case_data.killed=killed;case_data.combat_seconds=combat_seconds;case_data.engaged=engaged.keys()
	case_data.final_stamina=arena.stamina;case_data.legs=trip.legs;case_data.trace=trip.trace;case_data.pickup=trip.pickup
	assert_invariant(source==JSON.stringify(arena.Layout.DATA.data),"source geometry/patrol unchanged "+route+"/"+weapon)
	assert_invariant(arena.equipment==equipment and arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"no gear grants, new enemies or persistence "+route+"/"+weapon)
	assert_invariant(engaged.size()<=3,"test contact budget respected "+route+"/"+weapon)
	if escaped and not trip.pickup.is_empty():assert_invariant(owned_total(trip.pickup.item)==trip.pickup.owned_before,"collected item conserved after return "+route+"/"+weapon)
	outcomes.append(case_data.duplicate(true))
	print("COMBAT RESULT: ",route,"/",weapon," objective=",objective," escaped=",escaped," health=",arena.health," kills=",killed," attacks=",case_data.attacks)
	arena.free();paused=false;await process_frame;save_measurements()
func save_measurements():
	var output: String="res://evidence/school-loot-combat.json" if OS.get_cmdline_user_args().has("--approved-loot") else "res://evidence/school-limited-combat.json"
	var file:=FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify({"invariant_checks":checks,"invariant_failures":invariant_failures,"cases":outcomes,"test_policy":"Side entrance / west stair; responsive move re-entry after stun; none vs default knife/club. Combat engages only currently visible nearby actors, at most three distinct contacts and 30 combat seconds; retreat threshold reduced to contact range. No combat dodge or healing.","production_rules_modified":false,"human_success_rate":false},"  "))
func verify():
	alternate=true
	physics_frame.connect(observe)
	for route in ["medical","electronics"]:
		for weapon in ["none","knife","club"]:await run_combat_case(route,weapon)
	print("SCHOOL LIMITED COMBAT: ",checks," invariants; failed=",invariant_failures)
	quit(1 if invariant_failures else 0)
