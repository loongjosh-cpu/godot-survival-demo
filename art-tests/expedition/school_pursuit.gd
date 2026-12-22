extends Node
## Knowledge belongs to the enemy instance. Unseen player coordinates are never goals.
var arena
var records: Dictionary={}
var claims: Dictionary={}

func zone_of(enemy) -> int:
	var index: int=arena.zombies.find(enemy)
	return int(arena.enemy_floors[index]) if index>=0 else -1

func remember(enemy,point: Vector2,zone: int) -> Dictionary:
	var key: int=enemy.get_instance_id()
	if not records.has(key):records[key]={"actor":enemy,"point":point,"zone":zone,"clue":-1,"points":[],"cursor":0,"door":-1,"door_time":0.0,"closing":false,"close_after":-1,"entry_sign":0.0}
	var record: Dictionary=records[key]
	record.point=point;record.zone=zone;record.clue=-1;record.points=[];record.cursor=0
	return record

func update_memory(enemy,delta: float) -> bool:
	if enemy.kind!="swift" or arena.phase!="field":return false
	var key: int=enemy.get_instance_id();var zone:=zone_of(enemy)
	if enemy.health<=0 or arena.health<=0:
		discard(key);return false
	if records.has(key):restore_local_door(records[key],key,enemy,zone)
	if arena.enemy_sees_player(enemy):
		remember(enemy,arena.player.position,zone)
		enemy.last_seen=arena.player.position;enemy.search_time=enemy.TARGET_MEMORY
		if enemy.state!="attack":enemy.state="chase"
		return true
	if not records.has(key):return false
	var record: Dictionary=records[key]
	# A timer is not evidence that the target stopped existing.
	enemy.search_time=enemy.TARGET_MEMORY
	if enemy.state!="attack":enemy.state="search"
	if arena.traps.lure_target(enemy.position,"field",zone).is_empty():enemy.last_seen=goal(record,enemy.position)
	return true

func restore_local_door(record: Dictionary,key: int,enemy,zone: int) -> void:
	if record.door<0 or zone!=arena.current_floor:return
	var entry: Dictionary=arena.doors.entries[record.door]
	if entry.actor==null and arena.doors.begin(record.door,enemy):entry.elapsed=record.door_time
	release_door(record,key)

func goal(record: Dictionary,position: Vector2) -> Vector2:
	if record.clue>=0:return arena.portals[record.clue].position
	if record.points.is_empty():
		if position.distance_to(record.point)>8:return record.point
		record.points=search_points(record.zone,record.point)
		record.cursor=0
	if record.points.is_empty():return record.point
	var target: Vector2=record.points[record.cursor]
	if position.distance_to(target)<=8:
		record.cursor=(int(record.cursor)+1)%record.points.size();target=record.points[record.cursor]
	return target

func search_points(zone: int,point: Vector2) -> Array:
	var rooms: Array=arena.Layout.rooms(zone);var chosen: Array=[];var points: Array=[]
	for i in range(rooms.size()):
		if rooms[i].rect.has_point(point):chosen.append(i);break
	var seed: Array=chosen.duplicate()
	var available: Array=arena.Layout.door_specs(zone)
	var adjacent: Array=[]
	if seed.is_empty():
		for spec in available:
			var center: Vector2=spec.rect.get_center();var normal:=Vector2.DOWN if spec.rect.size.x>spec.rect.size.y else Vector2.RIGHT
			if line_clear(point,center+normal*24,zone,false) or line_clear(point,center-normal*24,zone,false):adjacent.append(spec)
		adjacent.sort_custom(func(a,b):return a.rect.get_center().distance_squared_to(point)<b.rect.get_center().distance_squared_to(point))
		if adjacent.size()>2:adjacent.resize(2)
	for spec in available:
		var center: Vector2=spec.rect.get_center();var normal:=Vector2.DOWN if spec.rect.size.x>spec.rect.size.y else Vector2.RIGHT
		var sides: Array=[center+normal*24,center-normal*24]
		var touches:=false
		for i in seed:
			for side in sides:
				if rooms[i].rect.has_point(side):touches=true
		if seed.is_empty() and adjacent.has(spec):touches=true
		if not touches:continue
		for side in sides:
			add_point(points,zone,side)
			for i in range(rooms.size()):
				if rooms[i].rect.has_point(side) and not chosen.has(i):chosen.append(i)
	for i in chosen:
		var rect: Rect2=rooms[i].rect.grow(-24)
		for fraction in [Vector2(.25,.25),Vector2(.75,.25),Vector2(.75,.75),Vector2(.25,.75)]:
			add_point(points,zone,rect.position+rect.size*fraction,rect)
	if seed.is_empty():
		for offset in [Vector2(-96,0),Vector2(96,0),Vector2(0,-96),Vector2(0,96)]:
			if line_clear(point,point+offset,zone,false):add_point(points,zone,point+offset)
	add_point(points,zone,point)
	return points

func add_point(points: Array,zone: int,point: Vector2,within:=Rect2()) -> void:
	var grid: AStarGrid2D=arena.static_navigation(zone);var cell: Vector2i=arena.nearest_cell(grid,point)
	if cell.x<0:return
	var target:=Vector2(cell.x*24+12,cell.y*24+12)
	if within.has_area() and not within.has_point(target):return
	for old in points:
		if old.distance_to(target)<16:return
	points.append(target)

func observers(index: int) -> Array:
	var result: Array=[]
	if index<0 or index>=arena.portals.size():return result
	for enemy in arena.zombies:
		if enemy.kind=="swift" and enemy.health>0 and arena.enemy_sees_player(enemy):result.append(enemy)
	return result

func record_crossing(index: int,observers_list: Array) -> void:
	var portal: Dictionary=arena.portals[index]
	for enemy in observers_list:
		var record:=remember(enemy,portal.position,portal.floor)
		record.clue=index;enemy.last_seen=portal.position;enemy.search_time=enemy.TARGET_MEMORY
		if enemy.state!="attack":enemy.state="search"

func capture_operations() -> Array:
	var result: Array=[]
	for i in range(arena.doors.entries.size()):
		var entry: Dictionary=arena.doors.entries[i]
		if entry.actor!=null and records.has(entry.actor.get_instance_id()):result.append({"key":entry.actor.get_instance_id(),"door":i,"elapsed":entry.elapsed,"closing":entry.closing})
	return result

func handoff_operations(operations: Array) -> void:
	for operation in operations:
		if not records.has(operation.key):continue
		var entry: Dictionary=arena.doors.entries[operation.door];var record: Dictionary=records[operation.key]
		if entry.actor!=record.actor:continue
		if claims.has(operation.door) and claims[operation.door]!=operation.key:
			var old_key: int=claims[operation.door]
			if records.has(old_key):release_door(records[old_key],old_key)
		entry.actor=null;entry.elapsed=0.0;entry.close_after=null
		record.door=operation.door;record.door_time=operation.elapsed;record.closing=operation.closing;claims[operation.door]=operation.key

func after_step(enemy) -> void:
	var key: int=enemy.get_instance_id()
	if enemy.health<=0:discard(key);return
	if not records.has(key) or enemy.state=="attack":return
	var record: Dictionary=records[key]
	if record.clue<0 or not arena.traps.lure_target(enemy.position,"field",zone_of(enemy)).is_empty():return
	var portal: Dictionary=arena.portals[record.clue]
	if zone_of(enemy)!=portal.floor or enemy.position.distance_to(portal.position)>30:return
	var landing:=landing_point(portal.to,portal.arrival,enemy)
	if landing==Vector2.INF:return
	release_door(record,key)
	for entry in arena.doors.entries:
		if entry.actor==enemy:entry.actor=null;entry.elapsed=0.0
		if entry.close_after==enemy:entry.close_after=null
	var index: int=arena.zombies.find(enemy);arena.enemy_floors[index]=int(portal.to)
	enemy.position=landing;enemy.velocity=Vector2.ZERO;enemy.collision_layer=0;enemy.collision_mask=0
	# The observed destination is evidence; later player movement is not.
	record.point=portal.arrival;record.zone=portal.to;record.clue=-1;record.points=[];record.cursor=0
	enemy.last_seen=portal.arrival;enemy.state="search"
	arena.call_deferred("apply_floor")

func landing_point(zone: int,origin: Vector2,enemy) -> Vector2:
	for offset in [Vector2.ZERO,Vector2(24,0),Vector2(-24,0),Vector2(0,24),Vector2(0,-24),Vector2(24,24),Vector2(-24,-24)]:
		var point: Vector2=origin+offset
		if not point_clear(point,zone) or not line_clear(origin,point,zone,true):continue
		if zone==arena.current_floor and point.distance_to(arena.player.position)<16:continue
		var safe:=true
		for i in range(arena.zombies.size()):
			var other=arena.zombies[i]
			if other!=enemy and other.health>0 and arena.enemy_floors[i]==zone and point.distance_to(other.position)<16:safe=false;break
		if safe:return point
	return Vector2.INF

func point_clear(point: Vector2,zone: int) -> bool:
	if not Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[zone])).grow(-7).has_point(point):return false
	for shape in arena.floor_walls[zone]:
		if shape.grow(7).has_point(point):return false
	for entry in arena.doors.entries:
		if entry.floor==zone and not entry.open and entry.rect.grow(7).has_point(point):return false
	return true

func line_clear(a: Vector2,b: Vector2,zone: int,with_doors: bool) -> bool:
	for shape in arena.floor_walls[zone]:
		if arena.room_visibility.intersects(shape.grow(7),a,b):return false
	if with_doors:
		for entry in arena.doors.entries:
			if entry.floor==zone and not entry.open and arena.room_visibility.intersects(entry.rect.grow(7),a,b):return false
	return true

func _physics_process(delta: float) -> void:
	if get_tree().paused:return
	if arena.phase!="field" or arena.health<=0:clear();return
	for key in records.keys():
		var record: Dictionary=records[key];var enemy=record.actor
		if not is_instance_valid(enemy) or enemy.health<=0:discard(key);continue
		if zone_of(enemy)==arena.current_floor:continue
		var remaining:=delta
		while remaining>0.000001 and records.has(key) and enemy.health>0 and zone_of(enemy)!=arena.current_floor:
			var step:=minf(remaining,1.0/30.0);offscreen_step(record,step);remaining-=step
		if enemy.health<=0:discard(key)

func offscreen_step(record: Dictionary,delta: float) -> void:
	var enemy=record.actor;var zone:=zone_of(enemy);var key: int=enemy.get_instance_id()
	if enemy.state=="attack":
		enemy.timer+=delta
		if enemy.timer>=float(enemy.stats.wind)+float(enemy.stats.active)+float(enemy.stats.recover):enemy.state="search"
		return
	var lure: Dictionary=arena.traps.lure_target(enemy.position,"field",zone)
	var target: Vector2=lure.point if not lure.is_empty() else goal(record,enemy.position)
	enemy.last_seen=target;enemy.state="search";enemy.search_time=enemy.TARGET_MEMORY
	if record.door>=0:
		finish_door(record,delta,key);return
	if record.close_after>=0:
		var previous: Dictionary=arena.doors.entries[record.close_after]
		var normal:=Vector2.DOWN if previous.rect.size.x>previous.rect.size.y else Vector2.RIGHT
		var offset: Vector2=enemy.position-previous.rect.get_center()
		if previous.floor!=zone or not previous.open or offset.length()>60:record.close_after=-1
		elif offset.dot(normal)*float(record.entry_sign)<0 and absf(offset.dot(normal))>=23 and offset.length()<=36:
			if door_clear(previous) and not claims.has(record.close_after):
				record.door=record.close_after;record.door_time=0.0;record.closing=true;claims[record.door]=key
				record.close_after=-1;return
	if enemy.position.distance_to(target)<=8:after_step(enemy);return
	var grid: AStarGrid2D=arena.static_navigation(zone)
	var begin: Vector2i=arena.nearest_cell(grid,enemy.position);var end: Vector2i=arena.nearest_cell(grid,target)
	if begin.x<0 or end.x<0:return
	var path: PackedVector2Array=grid.get_point_path(begin,end)
	if path.is_empty():return
	path[0]=enemy.position;path[path.size()-1]=target
	for step in range(1,path.size()):
		for i in range(arena.doors.entries.size()):
			var entry: Dictionary=arena.doors.entries[i]
			if entry.floor!=zone or entry.open:continue
			if not arena.room_visibility.intersects(entry.rect.grow(7),path[step-1],path[step]):continue
			var approach: Vector2=arena.doors.approach(i,enemy.position)
			if enemy.position.distance_to(entry.rect.get_center())<=56 and line_clear(enemy.position,approach,zone,false):
				if not claims.has(i) or claims[i]==key:record.door=i;record.door_time=0.0;record.closing=false;claims[i]=key
				return
			move_offscreen(enemy,approach,zone,delta);return
	move_offscreen(enemy,target,zone,delta)
	if enemy.health>0:after_step(enemy)

func move_offscreen(enemy,target: Vector2,zone: int,delta: float) -> void:
	var destination:=target
	if not line_clear(enemy.position,target,zone,true):
		var grid: AStarGrid2D=arena.static_navigation(zone);var begin: Vector2i=arena.nearest_cell(grid,enemy.position);var end: Vector2i=arena.nearest_cell(grid,target)
		if begin.x<0 or end.x<0:return
		var path: PackedVector2Array=grid.get_point_path(begin,end)
		if path.size()<2:return
		destination=path[1]
	var before: Vector2=enemy.position
	var speed: float=enemy.stats.speed*(1.0 if not arena.traps.lure_target(before,"field",zone).is_empty() else 65.0/75.0)
	var point: Vector2=before.move_toward(destination,speed*delta)
	if not point_clear(point,zone) or not line_clear(before,point,zone,true):return
	if not actor_clear(point,zone,enemy):
		var heading:=before.direction_to(destination);var sideways:=Vector2(-heading.y,heading.x);var found:=false
		for side in [1.0,-1.0]:
			var alternative: Vector2=before+(heading*.45+sideways*side).normalized()*minf(speed*delta,before.distance_to(destination))
			if point_clear(alternative,zone) and line_clear(before,alternative,zone,true) and actor_clear(alternative,zone,enemy):point=alternative;found=true;break
		if not found:return
	enemy.position=point;enemy.velocity=before.direction_to(point)*speed
	if point!=before:
		enemy.facing=arena.cardinal(point-before);enemy.animation_time+=before.distance_to(point)/75.0
	arena.traps.scan_actor(enemy,"field",zone,before,point)

func finish_door(record: Dictionary,delta: float,key: int) -> void:
	var entry: Dictionary=arena.doors.entries[record.door]
	if entry.actor!=null or entry.floor!=zone_of(record.actor):release_door(record,key);return
	if record.actor.position.distance_to(entry.rect.get_center())>60:release_door(record,key);return
	if record.closing and not door_clear(entry):release_door(record,key);return
	record.door_time+=delta
	if record.door_time+0.000001<arena.doors.ACTION_TIME:return
	entry.open=not record.closing
	if entry.open:
		record.close_after=record.door
		var normal:=Vector2.DOWN if entry.rect.size.x>entry.rect.size.y else Vector2.RIGHT
		record.entry_sign=signf((record.actor.position-entry.rect.get_center()).dot(normal))
	release_door(record,key)

func actor_clear(point: Vector2,zone: int,enemy) -> bool:
	for i in range(arena.zombies.size()):
		var other=arena.zombies[i]
		if other!=enemy and other.health>0 and arena.enemy_floors[i]==zone and point.distance_to(other.position)<14:return false
	return true

func door_clear(entry: Dictionary) -> bool:
	if entry.floor==arena.current_floor and entry.rect.grow(8).has_point(arena.player.position):return false
	for i in range(arena.zombies.size()):
		if arena.enemy_floors[i]==entry.floor and arena.zombies[i].health>0 and entry.rect.grow(8).has_point(arena.zombies[i].position):return false
	return true

func release_door(record: Dictionary,key: int) -> void:
	if record.door>=0 and claims.get(record.door,-1)==key:claims.erase(record.door)
	record.door=-1;record.door_time=0.0

func discard(key: int) -> void:
	if records.has(key):release_door(records[key],key);records.erase(key)

func clear() -> void:
	for key in records.keys():
		var enemy=records[key].actor
		if is_instance_valid(enemy) and enemy.health>0:
			# Do not send a migrated actor toward coordinates belonging to its old floor.
			var zone:=zone_of(enemy);var route:=PackedVector2Array()
			var closest:=INF
			for spec in arena.Layout.level(zone).patrols:
				if spec.kind!=enemy.kind:continue
				var distance: float=enemy.position.distance_squared_to(Vector2(spec.points[0][0],spec.points[0][1]))
				if distance<closest:
					closest=distance;route.clear()
					for point in spec.points:route.append(Vector2(point[0],point[1]))
			if route.size()<2:
				route.append(enemy.position)
				for point in search_points(zone,enemy.position):route.append(point)
			enemy.patrol_route.configure(route,3.0);enemy.home=enemy.position;enemy.search_time=0.0;enemy.state="idle"
		discard(key)
