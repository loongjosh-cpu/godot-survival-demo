extends Node2D
## Continuous collision/landing lab; not the game's floor-transition controller.
var master: Dictionary
var actor := CharacterBody2D.new()
var shape := CircleShape2D.new()
var floor_id := 1
var leg := 0
var waypoint := 1
var frames := 0
var reached := 0
var visited: Array[String] = []
var negative_checks := 0

func _ready() -> void:
	var source := "res://geometry-deployment-levels.json" if "--deployment" in OS.get_cmdline_user_args() else "res://geometry-levels.json"
	master = JSON.parse_string(FileAccess.get_file_as_string(source))
	for fl in [1,2,3]:
		for a in master.floors[str(fl)].obstacles:
			var body := StaticBody2D.new()
			body.position = Vector2(a[0]+a[2]*0.5,a[1]+a[3]*0.5)
			body.collision_layer = 1<<fl
			body.collision_mask = 0
			var rect := RectangleShape2D.new()
			rect.size = Vector2(a[2],a[3])
			var col := CollisionShape2D.new()
			col.shape = rect
			body.add_child(col)
			add_child(body)
	shape.radius = 7
	var collider := CollisionShape2D.new()
	collider.shape = shape
	actor.add_child(collider)
	actor.collision_layer = 0
	actor.collision_mask = 1<<floor_id
	add_child(actor)
	var p: Array = master.itinerary[0].points[0]
	actor.position = Vector2(p[0],p[1])

func fail(message: String) -> void:
	push_error(message)
	set_physics_process(false)
	get_tree().quit(1)

func can_transfer(s: Dictionary) -> bool:
	if int(s.from_floor)!=floor_id: return false
	return actor.position.distance_to(Vector2(s.point[0],s.point[1]))<=30.01

func landing_clear(fl: int,p: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0,p)
	query.collision_mask = 1<<fl
	query.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

func transfer(s: Dictionary) -> bool:
	if not can_transfer(s): return false
	var target := Vector2(s.arrival[0],s.arrival[1])
	if not landing_clear(int(s.to_floor),target): return false
	floor_id = int(s.to_floor)
	actor.collision_mask = 1<<floor_id
	actor.position = target
	actor.velocity = Vector2.ZERO
	visited.append(str(s.id))
	return true

func _physics_process(delta: float) -> void:
	frames += 1
	if frames<3: return
	if frames>60000: fail("Cross-floor itinerary timed out at leg "+str(leg));return
	var segment: Dictionary = master.itinerary[leg]
	if int(segment.floor)!=floor_id: fail("Wrong itinerary floor");return
	var points: Array = segment.points
	if waypoint>=points.size():
		finish_leg(segment)
		return
	var p := Vector2(points[waypoint][0],points[waypoint][1])
	var diff := p-actor.position
	actor.velocity = diff.normalized()*minf(90,diff.length()/delta)
	actor.move_and_slide()
	if actor.position.distance_to(p)<0.15:
		reached += 1
		waypoint += 1

func finish_leg(segment: Dictionary) -> void:
	if segment.has("stair"):
		var s: Dictionary = segment.stair
		# No cross-floor or distant activation; data describes inherited geometry.
		var wrong: Dictionary = s.duplicate()
		wrong.from_floor = 99
		if can_transfer(wrong): fail("Accepted wrong-floor stair");return
		negative_checks += 1
		wrong = s.duplicate()
		wrong.point = [actor.position.x+100,actor.position.y]
		if can_transfer(wrong): fail("Accepted distant stair");return
		negative_checks += 1
		var count := 0
		for other in master.floors[str(floor_id)].stairs:
			if can_transfer(other): count += 1
		if count!=1: fail("Ambiguous stair selection");return
		if not transfer(s): fail("Invalid or blocked landing "+str(s.id));return
	leg += 1
	waypoint = 1
	if leg>=master.itinerary.size():
		if visited.size()!=10 or floor_id!=1: fail("Incomplete continuous stair itinerary");return
		var result := {"walk_legs":leg,"physics_waypoints":reached,"directed_stair_transfers":visited,"negative_checks":negative_checks,"failed":0,"scope":"independent real body collision/landing lab; not formal game transitions, pause, AI or congestion"}
		var file := FileAccess.open(str(master.output_dir)+"/"+str(master.get("prefix","hospital-levels"))+"-physics-B.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(result,"\t"))
		print(JSON.stringify(result))
		get_tree().quit()
	else:
		var expected: Array = master.itinerary[leg].points[0]
		if actor.position.distance_to(Vector2(expected[0],expected[1]))>0.15: fail("Itinerary silently teleported between walking legs")
