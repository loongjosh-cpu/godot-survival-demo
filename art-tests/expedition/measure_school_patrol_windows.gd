extends "res://expedition/measure_school_pressure.gd"
## Predetermined departure timing + observation of genuinely visible actors only.
## No enemy relocation, patrol phase rewriting, combat, healing or hidden-position avoidance.
var inside_wait:=false
func live_wait(seconds: float,label: String) -> bool:
	arena.cancel_command()
	var health: float=arena.health
	for frame in range(ceili(seconds*60)):
		await physics_frame;sample_trace()
		if arena.phase!="field" or arena.health<health-.01:return false
	event("wait_complete",{"label":label,"seconds":seconds})
	return true
func observed_gap(goal: Vector2) -> bool:
	arena.mode="sneak";arena.cancel_command()
	var initial_health: float=arena.health
	var clear_frames:=0;var visible_samples:=0;var blocked_samples:=0
	for frame in range(2700): # At most 45 simulated seconds at an actual open doorway.
		await physics_frame;sample_trace()
		if arena.phase!="field" or arena.health<initial_health-.01:
			event("observation_interrupted");return false
		var blocked:=false
		for i in range(arena.zombies.size()):
			var actor=arena.zombies[i]
			if actor.health<=0 or arena.enemy_floors[i]!=arena.current_floor or not arena.can_observe(actor.position):continue
			visible_samples+=1
			var closest:=Geometry2D.get_closest_point_to_segment(actor.position,arena.player.position,goal)
			if actor.position.distance_to(closest)<130:blocked=true
		if blocked:clear_frames=0;blocked_samples+=1
		else:clear_frames+=1
		if clear_frames>=120:
			event("observed_gap",{"wait_seconds":(frame+1)/60.0,"visible_actor_frames":visible_samples,"blocked_frames":blocked_samples,"criterion":"No currently visible actor within 130 pixels of the intended segment for two seconds; unknown space remains unknown."})
			return true
	event("observation_timed_out",{"visible_actor_frames":visible_samples,"blocked_frames":blocked_samples})
	return false
func run_window(route: String,delay: int):
	seed(11092026)
	case_data={"route":route,"departure_delay":delay,"inside_wait":inside_wait,"seed":11092026,"events":[],"steps":[],"max_alerted":0,"max_swift_memories":0,"door_competition_seconds":0.0}
	await setup(route+"/delay-"+str(delay))
	arena.mode="walk";previous_health=arena.health;tick=0;event_seen.clear()
	actor_zones=arena.enemy_floors.duplicate();actor_states=[]
	for actor in arena.zombies:actor_states.append(actor.state)
	monitoring=true
	var source_geometry: String=JSON.stringify(arena.Layout.DATA.data)
	var reached: bool=await live_wait(0 if inside_wait else delay,"departure timing")
	if reached:reached=await portal(1,1)
	if reached and route=="electronics":reached=await portal(2,0)
	if reached and inside_wait:
		# Only waiting in the active target floor advances its unalerted patrols.
		arena.mode="sneak"
		reached=await live_wait(delay,"active target floor timing")
		arena.mode="walk"
		if reached and route=="medical":
			reached=await walk(Vector2(480,336),"north corridor west approach")
			if reached:reached=await walk(Vector2(1104,336),"north corridor bypass")
	var door_index: int=-1
	var vantage:=Vector2(1104,480) if route=="medical" else Vector2(408,336)
	if reached:reached=await walk(vantage,"observation approach")
	if reached:
		var center:=Vector2(1152,480) if route=="medical" else Vector2(432,336)
		for i in range(arena.doors.entries.size()):
			if arena.doors.entries[i].floor==arena.current_floor and arena.doors.entries[i].rect.get_center().is_equal_approx(center):door_index=i;break
		if door_index<0:assert_invariant(false,"existing observation door identified");reached=false
		elif not arena.doors.entries[door_index].open:reached=await wait_door(door_index)
	var target: String="C06" if route=="medical" else "C10"
	var point:=Vector2(1440,666) if route=="medical" else Vector2(816,330)
	if reached:reached=await observed_gap(point)
	var objective:=false
	if reached:
		arena.mode="walk"
		objective=await visit(target)
	case_data.objective_opened=objective;case_data.objective_time=arena.map_elapsed
	event("objective_opened" if objective else "objective_interrupted",{"target":target,"health":arena.health})
	var escaped: bool=await retreat()
	monitoring=false
	case_data.escaped=escaped;case_data.final_phase=arena.phase;case_data.final_health=arena.health
	case_data.elapsed=arena.map_elapsed;case_data.legs=trip.legs;case_data.trace=trip.trace;case_data.pickup=trip.pickup
	assert_invariant(JSON.stringify(arena.Layout.DATA.data)==source_geometry,"source geometry and patrols unchanged "+route+"/"+str(delay))
	assert_invariant(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"population and save restriction unchanged "+route+"/"+str(delay))
	var empty:=true
	for container in arena.containers:
		if str(container.design_id).begins_with("S"):empty=empty and container.loot.is_empty()
	assert_invariant(empty,"six empty markers unchanged "+route+"/"+str(delay))
	outcomes.append(case_data.duplicate(true))
	print("WINDOW RESULT: ",route," delay=",delay," objective=",objective," escaped=",escaped," phase=",arena.phase," health=",arena.health)
	arena.free();paused=false;await process_frame
	save_measurements()
func save_measurements():
	var file:=FileAccess.open("res://evidence/school-patrol-windows-inside.json" if inside_wait else "res://evidence/school-patrol-windows.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"invariant_checks":checks,"invariant_failures":invariant_failures,"cases":outcomes,"policy":"Side entry, medical north corridor bypass/west door, electronics west stair/west door; waits 0/15/30/45 seconds inside the active target floor, visible-actor observation at door up to 45 seconds." if inside_wait else "Side entry, medical west door / electronics west stair and west door; departure delays 0/15/30/45 seconds, real visible-actor observation up to 45 seconds, walk to search then run to northwest extraction.","enemy_positions_used_for_input":"Only same-zone can_observe-visible actor positions, no hidden coordinates or route phase knowledge.","observation_distance":130,"clear_seconds":2,"human_success_rate":false,"game_rules_modified":false},"  "))
func verify():
	alternate=true
	inside_wait=OS.get_cmdline_user_args().has("--inside")
	physics_frame.connect(observe)
	for route in ["medical","electronics"]:
		for delay in [0,15,30,45]:await run_window(route,delay)
	print("SCHOOL PATROL WINDOWS: ",checks," invariants; failed=",invariant_failures)
	quit(1 if invariant_failures else 0)
