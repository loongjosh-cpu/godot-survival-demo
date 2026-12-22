extends SceneTree
## Continuous traversal through production movement/physics and door/portal interactions.
## Actors are frozen/noncolliding in this fixture; combat pressure is tested separately.
var arena
var checks:=0
var failures:=0
var records: Array=[]
var visited_portals: Array[int]=[]
var visited_containers: Array[String]=[]
var geometry: String
var initial_inventory: Array
var trip: Dictionary
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func isolate_actors():
	arena.field_pursuit.set_physics_process(false)
	for actor in arena.zombies:
		actor.set_physics_process(false);actor.collision_layer=0;actor.collision_mask=0
func setup(label: String):
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;arena.school_loot.rng.seed=11102026;arena.deploy();isolate_actors()
	geometry=JSON.stringify(arena.Layout.DATA.data);initial_inventory=arena.containers.duplicate(true)
	trip={"label":label,"legs":[],"doors":0,"searches":0,"locked":[],"trace":[],"pickup":{},"actor_isolation":true}
	check(arena.phase=="field" and arena.current_floor==0,"real departure "+label)
	await physics_frame
func sample_trace():
	var point: Vector2=arena.player.position
	if not trip.trace.is_empty():
		var previous: Array=trip.trace[-1]
		if previous[0]==arena.current_floor and point.distance_to(Vector2(previous[1],previous[2]))<12:return
	trip.trace.append([arena.current_floor,snappedf(point.x,.1),snappedf(point.y,.1)])
func click_world(point: Vector2):
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
	event.position=arena.get_canvas_transform()*point
	arena._unhandled_input(event)
func wait_door(index: int) -> bool:
	print("DRIVER DOOR: ",index," from=",arena.player.position," rect=",arena.doors.entries[index].rect)
	click_world(arena.doors.entries[index].rect.get_center())
	var still:=0;var previous: Vector2=arena.player.position
	for frame in range(7200):
		await physics_frame
		sample_trace()
		if arena.phase!="field":return false
		if arena.doors.entries[index].open:trip.doors+=1;return true
		still=still+1 if arena.player.position.distance_squared_to(previous)<.001 and arena.doors.operation(arena.player)<0 else 0
		previous=arena.player.position
		if still>180:break
		if frame>180 and arena.intent=="" and arena.doors.operation(arena.player)<0:break
	printerr("DOOR STALL: ",index," position=",arena.player.position," target=",arena.doors.approach(index,arena.player.position))
	var raw:=Vector2i(arena.player.position/24)
	printerr("PLAYER NAV: cell=",raw," solid=",arena.navigation.is_point_solid(raw)," nearest=",arena.nearest_cell(arena.navigation,arena.player.position)," intent=",arena.intent)
	printerr("PATH: ",arena.navigation.get_point_path(raw,Vector2i(arena.destination/24)).slice(0,6)," velocity=",arena.player.velocity)
	printerr("DESTINATION: ",arena.destination," end_solid=",arena.navigation.is_point_solid(Vector2i(arena.destination/24)))
	for j in range(arena.doors.entries.size()):
		if arena.doors.entries[j].floor==arena.current_floor:printerr("D ",j," open=",arena.doors.entries[j].open)
	for c in range(arena.player.get_slide_collision_count()):printerr("HIT: ",arena.player.get_slide_collision(c).get_collider().global_position)
	return false
func walk(goal: Vector2,label: String) -> bool:
	var start: Vector2=arena.player.position
	var elapsed: float=arena.map_elapsed
	# The driver chooses the next closed door on an open-door planning path, as a player would.
	# Production click handling, path_direction and move_and_slide perform all movement.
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
	arena.cancel_command();arena.destination=goal;arena.intent="move"
	var last: Vector2=arena.player.position;var stalled:=0
	for frame in range(15000):
		await physics_frame
		sample_trace()
		if arena.phase!="field":return false
		if arena.player.position.distance_to(goal)<=5:
			arena.cancel_command();arena.player.velocity=Vector2.ZERO
			trip.legs.append({"label":label,"zone":arena.current_floor,"from":[start.x,start.y],"to":[goal.x,goal.y],"seconds":arena.map_elapsed-elapsed})
			return true
		stalled=stalled+1 if arena.player.position.distance_squared_to(last)<.001 else 0
		last=arena.player.position
		if stalled>180:break
	printerr("WALK STALL: ",label," zone=",arena.current_floor," position=",arena.player.position," goal=",goal," intent=",arena.intent)
	return false
func portal(to: int,side: int=0) -> bool:
	var matches: Array[int]=[]
	for i in range(arena.portals.size()):
		if arena.portals[i].floor==arena.current_floor and arena.portals[i].to==to:matches.append(i)
	if matches.size()<=side:return false
	var index: int=matches[side];var entry: Dictionary=arena.portals[index]
	if not await walk(entry.position,entry.name):check(false,"walk to portal "+str(index));return false
	var key:=InputEventKey.new();key.physical_keycode=KEY_E;key.pressed=true
	arena._unhandled_input(key)
	check(arena.current_floor==to,"walk and E portal "+str(index))
	if arena.current_floor!=to:return false
	visited_portals.append(index);isolate_actors();await physics_frame
	return true
func visit(id: String) -> bool:
	var index: int=-1
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:index=i;break
	if index<0:return false
	var point: Vector2=arena.container_position(index)+Vector2(0,18)
	if not await walk(point,"container "+id):check(false,"walk to "+id);return false
	visited_containers.append(id)
	check(arena.can_observe(arena.container_position(index)) and arena.container_access_line(index),"continuous visible approach "+id)
	if arena.container_gates.locked(index):
		trip.locked.append(id);check(arena.containers[index].progress==initial_inventory[index].progress,"locked container not bypassed "+id);return true
	arena.begin_search(index)
	for frame in range(600):
		await physics_frame
		# The terminal page also opens a menu; it is not a completed loot session.
		if arena.phase!="field":return false
		if arena.ui.menu_open:break
	check(arena.ui.menu_open and arena.ui.loot_container==index,"real search session "+id)
	if not arena.ui.menu_open or arena.ui.loot_container!=index:return false
	var elapsed: float=arena.map_elapsed
	for frame in range(8):await process_frame
	if arena.phase!="field":return false
	check(paused and arena.map_elapsed==elapsed,"container pauses trip clock "+id)
	if trip.pickup.is_empty() and not arena.current_grid().entries.is_empty():
		var item: String=arena.current_grid().entries[0].id
		var before: int=owned_total(item);var bag_count: int=arena.bag.count(item)
		var source_count: int=int(arena.containers[index].loot.get(item,0))
		var moved: bool=arena.transfer_from_store(item,Vector2i(-1,-1),1)
		check(moved and arena.bag.count(item)==bag_count+1 and int(arena.containers[index].loot.get(item,0))==source_count-1,"take one actual existing item "+id)
		if not moved:return false
		trip.pickup={"container":id,"item":item,"quantity":1,"owned_before":before}
		# Only this verified transfer is expected to change the source inventory.
		initial_inventory[index].loot[item]=source_count-1
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause();trip.searches+=1
	return true
func owned_total(id: String) -> int:
	var total: int=arena.bag.count(id)+int(arena.stash.get(id,0))
	for entry in arena.containers:total+=int(entry.loot.get(id,0))
	return total
func finish() -> bool:
	if not await walk(arena.exits[0],"south extraction"):check(false,"walk to extraction");return false
	var elapsed: float=arena.map_elapsed
	for frame in range(360):
		await physics_frame
		if arena.phase!="field":break
	check(arena.phase=="home" and arena.completed_trips==1,"real five-second extraction "+trip.label)
	check(elapsed<arena.SEARCH_LIMIT,"route finishes before search cutoff "+trip.label)
	check(JSON.stringify(arena.Layout.DATA.data)==geometry,"source geometry and patrols unchanged "+trip.label)
	var same_loot:=true
	for i in range(arena.containers.size()):same_loot=same_loot and arena.containers[i].loot==initial_inventory[i].loot
	check(same_loot and not arena.persistence_enabled,"only verified pickup changes source loot; persistence stays off "+trip.label)
	if not trip.pickup.is_empty():check(owned_total(trip.pickup.item)==trip.pickup.owned_before,"pickup and return preserve total items "+trip.label)
	trip.seconds_before_extract=elapsed;records.append(trip.duplicate(true))
	arena.free();paused=false;await process_frame
	return true
func verify():
	await setup("materials and medical")
	if not await portal(1):return fail_end()
	for id in ["C01","C04","C05","C06","C08"]:
		if not await visit(id):return fail_end()
	if not await portal(0,1):return fail_end()
	if not await portal(1,1):return fail_end()
	if not await portal(0):return fail_end()
	if not await finish():return fail_end()
	await setup("upper floors both stair shafts")
	if not await portal(1):return fail_end()
	for zone in [2,3,4]:
		if not await portal(zone):return fail_end()
		var ids: Array=["C09","C10","C11","C12"] if zone==2 else ["C03","C15","C13","C07"] if zone==3 else ["C02","C14","C16"]
		for id in ids:
			if not await visit(id):return fail_end()
	for zone in [3,2,1]:
		if not await portal(zone,1):return fail_end()
	for zone in [2,3,4]:
		if not await portal(zone,1):return fail_end()
	for zone in [3,2,1]:
		if not await portal(zone):return fail_end()
	if not await portal(0):return fail_end()
	if not await finish():return fail_end()
	await setup("annex loop")
	for zone in [8,7,5,6]:
		if not await portal(zone):return fail_end()
		var ids: Array=["S06"] if zone==8 else ["S05"] if zone==7 else ["S01","S02"] if zone==5 else ["S03","S04"]
		for id in ids:
			if not await visit(id):return fail_end()
		if not await portal(0,1 if zone in [5,6] else 0):return fail_end()
		if zone in [5,6]:
			if not await portal(zone,1):return fail_end()
			if not await portal(0):return fail_end()
	if not await finish():return fail_end()
	var unique: Dictionary={}
	for index in visited_portals:unique[index]=true
	check(unique.size()==28,"all 28 directed portals traversed continuously")
	check(visited_containers.size()==22,"all 22 container approaches reached continuously")
	save_result();print("SCHOOL JOURNEYS: ",checks," checks; failed=",failures);quit(1 if failures else 0)
func save_result():
	var file:=FileAccess.open("res://evidence/school-journeys.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"trips":records,"visited_portals":visited_portals,"visited_containers":visited_containers,"combat_pressure_validated":false},"  "))
func fail_end():
	check(false,"journey aborted; see first stalled interaction")
	save_result()
	if is_instance_valid(arena):arena.free()
	paused=false;quit(1)
