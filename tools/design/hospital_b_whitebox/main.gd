extends Node2D
## Geometry-only laboratory. Not the game's room visibility or door controller.
var data: Dictionary
var actor := CharacterBody2D.new()
var camera := Camera2D.new()
var panel := Label.new()
var blockers: Array[Rect2] = []
var door_bodies: Array[StaticBody2D] = []
var closed := false
var verify := false
var capture := false
var route_index := 0
var waypoint := 1
var frames := 0
var checked := 0

func rectangle(a: Array) -> Rect2:
	return Rect2(float(a[0]),float(a[1]),float(a[2]),float(a[3]))

func add_block(r: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body

func door_rect(d: Dictionary) -> Rect2:
	if d.axis == "v": return Rect2(d.line*24-3,d.lo*24,6,(d.hi-d.lo)*24)
	return Rect2(d.lo*24,d.line*24-3,(d.hi-d.lo)*24,6)

func _ready() -> void:
	var source := "res://geometry-floor1.json" if "--floor1" in OS.get_cmdline_user_args() else "res://geometry.json"
	for fl in [1,2,3]:
		if ("--level"+str(fl)) in OS.get_cmdline_user_args(): source = "res://geometry-level"+str(fl)+".json"
		if ("--deploy"+str(fl)) in OS.get_cmdline_user_args(): source = "res://geometry-deployment-level"+str(fl)+".json"
	data = JSON.parse_string(FileAccess.get_file_as_string(source))
	verify = "--verify" in OS.get_cmdline_user_args()
	capture = "--capture" in OS.get_cmdline_user_args()
	for a in data.obstacles:
		var r := rectangle(a)
		blockers.append(r)
		add_block(r)
	for d in data.doors:
		var b := add_block(door_rect(d))
		b.collision_layer = 0
		door_bodies.append(b)
	var circle := CircleShape2D.new()
	circle.radius = 7
	var collision := CollisionShape2D.new()
	collision.shape = circle
	actor.add_child(collision)
	add_child(actor)
	actor.position = Vector2(data.points.old[0],data.points.old[1])
	if verify and not data.routes.is_empty():
		var first: Array = data.routes[0].points[0]
		actor.position = Vector2(first[0],first[1])
	actor.add_child(camera)
	camera.position_smoothing_enabled = false
	if data.has("bounds"):
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(data.bounds[0])*24
		camera.limit_bottom = int(data.bounds[1])*24
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(panel)
	panel.position = Vector2(6,5)
	panel.add_theme_font_size_override("font_size",12)
	panel.add_theme_color_override("font_color",Color.WHITE)
	panel.add_theme_color_override("font_shadow_color",Color.BLACK)
	panel.add_theme_constant_override("shadow_offset_x",1)
	panel.add_theme_constant_override("shadow_offset_y",1)
	panel.text = "HOSPITAL B / GEOMETRY ONLY\nWASD: walk | O: all doors | 1-4: viewpoints\n24px tile / radius 7 / speed 90 / viewport 480x270"
	if capture: capture_views()

func open_doors() -> void:
	closed = not closed
	for b in door_bodies: b.collision_layer = 1 if closed else 0
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if event.keycode == KEY_O: open_doors()
	var keys := [KEY_1,KEY_2,KEY_3,KEY_4]
	var names := ["old","turn","court","er"]
	if event.keycode in keys:
		var p: Array = data.points[names[keys.find(event.keycode)]]
		actor.position = Vector2(p[0],p[1])

func _physics_process(delta: float) -> void:
	if capture: return
	if verify:
		frames += 1
		if frames > int(data.get("max_frames",60000)):
			push_error("Hospital slice actual physics route timed out")
			get_tree().quit(1)
			return
		var route: Array = data.routes[route_index].points
		var p := Vector2(route[waypoint][0],route[waypoint][1])
		var diff := p-actor.position
		actor.velocity = diff.normalized()*minf(float(data.routes[route_index].get("speed",90)),diff.length()/delta)
		actor.move_and_slide()
		if actor.position.distance_to(p) < 0.15:
			checked += 1
			waypoint += 1
			if waypoint >= route.size():
				route_index += 1
				waypoint = 1
				if route_index == data.routes.size():
					verify_closed_doors()
					return
				var start: Array = data.routes[route_index].points[0]
				actor.position = Vector2(start[0],start[1])
	else:
		var input := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		actor.velocity = input.normalized()*90
		actor.move_and_slide()
	if not verify: queue_redraw()

func verify_closed_doors() -> void:
	# Same real physics body: open threshold can be crossed, closed threshold
	# blocks a motion query. This does not test the game's timed door operation.
	for i in data.doors.size():
		var d: Dictionary = data.doors[i]
		var r := door_rect(d)
		var offset := Vector2(20,0) if d.axis == "v" else Vector2(0,20)
		actor.position = r.get_center()-offset
		var from := actor.global_transform
		if actor.test_move(from,offset*2):
			push_error("Open threshold blocked: "+str(d.id));get_tree().quit(1);return
		door_bodies[i].collision_layer = 1
		if not actor.test_move(from,offset*2):
			push_error("Closed threshold bypassed: "+str(d.id));get_tree().quit(1);return
		door_bodies[i].collision_layer = 0
	var result := {"routes":route_index,"physics_waypoints":checked,"door_open_closed_pairs":data.doors.size(),"failed":0,"scope":"independent collision fixture, not game AI/visibility/door controller"}
	var file := FileAccess.open(str(data.output_dir)+"/"+str(data.get("prefix","hospital-slice"))+"-physics-B.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"\t"))
	print(JSON.stringify(result))
	get_tree().quit()

func clear_line(a: Vector2,b: Vector2) -> bool:
	for r in blockers:
		if Geometry2D.segment_intersects_segment(a,b,r.position,r.position+Vector2(r.size.x,0)) != null: return false
		if Geometry2D.segment_intersects_segment(a,b,r.position,r.position+Vector2(0,r.size.y)) != null: return false
		if Geometry2D.segment_intersects_segment(a,b,r.end,r.position+Vector2(r.size.x,0)) != null: return false
		if Geometry2D.segment_intersects_segment(a,b,r.end,r.position+Vector2(0,r.size.y)) != null: return false
	if closed:
		for d in data.doors:
			var r := door_rect(d)
			if Geometry2D.segment_intersects_segment(a,b,r.position,r.end) != null: return false
	return true

func _draw() -> void:
	if data.is_empty(): return
	for c in data.cells:
		draw_rect(Rect2(c[0]*24,c[1]*24,24,24),Color(data.colors[c[2]]))
		if (int(c[0])+int(c[1]))%2==0:
			draw_rect(Rect2(c[0]*24,c[1]*24,24,24),Color(1,1,1,0.035))
	for w in data.walls:
		var p := Vector2(w[1]*24,w[2]*24) if w[0]=="v" else Vector2(w[2]*24,w[1]*24)
		draw_line(p,p+(Vector2(0,24) if w[0]=="v" else Vector2(24,0)),Color("344842"),6)
	for d in data.doors:
		var r := door_rect(d)
		draw_rect(r,Color("a16c40"),closed,1)
	for s in data.get("stairs",[]):
		var p := Vector2(s.point[0],s.point[1])
		draw_circle(p,4,Color("2c7964") if s.direction=="up" else Color("a06432"))
	for f in data.furniture:
		var r := rectangle(f.rect)
		# Laboratory approximation only. Game room/door visibility is separate.
		if actor.position.distance_to(r.get_center()) < 240 and clear_line(actor.position,r.get_center().lerp(actor.position,0.01)):
			draw_furniture(f,r)
		# Furniture itself blocks the centre ray; show front silhouette when its
		# nearest visible edge can be seen, without drawing through a wall.
		else:
			var nearest := Vector2(clampf(actor.position.x,r.position.x,r.end.x),clampf(actor.position.y,r.position.y,r.end.y))
			var before := nearest+(actor.position-nearest).normalized()*2
			if actor.position.distance_to(before)<240 and clear_line(actor.position,before): draw_furniture(f,r)
	draw_circle(actor.position,7,Color("a7443e"))
	draw_circle(actor.position+Vector2(0,-11),5,Color("edd7b3"))
	draw_arc(actor.position,9,0,TAU,24,Color.WHITE,1)

func draw_furniture(f: Dictionary,r: Rect2) -> void:
	# Native symbols for object identity; not replacement production assets.
	draw_rect(r,Color("667e75"))
	draw_rect(r,Color("344842"),false,1)
	if "床" in f.name:
		draw_rect(r.grow(-3),Color("e4e5d8"))
		draw_rect(Rect2(r.position+Vector2(4,4),Vector2(14,r.size.y-8)),Color("a5c2c8"))
	elif "椅" in f.name:
		for x in range(int(r.position.x)+4,int(r.end.x)-2,12):
			draw_line(Vector2(x,r.position.y+3),Vector2(x,r.end.y-3),Color("bbab82"),3)
	elif "树池" in f.name:
		draw_circle(r.get_center(),r.size.x*0.43,Color("a0a35c"))
		draw_circle(r.get_center()+Vector2(-13,-10),r.size.x*0.27,Color("c3ba6c"))
	elif "药车" in f.name:
		draw_rect(r.grow(-3),Color("e2ddd0"))
		draw_line(r.get_center()-Vector2(5,0),r.get_center()+Vector2(5,0),Color("a7443e"),3)
		draw_line(r.get_center()-Vector2(0,5),r.get_center()+Vector2(0,5),Color("a7443e"),3)
	elif "岛" in f.name or "导诊" in f.name:
		draw_rect(Rect2(r.position+Vector2(4,4),Vector2(r.size.x-8,7)),Color("a5c2c8"))
		draw_rect(Rect2(r.get_center()-Vector2(9,6),Vector2(18,12)),Color("273f46"))
	elif "踏步" in f.name:
		for y in range(int(r.position.y)+5,int(r.end.y)-2,8):
			draw_line(Vector2(r.position.x+2,y),Vector2(r.end.x-2,y),Color("c9c6b8"),2)
	elif "车" in f.name:
		draw_rect(r.grow(-4),Color("e0ddd1"))
		draw_rect(Rect2(r.position+Vector2(r.size.x-17,5),Vector2(12,r.size.y-10)),Color("86a1aa"))

func capture_views() -> void:
	var viewpoints: Dictionary = data.points.duplicate()
	viewpoints.merge(data.edge_points)
	panel.position = Vector2(5,252)
	panel.add_theme_font_size_override("font_size",8)
	for key in data.get("capture_order",["old","turn","court","er","west","north","south","east"]):
		var p: Array = viewpoints[key]
		actor.position = Vector2(p[0],p[1])
		panel.text = "B / "+str(key).to_upper()+" / 480x270 / r7 / GEOMETRY STUDY"
		queue_redraw()
		for i in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(data.output_dir)+"/"+str(data.get("prefix","hospital-slice"))+"-camera-"+str(key)+"-B.png")
	get_tree().quit()
