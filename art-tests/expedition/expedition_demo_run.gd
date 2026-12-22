extends "res://expedition/school_demo_run.gd"
## One home and calendar, distinct school/hospital populations and inventories.
const HospitalData=preload("res://expedition/data/hospital_demo.json")
const HospitalPlayerNavigation = preload("res://expedition/hospital_player_navigation.gd")
var selected_field_map := "school"
var hospital_specs: Array=[]
var north_notice := false
var hospital_art
var hospital_player_graphs: Dictionary = {}
var hospital_route_geometry: AStarGrid2D
var hospital_route_goal := Vector2.INF
var hospital_route_reach := 0.0
var hospital_route := PackedVector2Array()
var hospital_route_next := 1

func build_school_art() -> void:
	# Keep the school resource choices and creation order; hospital skins subclass
	# the same door/wall/appearance controllers without changing their state logic.
	for spec in [["ground_art","school_demo_material_ground"],["common_art","school_demo_common_art"],["annex_art","school_demo_annex_art"],["campus_art","school_demo_material_campus"],["fourth_floor_art","school_demo_fourth_art"],["third_floor_art","school_demo_third_art"],["second_floor_art","school_demo_second_art"],["sample_art","school_demo_sample_art"],["wall_art","hospital_wall_art"],["doors","hospital_doors"],["room_visibility","school_demo_visibility"],["container_appearance","hospital_container_appearance"]]:
		var art=load("res://expedition/"+spec[1]+".gd").new();art.arena=self;set(spec[0],art);add_child(art)
	first_floor_art=sample_art
	hospital_art=load("res://expedition/hospital_art.gd").new();hospital_art.arena=self;add_child(hospital_art)

func _init() -> void:
	Layout=preload("res://expedition/expedition_layout.gd")
	FLOOR_NAMES=[];floor_sizes=[]
	for entry in Layout.DATA.data.levels:
		FLOOR_NAMES.append(entry.name);floor_sizes.append(Vector2i(entry.size[0],entry.size[1]))
	for entry in HospitalData.data.levels:hospital_specs.append_array(entry.patrols)

func same_field_map(a: int,b: int) -> bool:return (a>=9)==(b>=9)
func container_hit(index: int,point: Vector2) -> bool:
	var entry: Dictionary=containers[index]
	if int(entry.floor)<9:return super.container_hit(index,point)
	if int(entry.floor)!=current_floor or not can_observe(point):return false
	return Layout.rect(entry.source_rect).has_point(point) or super.container_hit(index,point)

func departure_map_name() -> String:return "医院" if selected_field_map=="hospital" else "学校"
func select_field_map(id: String) -> void:
	if phase!="home" or id not in ["school","hospital"]:return
	selected_field_map=id;ui.rebuild()

func _build_walls() -> void:
	super._build_walls()
	for s in HospitalData.data.stairs:
		link(int(s.from_zone),Vector2(s.point[0],s.point[1]),int(s.to_zone),Vector2(s.arrival[0],s.arrival[1]),s.core+"梯 · "+("上楼" if s.direction=="up" else "下楼"))

func place_patrol(enemy,elapsed: float) -> void:
	var index: int=zombies.find(enemy)
	if index<71:super.place_patrol(enemy,elapsed);return
	var spec: Dictionary=hospital_specs[index-71];var points:=PackedVector2Array()
	for p in spec.points:points.append(Vector2(p[0],p[1]))
	enemy.patrol_route.configure_loop(points,spec.pauses)
	enemy.position=points[0];enemy.home=points[0];enemy.patrol_route.cursor=1

func _ready() -> void:
	super._ready()
	school_loot.rules=preload("res://expedition/data/expedition_loot_rules.json").data.duplicate(true)
	apply_floor();ui.rebuild()

func set_phase(value: String) -> void:
	if value=="field" and phase!="field":current_floor=9 if selected_field_map=="hospital" else 0
	super.set_phase(value)

func deploy() -> void:
	super.deploy()
	if phase=="field" and selected_field_map=="hospital":
		player.position=Vector2(1200,2592);player.velocity=Vector2.ZERO
		apply_floor();camera.reset_physics_interpolation();camera.reset_smoothing();publish_presentation()
		message("医院：门与楼梯按E；南口撤离，北口仅限本次步行出行")

func apply_floor() -> void:
	super.apply_floor()
	if not school_ready:return
	if current_floor>=9:
		exits.assign([Vector2(1200,2592),Vector2(288,144)] if current_floor==9 and (garage==null or garage.trip_vehicle=="walk") else [Vector2(1200,2592)] if current_floor==9 else [])
	for i in range(containers.size()):
		if int(containers[i].floor)>=9:container_bodies[i].collision_layer=0
	if hospital_art!=null:hospital_art.refresh()
	queue_redraw()

func update_extraction(delta: float) -> void:
	if phase=="field" and current_floor==9:
		var denied: bool=garage!=null and garage.trip_vehicle!="walk" and player.position.distance_to(Vector2(288,144))<30
		if denied and not north_notice:message("北后勤口仅限步行出行撤离，本次车辆在南街")
		north_notice=denied
	super.update_extraction(delta)

func outdoor_environment() -> Dictionary:
	if current_floor<9:return super.outdoor_environment()
	var indoor:=false
	for room in Layout.rooms(current_floor):
		if room.rect.has_point(player.position):indoor=true;break
	var kind: String=weather.at(world_time).kind;var hour:=fmod(world_time,86400)/3600
	return {"temperature":float(weather.sample(world_time).school) if indoor else weather.temperature(world_time),"indoor":indoor,"light_level":0 if hour<6 or hour>=18 else clampi((1 if indoor else 2)+int({"clear":0,"cloudy":-1,"rain":-2}[kind]),0,2),"weather":kind}

func minimap_roads() -> Array:
	if current_floor<9:return super.minimap_roads()
	var result: Array=[]
	if phase=="field" and current_floor==9:
		for s in Layout.level(9).surfaces:
			if s.kind in ["road","porch"]:result.append(Layout.rect(s.rect))
	return result

func presentation_state() -> Dictionary:
	var result:=super.presentation_state()
	if phase!="field" or current_floor<9:return result
	var place:="院区室外"
	for room in Layout.rooms(current_floor):
		if room.rect.has_point(player.position):place=room.name;break
	if place=="院区室外":
		for surface in Layout.level(current_floor).surfaces:
			if not Layout.rect(surface.rect).has_point(player.position):continue
			place={"garden":"银杏院","equipment":"设备维护院","road":"院区道路","porch":"门诊入口雨棚"}.get(surface.kind,place);break
	result.location=FLOOR_NAMES[current_floor]+" · "+place
	return result

func path_direction(from: Vector2, to: Vector2) -> Vector2:
	if phase != "field" or current_floor < 9:
		return super.path_direction(from, to)
	var reach := 25.0 if intent == "container" else float(WEAPONS[weapon_index].reach) - 2.0 if intent == "enemy" else 0.0
	var approach := to.move_toward(from, minf(reach - 1.0, to.distance_to(from))) if reach > 0.0 else to
	if player_clear_path(from, approach) and (reach == 0.0 or clear_line(approach, to)):
		hospital_route_goal = Vector2.INF
		return from.direction_to(approach)
	if hospital_route_geometry != navigation or hospital_route_goal != to or hospital_route_reach != reach:
		plan_hospital_player_route(from, to, reach)
	if hospital_route.is_empty():
		return Vector2.ZERO
	var next := visible_hospital_waypoint(from)
	if next < 0:
		# A shove, knockback or manual detour can put the player off the cached path.
		plan_hospital_player_route(from, to, reach)
		next = visible_hospital_waypoint(from)
	if next < 0:
		return Vector2.ZERO
	hospital_route_next = next
	return from.direction_to(hospital_route[next])

func cancel_command() -> void:
	super.cancel_command()
	hospital_route_goal = Vector2.INF

func hospital_player_graph() -> RefCounted:
	if not hospital_player_graphs.has(current_floor):
		hospital_player_graphs[current_floor] = HospitalPlayerNavigation.new(floor_sizes[current_floor], floor_walls[current_floor])
	var graph = hospital_player_graphs[current_floor]
	graph.sync_doors(doors.closed_rects())
	return graph

func can_reach_hospital_point(from: Vector2, to: Vector2) -> bool:
	if player_clear_path(from, to):
		return true
	return not hospital_player_graph().route(from, to, player_clear_path).is_empty()

func plan_hospital_player_route(from: Vector2, to: Vector2, reach := 0.0) -> void:
	var arrival_clear := Callable()
	if reach > 0.0:
		arrival_clear = func(target: Vector2, cell: Vector2) -> bool:
			return cell.distance_to(target) <= reach and player_clear_path(cell, cell) and clear_line(cell, target)
	hospital_route = hospital_player_graph().route(from, to, player_clear_path, arrival_clear)
	hospital_route_geometry = navigation
	hospital_route_goal = to
	hospital_route_reach = reach
	hospital_route_next = 1

func visible_hospital_waypoint(from: Vector2) -> int:
	var visible := -1
	for i in range(hospital_route_next, hospital_route.size()):
		if not player_clear_path(from, hospital_route[i]):
			break
		visible = i
	return visible

func enemy_path_direction(enemy,target: Vector2) -> Vector2:
	# Half-tile hospital waypoints can end on a shut threshold while both ends
	# snap to one navigation cell. The real segment still requires the door.
	if current_floor>=9 and doors.operation(enemy)<0 and enemy.position.distance_to(target)<=48:
		var static_clear:=true
		for shape in floor_walls[current_floor]:
			if room_visibility.intersects(shape.grow(7),enemy.position,target):static_clear=false;break
		if static_clear:
			for i in range(doors.entries.size()):
				var d: Dictionary=doors.entries[i]
				if d.floor==current_floor and not d.open and room_visibility.intersects(d.rect.grow(4),enemy.position,target) and doors.accessible(i,enemy):
					doors.begin(i,enemy);return Vector2.ZERO
	return super.enemy_path_direction(enemy,target)

func _draw() -> void:
	if current_floor<9:super._draw();return
	if phase!="field":return
	# Terrain and furniture are separate, reusable art layers with the original LOS.
	for entry in portals:
		if entry.floor==current_floor and can_observe(entry.position):draw_circle(entry.position,7,Color("6fa99b"));draw_string(ThemeDB.fallback_font,entry.position+Vector2(-4,-14),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,12)
	for point in exits:
		draw_arc(point,24,0,TAU,32,Color("83c4a0"),2)
		if can_observe(point):draw_string(ThemeDB.fallback_font,point+Vector2(-15,4),"EXIT",HORIZONTAL_ALIGNMENT_LEFT,-1,10)
