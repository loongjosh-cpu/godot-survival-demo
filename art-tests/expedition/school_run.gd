extends "res://expedition/run.gd"
# One run owns persistent entities; floor changes only activate geometry and entities.
var FLOOR_NAMES = ["校园室外","教学楼1F","教学楼2F"]
var Layout = preload("res://expedition/school_layout.gd")
var enemy_floors: Array = []
var floor_sizes := [Vector2i(864,528),Vector2i(1536,1056),Vector2i(1536,1056)]
var current_floor := 0
var floor_roots: Array = []
var floor_bodies: Array = []
var floor_walls: Array = []
var portals: Array = []
var pending_portal := -1
var school_ready := false
var container_appearance
var first_floor_art
var special_room_art
var corridor_art
var classroom_art
var wall_art
var doors
var room_visibility
var pending_door := -1

func _build_walls() -> void:
	floor_walls = [Layout.walls(0),Layout.walls(1),Layout.walls(2)]
	for floor_index in range(3):
		var root_node := Node2D.new(); root_node.name = "Floor%d" % floor_index; add_child(root_node); floor_roots.append(root_node)
		var bodies: Array = []
		var size: Vector2i = floor_sizes[floor_index]
		for rect in floor_walls[floor_index] + [Rect2(-24,-24,size.x+48,24),Rect2(-24,size.y,size.x+48,24),Rect2(-24,0,24,size.y),Rect2(size.x,0,24,size.y)]:
			var body := StaticBody2D.new(); body.collision_mask = 0
			var collider := CollisionShape2D.new(); var shape := RectangleShape2D.new(); shape.size = rect.size
			collider.shape = shape; body.position = rect.get_center(); body.add_child(collider); root_node.add_child(body); bodies.append(body)
		floor_bodies.append(bodies)
	walls.assign(floor_walls[0])
	portals = [
		{"floor":0,"position":Vector2(432,340),"to":1,"arrival":Vector2(768,912),"name":"进入教学楼","mark":"ENTER"},
		{"floor":1,"position":Vector2(768,960),"to":0,"arrival":Vector2(432,380),"name":"返回校园","mark":"OUT"},
		{"floor":1,"position":Vector2(144,384),"to":2,"arrival":Vector2(192,384),"name":"西楼梯上楼至2F","mark":"W UP 2F"},
		{"floor":2,"position":Vector2(144,384),"to":1,"arrival":Vector2(192,384),"name":"西楼梯下楼至1F","mark":"W DOWN 1F"},
		{"floor":1,"position":Vector2(1392,768),"to":2,"arrival":Vector2(1344,768),"name":"东楼梯上楼至2F","mark":"E UP 2F"},
		{"floor":2,"position":Vector2(1392,768),"to":1,"arrival":Vector2(1344,768),"name":"东楼梯下楼至1F","mark":"E DOWN 1F"}]

	for entry in portals:
		var area := Area2D.new(); area.position = entry.position; area.collision_layer = 0; area.collision_mask = 2
		var shape := CircleShape2D.new(); shape.radius = 30
		var collision := CollisionShape2D.new(); collision.shape = shape; area.add_child(collision)
		floor_roots[entry.floor].add_child(area); entry.area = area
		area.body_entered.connect(func(body):
			if body == player and phase == "field" and current_floor == entry.floor: message("E："+entry.name+" / 左键点击"))
	apply_geometry()

func apply_geometry() -> void:
	if phase=="home" and home_site!=null:
		for root_node in floor_roots: root_node.visible=false
		for floor_group in floor_bodies:
			for body in floor_group: body.collision_layer=0
		for entry in portals: entry.area.set_deferred("monitoring",false)
		home_site.apply_geometry()
		if doors!=null: doors.refresh()
		return
	world_size = floor_sizes[current_floor]
	camera.limit_left=0; camera.limit_top=0
	camera.limit_right = world_size.x; camera.limit_bottom = world_size.y
	walls.assign(floor_walls[current_floor])
	for i in range(floor_roots.size()):
		floor_roots[i].visible = phase=="field" and i == current_floor
		for body in floor_bodies[i]: body.collision_layer = 1 if phase=="field" and i == current_floor else 0
	for entry in portals: entry.area.set_deferred("monitoring",phase=="field" and entry.floor == current_floor)
	if doors != null:
		walls.append_array(doors.closed_rects()); doors.refresh()
	_build_navigation()

func _ready() -> void:
	super._ready()
	for enemy in zombies: remove_child(enemy); enemy.queue_free()
	zombies.clear(); enemy_floors.clear()
	for entry in Layout.enemies():
		spawn_zombie(entry[1],entry[2],entry[3] if entry.size() > 3 else "normal"); enemy_floors.append(entry[0])
	school_ready = true
	build_school_art()
	apply_floor(); ui.rebuild(); publish_presentation()
	populate_school_drops()

func build_school_art() -> void:
	classroom_art = load("res://expedition/school_art.gd").new(); classroom_art.arena = self; add_child(classroom_art)
	corridor_art = load("res://expedition/corridor_art.gd").new(); corridor_art.arena = self; add_child(corridor_art)
	special_room_art = load("res://expedition/special_room_art.gd").new(); special_room_art.arena = self; add_child(special_room_art)
	first_floor_art = load("res://expedition/first_floor_art.gd").new(); first_floor_art.arena = self; add_child(first_floor_art)
	container_appearance = load("res://expedition/container_appearance.gd").new(); container_appearance.arena = self; add_child(container_appearance)
	wall_art = load("res://expedition/school_wall_art.gd").new(); wall_art.arena = self; add_child(wall_art)
	doors = load("res://expedition/school_doors.gd").new(); doors.arena = self; add_child(doors)
	room_visibility = load("res://expedition/school_visibility.gd").new(); room_visibility.arena = self; add_child(room_visibility)

func populate_school_drops() -> void:
	drops.populate(load("res://expedition/data/school_ground_loot.json").data,"school-run")

func apply_floor() -> void:
	if not school_ready: return
	apply_geometry()
	exits.assign([Vector2(72,408),Vector2(804,456)] if current_floor == 0 else [])
	for i in range(zombies.size()):
		var enemy = zombies[i]; var active: bool = phase == "field" and enemy_floors[i] == current_floor and enemy.health > 0
		enemy.visible = active; enemy.set_physics_process(active); enemy.collision_layer = 4 if active else 0; enemy.collision_mask = 7 if active else 0
	for i in range(containers.size()):
		var active: bool = phase == "field" and int(containers[i].floor) == current_floor
		container_sprites[i].visible = active; container_bodies[i].collision_layer = 1 if active else 0
	if wall_art != null: wall_art.refresh()
	if classroom_art != null: classroom_art.refresh()
	if corridor_art != null: corridor_art.refresh()
	if special_room_art != null: special_room_art.refresh()
	if first_floor_art != null: first_floor_art.refresh()
	if container_appearance != null: container_appearance.refresh()
	refresh_information()
	if raids!=null:raids.refresh()
	queue_redraw()

func set_phase(value: String) -> void:
	super.set_phase(value)
	if school_ready: apply_floor()

func deploy() -> void:
	if phase != "home": return
	var previous := current_floor; current_floor=0; super.deploy()
	if phase!="field": current_floor=previous; return
	player.position = Vector2(168,408)
	apply_floor(); camera.reset_physics_interpolation(); camera.reset_smoothing(); message("学校：门口/楼梯按E，或左键点击前往")

func transition_portal(index: int) -> bool:
	if not school_ready or phase != "field" or index < 0 or index >= portals.size() or attack_time >= 0 or ui.menu_open: return false
	var entry: Dictionary = portals[index]
	if entry.floor != current_floor or player.position.distance_to(entry.position) > 30 or not clear_line(player.position,entry.position): return false
	cancel_command(); pending_portal = -1; ui.loot_container = -1; ui.clear_selection()
	extraction_elapsed = 0; extraction_zone = -1; extraction_eligible = false
	buffered = false; hit_targets.clear(); combat_feedback.clear_visuals()
	current_floor = entry.to; player.position = entry.arrival; player.velocity = Vector2.ZERO
	apply_floor(); camera.reset_physics_interpolation(); camera.reset_smoothing()
	ui.rebuild(); publish_presentation(); message("已到达："+FLOOR_NAMES[current_floor]); save_run(); return true

func cancel_command() -> void:
	super.cancel_command(); pending_portal = -1; pending_door = -1
	if doors != null: doors.cancel_player()

func _unhandled_input(event: InputEvent) -> void:
	if drops!=null and drops.handle_input(event): get_viewport().set_input_as_handled(); return
	if phase == "field" and not ui.menu_open:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
			if doors != null:
				for i in range(doors.entries.size()):
					if doors.accessible(i,player):
						cancel_command(); doors.begin(i,player); get_viewport().set_input_as_handled(); return
			for i in range(portals.size()):
				if transition_portal(i): get_viewport().set_input_as_handled(); return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var point: Vector2=get_canvas_transform().affine_inverse()*event.position
			if doors != null:
				for i in range(doors.entries.size()):
					var entry: Dictionary = doors.entries[i]
					if entry.floor != current_floor or not doors.hit_rect(i).has_point(point): continue
					cancel_command()
					if not doors.begin(i,player): pending_door = i; destination = doors.player_approach(i,player.position); intent = "move"
					get_viewport().set_input_as_handled(); return
			for i in range(portals.size()):
				var entry: Dictionary = portals[i]
				if entry.floor == current_floor and point.distance_to(entry.position) <= 26:
					if transition_portal(i): get_viewport().set_input_as_handled(); return
					cancel_command(); pending_portal = i; destination = entry.position; intent = "move"
					get_viewport().set_input_as_handled(); return
	super._unhandled_input(event)

func _physics_process(delta: float) -> void:
	if get_tree().paused: return
	super._physics_process(delta)
	if room_visibility != null: room_visibility.tick()
	if pending_door >= 0 and doors.accessible(pending_door,player):
		var index := pending_door; pending_door = -1; intent = ""; doors.begin(index,player)
	if pending_portal >= 0 and phase == "field": transition_portal(pending_portal)

func presentation_state() -> Dictionary:
	var result := super.presentation_state()
	if phase=="field":result.environment=outdoor_environment()
	if doors != null:
		var index: int = doors.operation(player)
		if index >= 0:
			result.door_progress = float(doors.entries[index].elapsed)/doors.ACTION_TIME
			result.door_action = "关门" if doors.entries[index].closing else "开门"
	if phase=="home":
		var environment: Dictionary=home_site.environment() if home_site!=null else {}
		result.location=environment.get("location","家园")
		result.environment=environment
		return result
	result.location = FLOOR_NAMES[current_floor]
	if current_floor > 0:
		var place := ""
		for room in Layout.rooms(current_floor):
			if room.rect.grow(-12).has_point(player.position): place = room.name; break
		if place == "" and player.position.y >= 336 and player.position.y <= 432: place = "北走廊"
		elif place == "" and player.position.y >= 720 and player.position.y <= 816: place = "南走廊"
		if place != "": result.location += " · " + place
	return result

func create_containers() -> Array:
	return Layout.containers()

func _draw() -> void:
	if phase=="home": return
	draw_rect(Rect2(Vector2.ZERO,Vector2(world_size)),Color("344338") if current_floor == 0 else Color("756f5d"))
	if current_floor > 0:
		for room in Layout.rooms(current_floor):
			draw_rect(room.rect,room.color)
		# Distinctive blue north corridor and ochre south corridor provide orientation.
		draw_rect(Rect2(72,336,1392,96),Color("56696a"))
		draw_rect(Rect2(72,720,1392,96),Color("756e56"))
		draw_rect(Rect2(432,432,96,288),Color("626c61")); draw_rect(Rect2(1008,432,96,288),Color("626c61"))
	for x in range(0,world_size.x+1,24): draw_line(Vector2(x,0),Vector2(x,world_size.y),Color(0.1,0.15,0.13,0.10))
	for y in range(0,world_size.y+1,24): draw_line(Vector2(0,y),Vector2(world_size.x,y),Color(0.1,0.15,0.13,0.10))
	for rect in walls:
		draw_rect(rect,Color("46564e")); draw_rect(rect,Color("b3b99e"),false,1)
	if current_floor == 0:
		draw_string(ThemeDB.fallback_font,Vector2(348,204),"SCHOOL / 2 FLOORS",HORIZONTAL_ALIGNMENT_LEFT,-1,16)
	else:
		for entry in Layout.furniture(current_floor):
			var rect: Rect2 = entry.rect
			draw_rect(rect.grow(-2),Color("9e8765") if entry.kind != "planter" else Color("6b8b59"))
			if entry.kind == "shelf":
				for x in range(int(rect.position.x)+5,int(rect.end.x)-3,9): draw_line(Vector2(x,rect.position.y+4),Vector2(x,rect.end.y-4),Color("ded0a1"),2)
			elif entry.kind == "bed": draw_rect(Rect2(rect.position+Vector2(4,3),Vector2(16,18)),Color("c9d1bc"))
		for room in Layout.rooms(current_floor):
			var r: Rect2 = room.rect
			ui.font.draw_string(get_canvas_item(),r.position+Vector2(20,35),room.name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("e1dfc9"))
		ui.font.draw_string(get_canvas_item(),Vector2(624,370),"北走廊 ← 西楼梯   东楼梯 →",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e0e7d0"))
		ui.font.draw_string(get_canvas_item(),Vector2(624,794),"南走廊 · 门厅 / 返回校园",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("e9ddbb"))
	if phase != "field": return
	for entry in portals:
		if entry.floor != current_floor: continue
		if corridor_art != null and entry.to in [1,2] and entry.floor in [1,2]: continue
		draw_rect(Rect2(entry.position-Vector2(24,18),Vector2(48,36)),Color("475c61"))
		if entry.mark.contains("F"):
			for i in range(5): draw_line(entry.position+Vector2(-20,-14+i*6),entry.position+Vector2(20,-14+i*6),Color("c0bca0"),2)
		draw_string(ThemeDB.fallback_font,entry.position+Vector2(-27,30),entry.mark+" [E]",HORIZONTAL_ALIGNMENT_LEFT,-1,9)
	for point in exits:
		draw_circle(point,24,Color(0.2,0.65,0.45,0.25)); draw_arc(point,24,0,TAU,32,Color("83c4a0"),2)
		draw_string(ThemeDB.fallback_font,point+Vector2(-16,4),"EXIT",HORIZONTAL_ALIGNMENT_LEFT,-1,10)

func save_data() -> Dictionary:
	var result := super.save_data(); result.school_floor = current_floor; return result

func valid_save(data: Dictionary) -> bool:
	return data.has("school_floor") and numeric(data.school_floor) and int(data.school_floor) in [0,1,2] and super.valid_save(data)

func restore_run(data: Dictionary) -> void:
	if not valid_save(data): return
	current_floor = int(data.school_floor)
	super.restore_run(data)
	apply_floor(); publish_presentation()

func update_props() -> void:
	if home_site!=null: home_site.update_appearance()
	if container_appearance == null:
		super.update_props(); return
	container_appearance.refresh()

func container_type_name(index: int) -> String:
	return Layout.ContainerTypes.info(str(containers[index].type)).name

func minimap_walls() -> Array:
	if phase=="home" and home_site!=null: return home_site.structure(home_site.level)
	return Layout.architectural_walls(current_floor)

func minimap_bounds() -> Rect2:
	if phase=="home" and home_site!=null:
		return Rect2(Vector2.ZERO,Vector2(home_site.SIZE)) if home_site.level==0 else home_site.HOUSE
	return Rect2(Vector2.ZERO,Vector2(world_size))

func refresh_information() -> void:
	if room_visibility != null: room_visibility.refresh()

func can_observe(point: Vector2) -> bool:
	return room_visibility == null or room_visibility.observable(point)

func motion_input() -> Vector2:
	if doors != null and doors.operation(player) >= 0:
		var manual := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if manual != Vector2.ZERO: cancel_command(); return manual.normalized()
		return Vector2.ZERO
	return super.motion_input()

func enemy_path_direction(enemy, target: Vector2) -> Vector2:
	if doors == null: return path_direction(enemy.position,target)
	if doors.operation(enemy) >= 0: return Vector2.ZERO
	for i in range(doors.entries.size()):
		var entry: Dictionary = doors.entries[i]
		if entry.floor != current_floor or entry.open: continue
		if not room_visibility.intersects(entry.rect,enemy.position,target) and not entry.room.rect.has_point(enemy.position) and not entry.room.rect.has_point(target): continue
		var goal: Vector2 = doors.approach(i,enemy.position)
		if doors.accessible(i,enemy): doors.begin(i,enemy); return Vector2.ZERO
		var direction := path_direction(enemy.position,goal)
		if direction != Vector2.ZERO: return direction
	return path_direction(enemy.position,target)
