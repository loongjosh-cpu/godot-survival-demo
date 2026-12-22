extends "res://expedition/school_run.gd"
## E geometry in a separate runtime scene; legacy school remains a regression fixture.
var open_navigation: Dictionary={}
var field_pursuit
var sample_art
var ground_art
var common_art
var annex_art
var campus_art
var fourth_floor_art
var third_floor_art
var second_floor_art
var school_loot
var school_enemies

func _init() -> void:
	Layout=preload("res://expedition/school_demo_layout.gd")
	FLOOR_NAMES=[];floor_sizes=[]
	for entry in Layout.DATA.data.levels:
		FLOOR_NAMES.append(entry.name);floor_sizes.append(Vector2i(entry.size[0],entry.size[1]))

func _build_walls() -> void:
	for index in range(floor_sizes.size()):
		floor_walls.append(Layout.walls(index))
		var root_node:=Node2D.new();root_node.name="SchoolZone%d"%index;add_child(root_node);floor_roots.append(root_node)
		var bodies: Array=[];var size: Vector2i=floor_sizes[index]
		for shape in floor_walls[index]+[Rect2(-24,-24,size.x+48,24),Rect2(-24,size.y,size.x+48,24),Rect2(-24,0,24,size.y),Rect2(size.x,0,24,size.y)]:
			var body:=StaticBody2D.new();body.collision_mask=0;body.position=shape.get_center()
			var collision:=CollisionShape2D.new();var box:=RectangleShape2D.new();box.size=shape.size;collision.shape=box
			body.add_child(collision);root_node.add_child(body);bodies.append(body)
		floor_bodies.append(bodies)
	walls.assign(floor_walls[0])
	# First two preserve the main entry/exit pair, then the second school entrance.
	link(0,Vector2(2496,1236),1,Vector2(768,1008),"进入教学楼")
	link(1,Vector2(768,1032),0,Vector2(2496,1272),"返回校园")
	link(0,Vector2(1692,768),1,Vector2(48,624),"维修间侧门")
	link(1,Vector2(24,624),0,Vector2(1656,768),"返回后勤通路")
	for floor_index in range(1,4):
		for point in [Vector2(96,336),Vector2(1440,768)]:
			var down_point: Vector2=point+Vector2(72 if point.x<768 else -72,0)
			link(floor_index,point,floor_index+1,down_point+Vector2(0,24),"上楼至%dF"%(floor_index+1))
			link(floor_index+1,down_point,floor_index,point+Vector2(0,24),"下楼至%dF"%floor_index)
	# Annex entries correspond to the same exterior facade and exact interior size.
	link(0,Vector2(864,1188),5,Vector2(840,936),"进入食堂")
	link(5,Vector2(840,960),0,Vector2(864,1224),"返回校园")
	link(0,Vector2(1332,648),5,Vector2(1236,480),"食堂后勤门")
	link(5,Vector2(1248,480),0,Vector2(1368,648),"返回后勤通路")
	link(0,Vector2(3420,864),6,Vector2(480,708),"进入体育馆")
	link(6,Vector2(468,708),0,Vector2(3384,864),"返回校园")
	link(0,Vector2(3960,1404),6,Vector2(954,1176),"体育馆南门")
	link(6,Vector2(954,1188),0,Vector2(3960,1440),"返回体育区")
	link(0,Vector2(972,2664),7,Vector2(528,180),"进入门卫室")
	link(7,Vector2(552,180),0,Vector2(1008,2664),"返回校园")
	link(0,Vector2(720,2484),8,Vector2(360,600),"进入维修小屋")
	link(8,Vector2(360,624),0,Vector2(768,2484),"返回校园")
	apply_geometry()

func link(from: int,point: Vector2,to: int,arrival: Vector2,title: String) -> void:
	var area:=Area2D.new();area.position=point;area.collision_layer=0;area.collision_mask=2
	var shape:=CircleShape2D.new();shape.radius=30;var collision:=CollisionShape2D.new();collision.shape=shape;area.add_child(collision)
	floor_roots[from].add_child(area)
	portals.append({"floor":from,"position":point,"to":to,"arrival":arrival,"name":title,"mark":"E","area":area})

func build_school_art() -> void:
	ground_art=load("res://expedition/school_demo_material_ground.gd").new();ground_art.arena=self;add_child(ground_art)
	common_art=load("res://expedition/school_demo_common_art.gd").new();common_art.arena=self;add_child(common_art)
	annex_art=load("res://expedition/school_demo_annex_art.gd").new();annex_art.arena=self;add_child(annex_art)
	campus_art=load("res://expedition/school_demo_material_campus.gd").new();campus_art.arena=self;add_child(campus_art)
	fourth_floor_art=load("res://expedition/school_demo_fourth_art.gd").new();fourth_floor_art.arena=self;add_child(fourth_floor_art)
	third_floor_art=load("res://expedition/school_demo_third_art.gd").new();third_floor_art.arena=self;add_child(third_floor_art)
	second_floor_art=load("res://expedition/school_demo_second_art.gd").new();second_floor_art.arena=self;add_child(second_floor_art)
	sample_art=load("res://expedition/school_demo_sample_art.gd").new();sample_art.arena=self;first_floor_art=sample_art;add_child(sample_art)
	wall_art=load("res://expedition/school_demo_wall_art.gd").new();wall_art.arena=self;add_child(wall_art)
	doors=load("res://expedition/school_doors.gd").new();doors.arena=self;add_child(doors)
	room_visibility=load("res://expedition/school_demo_visibility.gd").new();room_visibility.arena=self;add_child(room_visibility)
	container_appearance=load("res://expedition/container_appearance.gd").new();container_appearance.arena=self;add_child(container_appearance)

func populate_school_drops() -> void:
	pass # Old positional test drops do not migrate into the new campus.

func _ready() -> void:
	super._ready()
	var index:=0
	for zone in range(floor_sizes.size()):
		for spec in Layout.level(zone).patrols:
			var enemy=zombies[index];var route:=PackedVector2Array()
			for value in spec.points:route.append(Vector2(value[0],value[1]))
			enemy.patrol_route.configure(route,3.0)
			var phase_offset: float=(index+1)*7.3+(9 if zone==1 else 6 if zone==2 else 0)*(index%4+1)*2.1
			for attempt in range(256):
				place_patrol(enemy,phase_offset+attempt*0.5)
				if patrol_start_clear(enemy,zone,index):break
			assert(patrol_start_clear(enemy,zone,index),"No safe unique patrol start")
			index+=1
	field_pursuit=load("res://expedition/school_pursuit.gd").new();field_pursuit.arena=self;add_child(field_pursuit)
	school_loot=load("res://expedition/school_loot.gd").new();school_loot.arena=self
	school_enemies=load("res://expedition/school_enemy_lifecycle.gd").new();school_enemies.configure(self)
	apply_floor()

func patrol_start_clear(enemy,zone: int,index: int) -> bool:
	for shape in floor_walls[zone]:
		if shape.grow(8).has_point(enemy.position):return false
	for entry in doors.entries:
		if entry.floor==zone and not entry.open and entry.rect.grow(8).has_point(enemy.position):return false
	for i in range(index):
		if enemy_floors[i]==zone and zombies[i].position.distance_to(enemy.position)<18:return false
	return true

func place_patrol(enemy,elapsed: float) -> void:
	var route=enemy.patrol_route;var path: PackedVector2Array=route.points;var travel:=0.0;var speed: float=enemy.stats.speed
	for i in range(1,path.size()):travel+=path[i-1].distance_to(path[i])/speed
	var time:=fmod(elapsed,2.0*travel+6.0)
	var forward:=time<travel+3.0
	if not forward:time-=travel+3.0
	var ordered: PackedVector2Array=path.duplicate()
	if not forward:ordered.reverse()
	for i in range(1,ordered.size()):
		var duration:=ordered[i-1].distance_to(ordered[i])/speed
		if time<duration:
			enemy.position=ordered[i-1].lerp(ordered[i],time/duration)
			route.direction=1 if forward else -1;route.cursor=i if forward else path.size()-1-i
			enemy.home=path[0];return
		time-=duration
	enemy.position=ordered[-1];enemy.home=path[0];route.direction=-1 if forward else 1
	route.cursor=path.size()-2 if forward else 1;route.wait_left=maxf(0,3.0-time)

func apply_floor() -> void:
	super.apply_floor()
	if second_floor_art!=null:second_floor_art.refresh()
	if third_floor_art!=null:third_floor_art.refresh()
	if fourth_floor_art!=null:fourth_floor_art.refresh()
	if campus_art!=null:campus_art.refresh()
	if annex_art!=null:annex_art.refresh()
	if common_art!=null:common_art.refresh()
	if ground_art!=null:ground_art.refresh()
	if school_ready:exits.assign([Vector2(2520,3096),Vector2(432,72)] if current_floor==0 else [])

func apply_geometry() -> void:
	super.apply_geometry()
	# North-wall artwork projects above y=0; this is camera padding, not walkable space.
	if current_floor>=1 and current_floor<=4:camera.limit_top=-64

func deploy() -> void:
	super.deploy()
	if phase=="field":player.position=Vector2(2520,3024);camera.reset_smoothing();publish_presentation()

func static_navigation(zone: int = -1) -> AStarGrid2D:
	if zone<0:zone=current_floor
	if open_navigation.has(zone):return open_navigation[zone]
	var grid:=AStarGrid2D.new();var size: Vector2i=floor_sizes[zone]
	grid.region=Rect2i(0,0,ceili(size.x/24.0),ceili(size.y/24.0));grid.cell_size=Vector2(24,24);grid.offset=Vector2(12,12)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER;grid.update()
	for y in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			var point:=Vector2(x*24+12,y*24+12)
			for shape in floor_walls[zone]:
				if shape.grow(7).has_point(point):grid.set_point_solid(Vector2i(x,y),true);break
	open_navigation[zone]=grid;return grid

func player_clear_path(a: Vector2,b: Vector2) -> bool:
	# Navigation cells are sampled at their centres; the real actor has a seven-pixel radius.
	for shape in walls:
		if room_visibility.intersects(shape.grow(6.9),a,b):return false
	return true

func player_navigation_cell(point: Vector2) -> Vector2i:
	var raw:=Vector2i(point/24);var best:=Vector2i(-1,-1);var distance:=INF
	for y in range(raw.y-2,raw.y+3):
		for x in range(raw.x-2,raw.x+3):
			var cell:=Vector2i(x,y)
			if not navigation.is_in_boundsv(cell) or navigation.is_point_solid(cell):continue
			var center:=Vector2(x*24+12,y*24+12)
			var gap: float=point.distance_squared_to(center)
			if gap<distance and player_clear_path(point,center):distance=gap;best=cell
	return best

func path_direction(a: Vector2,b: Vector2) -> Vector2:
	if phase!="field":return super.path_direction(a,b)
	if player_clear_path(a,b):return a.direction_to(b)
	var start:=player_navigation_cell(a);var finish:=player_navigation_cell(b)
	if start.x<0 or finish.x<0:return Vector2.ZERO
	var path: PackedVector2Array=navigation.get_point_path(start,finish)
	if path.size()<2:return Vector2.ZERO
	if player_clear_path(a,path[1]):return a.direction_to(path[1])
	# Re-centre only when the next segment is obstructed, avoiding corner cuts and oscillation.
	if a.distance_to(path[0])>1 and player_clear_path(a,path[0]):return a.direction_to(path[0])
	return Vector2.ZERO

func enemy_path_direction(enemy,target: Vector2) -> Vector2:
	if doors.operation(enemy)>=0:return Vector2.ZERO
	if clear_line(enemy.position,target):return avoid_actor(enemy,enemy.position.direction_to(target))
	var grid:=static_navigation();var begin:=nearest_cell(grid,enemy.position);var end:=nearest_cell(grid,target)
	if begin.x<0 or end.x<0:return Vector2.ZERO
	var path: PackedVector2Array=grid.get_point_path(begin,end)
	if path.is_empty():return Vector2.ZERO
	path[0]=enemy.position;path[path.size()-1]=target
	for step in range(1,path.size()):
		for i in range(doors.entries.size()):
			var entry: Dictionary=doors.entries[i]
			if entry.floor!=current_floor or entry.open:continue
			if room_visibility.intersects(entry.rect.grow(4),path[step-1],path[step]):
				if doors.accessible(i,enemy):doors.begin(i,enemy);return Vector2.ZERO
				return move_to(enemy,doors.approach(i,enemy.position))
	return move_to(enemy,target)

func nearest_cell(grid: AStarGrid2D,point: Vector2) -> Vector2i:
	var cell:=Vector2i(point/24);var best:=Vector2i(-1,-1);var distance:=INF
	for y in range(cell.y-2,cell.y+3):
		for x in range(cell.x-2,cell.x+3):
			var candidate:=Vector2i(x,y)
			if not grid.is_in_boundsv(candidate) or grid.is_point_solid(candidate):continue
			var gap:=point.distance_squared_to(Vector2(x*24+12,y*24+12))
			if gap<distance:distance=gap;best=candidate
	return best

func move_to(enemy,target: Vector2) -> Vector2:
	if clear_line(enemy.position,target):return avoid_actor(enemy,enemy.position.direction_to(target))
	var begin:=nearest_cell(navigation,enemy.position);var end:=nearest_cell(navigation,target)
	if begin.x<0 or end.x<0:return Vector2.ZERO
	var path: PackedVector2Array=navigation.get_point_path(begin,end)
	var raw:=Vector2i(enemy.position/24)
	if not path.is_empty() and navigation.is_in_boundsv(raw) and navigation.is_point_solid(raw):
		if enemy.position.distance_to(path[0])>4 and clear_line(enemy.position,path[0]):return avoid_actor(enemy,enemy.position.direction_to(path[0]))
	if path.size()>1 and clear_line(enemy.position,path[1]):return avoid_actor(enemy,enemy.position.direction_to(path[1]))
	return Vector2.ZERO

func avoid_actor(enemy,direction: Vector2) -> Vector2:
	for i in range(zombies.size()):
		var other=zombies[i]
		if other==enemy or other.health<=0 or enemy_floors[i]!=current_floor:continue
		var offset: Vector2=other.position-enemy.position
		if offset.length()>30 or offset.dot(direction)<0:continue
		if absf(offset.cross(direction))>16:continue
		var lateral:=Vector2(-direction.y,direction.x)
		for side in [1.0,-1.0]:
			var steer: Vector2=(direction*0.45+lateral*side).normalized()
			if clear_line(enemy.position,enemy.position+steer*28):return steer
	return direction

func _draw() -> void:
	if phase!="field":return
	draw_rect(Rect2(Vector2.ZERO,Vector2(world_size)),Color("3a5149") if current_floor==0 else Color("596568"))
	for room in Layout.rooms(current_floor):draw_rect(room.rect,Color("68776e"))
	for item in Layout.furniture(current_floor):
		draw_rect(item.rect,Color("8e8b75"));draw_rect(item.rect,Color("bac0a8"),false,1)
	for shape in Layout.architectural_walls(current_floor):draw_rect(shape,Color("c0c2b1"))
	for entry in portals:
		if entry.floor!=current_floor:continue
		draw_rect(Rect2(entry.position-Vector2(18,12),Vector2(36,24)),Color("8ab5b0"),false,2)
		if player.position.distance_to(entry.position)<72:draw_string(ThemeDB.fallback_font,entry.position+Vector2(-8,-20),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	if current_floor==1:
		for shift in [Vector2(-24,0),Vector2(24,0),Vector2(0,-24),Vector2(0,24)]:draw_circle(Vector2(792,552)+shift,22,Color("83a76c"))
		draw_rect(Rect2(1158,426,12,36),Color("e8e5d2"));draw_rect(Rect2(1146,438,36,12),Color("e8e5d2"))
	elif current_floor==2:
		draw_rect(Rect2(624,552,144,24),Color("a0c9c5"),false,3)
		for x in [648,696,744]:draw_colored_polygon(PackedVector2Array([Vector2(x,554),Vector2(x-8,570),Vector2(x+8,570)]),Color("d9be72"))
	elif current_floor==3:
		for x in [96,120,144,168]:draw_rect(Rect2(x,480,12,48),Color("d2bc84"))
	elif current_floor==4:
		for x in [624,672,720]:
			draw_rect(Rect2(x,864,32,48),Color("d2bc84"),false,3);draw_circle(Vector2(x+16,880),7,Color("aba38c"))
	elif current_floor==0:
		clock_face(Vector2(2496,1164))
		for x in [540,600]:draw_rect(Rect2(x,240,18,96),Color("b7c0ba"))
		draw_rect(Rect2(3900,240,96,12),Color("dfddc9"));draw_arc(Vector2(3948,264),20,0,TAU,20,Color("e0bc78"),3)
	elif current_floor==5:
		for x in [360,408]:draw_rect(Rect2(x,120,18,72),Color("c9ccc2"))
	elif current_floor==6:
		draw_rect(Rect2(900,120,120,12),Color("e4dfc7"));draw_arc(Vector2(960,150),20,0,TAU,20,Color("dfbc7a"),3)
	elif current_floor==7:clock_face(Vector2(72,48))
	elif current_floor==8:
		draw_arc(Vector2(72,48),24,0,TAU,12,Color("d5c28d"),4);draw_line(Vector2(42,78),Vector2(102,18),Color("d5c28d"),4)

func clock_face(point: Vector2) -> void:
	draw_circle(point,20,Color("ded6b7"));draw_line(point,point+Vector2(0,-14),Color("394448"),2);draw_line(point,point+Vector2(12,8),Color("394448"),2)

func enemy_sees_player(enemy) -> bool:
	var index: int=zombies.find(enemy)
	return phase=="field" and health>0 and index>=0 and enemy_floors[index]==current_floor and enemy.position.distance_to(player.position)<=aggro_radius() and clear_line(enemy.position,player.position)

func update_pursuit_memory(enemy,delta: float) -> bool:
	return field_pursuit!=null and field_pursuit.update_memory(enemy,delta)

func after_pursuit_step(enemy) -> void:
	if field_pursuit!=null:field_pursuit.after_step(enemy)

func transition_portal(index: int) -> bool:
	if field_pursuit==null:return super.transition_portal(index)
	# Snapshot only observers that can actually see this crossing. Commit after success.
	var observers: Array=field_pursuit.observers(index)
	var operations: Array=field_pursuit.capture_operations()
	var success: bool=super.transition_portal(index)
	if success:
		field_pursuit.record_crossing(index,observers)
		field_pursuit.handoff_operations(operations)
	return success

func set_phase(value: String) -> void:
	if value!="field" and field_pursuit!=null:field_pursuit.clear()
	super.set_phase(value)
	if school_loot!=null:
		if value=="field":school_loot.enter()
		elif value=="home":school_loot.leave()
		else:school_loot.on_map=false
	if school_enemies!=null:
		if value=="field":school_enemies.enter()
		elif value=="home":school_enemies.leave()
		else:school_enemies.on_map=false

func school_enemy_died(actor) -> void:
	if school_enemies!=null:school_enemies.died(actor)

func extract() -> void:
	if phase=="field" and school_loot!=null:school_loot.leave()
	if phase=="field" and school_enemies!=null:school_enemies.leave()
	super.extract()

func advance_calendar(seconds: float,field:=false,energy_per_hour:=0.0,accelerated:=false) -> float:
	if school_loot==null:return super.advance_calendar(seconds,field,energy_per_hour,accelerated)
	school_loot.settle()
	if school_enemies!=null:school_enemies.settle()
	var remaining: float=maxf(0,seconds);var total:=0.0
	while remaining>0.000001 and phase!="ended":
		var boundary: float=school_loot.next_boundary()
		if school_enemies!=null:boundary=minf(boundary,school_enemies.next_boundary())
		var chunk: float=minf(remaining,boundary-world_time) if is_finite(boundary) else remaining
		var actual: float=super.advance_calendar(chunk,field,energy_per_hour,accelerated)
		total+=actual;remaining-=actual;school_loot.settle()
		if school_enemies!=null:school_enemies.settle()
		if actual<chunk-.000001:break
	return total

func grid_for_store(index: int=-1):
	if index>=0 and containers[index].get("generated",false) and not storage_grids.has(index):
		var entry: Dictionary=containers[index]
		var restored=Bag.new(int(entry.capacity[0]),int(entry.capacity[1]))
		if entry.has("loot_entries") and restored.restore(entry.loot_entries) and restored.totals()==positive_stock(entry.loot):
			storage_grids[index]=restored
	return super.grid_for_store(index)

func positive_stock(totals: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for id in totals:
		if int(totals[id])>0:result[id]=int(totals[id])
	return result

func sync_store(index: int) -> void:
	super.sync_store(index)
	if index>=0 and containers[index].get("generated",false):
		containers[index].loot_entries=storage_grids[index].entries.duplicate(true)
		if school_loot!=null:school_loot.changed(index)

func update_props() -> void:
	super.update_props()
	if sample_art!=null:sample_art.apply_container()

func container_access_line(index: int) -> bool:
	var point: Vector2=container_position(index)
	var target_base:=Rect2(point+Vector2(-12,-10),Vector2(24,10))
	for shape in walls:
		if shape==target_base:continue
		if room_visibility.intersects(shape,player.position,point):return false
	return true

func minimap_roads() -> Array:
	var result: Array=[]
	if phase!="field" or current_floor!=0 or ground_art==null:return result
	result.append_array(ground_art.ROADS);result.append_array(ground_art.connectors)
	return result

func presentation_state() -> Dictionary:
	var result:=super.presentation_state()
	if phase=="field" and current_floor==0 and ground_art!=null:
		result.location="校园 · "+ground_art.location_label(player.position)
	return result
