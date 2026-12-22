extends "res://expedition/verify_school_journeys.gd"
## Measurement driver, not a bot win-rate test. Original enemies, damage and patrols stay live.
var case_data: Dictionary={}
var outcomes: Array=[]
var monitoring:=false
var tick:=0
var previous_health:=100.0
var actor_zones: Array=[]
var actor_states: Array=[]
var targeted_door:=-1
var event_seen: Dictionary={}
var invariant_failures:=0
var alternate:=false
var selected_case: String=""
func isolate_actors():
	pass # Deliberately retain active physics, collision and pursuit across floor changes.
func check(ok: bool,label: String):
	# Interrupted movement/search is an outcome under pressure, not a failed engine invariant.
	if not case_data.is_empty():case_data.steps.append({"ok":ok,"label":label})
	print("STEP ","OK" if ok else "INTERRUPTED",": ",label)
func assert_invariant(ok: bool,label: String):
	checks+=1
	if not ok:invariant_failures+=1;printerr("FAIL: ",label)
	else:print("PASS: ",label)
func event(kind: String,detail: Dictionary={}):
	var entry: Dictionary=detail.duplicate(true)
	entry.kind=kind;entry.time=snappedf(arena.map_elapsed,.01);entry.zone=arena.current_floor
	entry.position=[snappedf(arena.player.position.x,.1),snappedf(arena.player.position.y,.1)]
	case_data.events.append(entry)
func observe():
	if not monitoring or not is_instance_valid(arena) or paused:return
	tick+=1
	if arena.health<previous_health-.001:event("health_loss",{"amount":previous_health-arena.health,"health":arena.health,"hit_stun":arena.hit_stun})
	previous_health=arena.health
	if targeted_door>=0:
		var door: Dictionary=arena.doors.entries[targeted_door]
		if door.actor!=null and door.actor!=arena.player:
			case_data.door_competition_seconds+=1.0/60
			var key: String="door-"+str(targeted_door)
			if not event_seen.has(key):event_seen[key]=true;event("door_competition",{"door":targeted_door})
	if tick%6!=0:return # Detection/state observation at 10Hz; all simulation stays at 60Hz.
	var alerted:=0
	for i in range(arena.zombies.size()):
		var actor=arena.zombies[i]
		var zone: int=arena.enemy_floors[i]
		if actor_zones[i]!=zone:event("enemy_crossed_zone",{"enemy":i,"type":actor.kind,"from_zone":actor_zones[i],"to_zone":zone});actor_zones[i]=zone
		if zone!=arena.current_floor or actor.health<=0:continue
		if actor.sees_player():
			var key: String="seen-"+str(i)
			if not event_seen.has(key):event_seen[key]=true;event("detected",{"enemy":i,"type":actor.kind,"distance":actor.position.distance_to(arena.player.position)})
		if actor.state in ["chase","search","attack"]:alerted+=1
		if actor.state=="attack" and actor_states[i]!="attack":event("attack_started",{"enemy":i,"type":actor.kind})
		actor_states[i]=actor.state
	case_data.max_alerted=maxi(case_data.max_alerted,alerted)
	case_data.max_swift_memories=maxi(case_data.max_swift_memories,arena.field_pursuit.records.size())
func wait_door(index: int) -> bool:
	targeted_door=index
	var result: bool=await super.wait_door(index)
	targeted_door=-1
	return result
func retreat() -> bool:
	if arena.phase!="field":return false
	event("retreat_started")
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause();arena.cancel_command()
	# A single attempt to disengage using the existing run mode. No damage immunity/recovery.
	arena.mode="run"
	for frame in range(120):
		await physics_frame
		if arena.phase!="field":return false
		if arena.hit_stun<=0:break
	if arena.current_floor==2:
		if not await portal(1):return false
	if arena.current_floor==1:
		if not await portal(0,1 if alternate else 0):return false
	if arena.current_floor!=0:return false
	var reached:=false
	for attempt in range(3 if alternate else 1):
		if arena.phase!="field":return false
		if alternate:
			for frame in range(60):
				await physics_frame
				if arena.phase!="field":return false
				if arena.hit_stun<=0:break
		if await walk(arena.exits[1 if alternate else 0],"retreat extraction"):
			reached=true;break
	if not reached:return false
	for frame in range(360):
		await physics_frame
		if arena.phase!="field":break
	return arena.phase=="home"
func run_case(route: String,mode_value: String):
	seed(11092026)
	case_data={"route":route,"mode":mode_value,"alternate":alternate,"seed":11092026,"events":[],"steps":[],"max_alerted":0,"max_swift_memories":0,"door_competition_seconds":0.0}
	await setup(route+"/"+mode_value)
	arena.mode=mode_value
	previous_health=arena.health;tick=0;event_seen.clear();actor_zones=arena.enemy_floors.duplicate();actor_states=[]
	for actor in arena.zombies:actor_states.append(actor.state)
	monitoring=true
	var initial_geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var target: String="C04" if route=="repair" else "C06" if route=="medical" else "C10"
	var entered: bool=await portal(1,1 if route=="repair" or alternate else 0)
	if entered and route=="electronics":entered=await portal(2,0 if alternate else 1)
	var objective:=false
	if entered:objective=await visit(target)
	case_data.objective_opened=objective
	case_data.objective_time=arena.map_elapsed
	event("objective_opened" if objective else "objective_interrupted",{"target":target,"health":arena.health})
	var escaped: bool=await retreat()
	monitoring=false
	case_data.escaped=escaped;case_data.final_phase=arena.phase;case_data.final_health=arena.health
	case_data.elapsed=arena.map_elapsed;case_data.legs=trip.legs;case_data.trace=trip.trace;case_data.pickup=trip.pickup
	case_data.final_position=[arena.player.position.x,arena.player.position.y];case_data.extraction_elapsed=arena.extraction_elapsed
	assert_invariant(JSON.stringify(arena.Layout.DATA.data)==initial_geometry,"source geometry/patrol preserved "+route+"/"+mode_value)
	assert_invariant(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"population and saves unchanged "+route+"/"+mode_value)
	var empty:=true
	for container in arena.containers:
		if str(container.design_id).begins_with("S"):empty=empty and container.loot.is_empty()
	assert_invariant(empty,"six new containers remain empty "+route+"/"+mode_value)
	outcomes.append(case_data.duplicate(true))
	print("RESULT: ",route,"/",mode_value," objective=",objective," escaped=",escaped," phase=",arena.phase," health=",arena.health," events=",case_data.events.size())
	arena.free();paused=false;await process_frame
	save_measurements()
func save_measurements():
	var stem: String="school-pressure-alternate" if alternate else "school-pressure"
	if selected_case!="":stem+="-"+selected_case.replace("/","-")
	var file:=FileAccess.open("res://evidence/"+stem+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"invariant_checks":checks,"invariant_failures":invariant_failures,"cases":outcomes,"policy":"Side entrance and northwest extraction with up to three outdoor movement retries" if alternate else "Direct route and south extraction with one movement attempt","no_combat_or_patrol_waiting":true,"detection_sample_hz":10,"physics_hz":60,"human_success_rate":false},"  "))
func verify():
	alternate=OS.get_cmdline_user_args().has("--alternate")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):selected_case=arg.trim_prefix("--case=")
	physics_frame.connect(observe)
	for route in ["repair","medical","electronics"]:
		for profile in ["walk","sneak"]:
			if selected_case=="" or selected_case==route+"/"+profile:await run_case(route,profile)
	print("SCHOOL PRESSURE: ",checks," invariants; failed=",invariant_failures)
	quit(1 if invariant_failures else 0)
