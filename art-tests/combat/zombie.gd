extends CharacterBody2D

var arena
const Types = preload("res://combat/zombie_types.gd")
var kind := "normal"
var stats: Dictionary = Types.DATA.normal
var max_health := 60.0
static var variant_frames: Dictionary = {}
var pose_frames: Dictionary = {}
var idle_clock := 0.0

func configure(value: String) -> void:
	kind = value if Types.DATA.has(value) else "normal"
	stats = Types.DATA[kind]
	max_health = float(stats.health); health = max_health
	if kind != "normal":
		if not variant_frames.has(kind):
			var directions := {}
			for direction in ["front","back","left"]:
				var frames: Array[Texture2D] = []
				for i in range(1,10):
					var path := "res://pixelsprite/zombie-%s/%s/frame_%02d.png" % [kind,direction,i]
					if ResourceLoader.exists(path): frames.append(load(path))
				directions[direction] = frames
			variant_frames[kind] = directions
		pose_frames = variant_frames[kind]
var home := Vector2.ZERO
var patrol := false
var health := 60.0
var state := "idle"
var last_seen := Vector2.ZERO
var facing := Vector2.DOWN
var attack_direction := Vector2.DOWN
var timer := 0.0
const TARGET_MEMORY := 8.0
var search_time := TARGET_MEMORY
var hit_player := false
var flash := 0.0
var animation_time := 0.0
var visual := Sprite2D.new()
var patrol_time := 0.0
var patrol_route = preload("res://expedition/patrol_route.gd").new()
static var walk_frames: Dictionary = {}
static var idle_frames: Dictionary = {}
var visual_direction := "front"
var moving_grace := 0.0
static var attack_frames: Dictionary = {}

func _ready() -> void:
	configure(kind)
	z_index = int(position.y)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	platform_floor_layers = 0; platform_wall_layers = 0
	collision_layer = 4
	collision_mask = 7
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7
	collider.shape = circle
	add_child(collider)
	if walk_frames.is_empty():
		for direction in ["front", "back", "left", "right"]:
			var frames: Array[Texture2D] = []
			var folder := "res://pixelsprite/zombie-walk/%s/" % direction
			for file in DirAccess.get_files_at(folder):
				if file.ends_with(".png"):
					frames.append(load(folder + file) as Texture2D)
			walk_frames[direction] = frames
			idle_frames[direction] = load("res://reference/zombie-redesign/four-directions/%s.png" % direction)
			var attacks: Array[Texture2D] = []
			for i in range(1, 5):
				var path := "res://pixelsprite/zombie-attack/%s/frame_%02d.png" % [direction, i]
				if ResourceLoader.exists(path): attacks.append(load(path))
			attack_frames[direction] = attacks
	add_child(visual)
	_update_visual(false)

func sees_player() -> bool:
	if arena.has_method("enemy_sees_player"):return arena.enemy_sees_player(self)
	return arena.health>0 and position.distance_to(arena.player.position)<=arena.aggro_radius() and arena.clear_line(position,arena.player.position)

func _physics_process(delta: float) -> void:
	if get_tree().paused:return
	idle_clock += delta
	flash = maxf(0,flash-delta)
	velocity = Vector2.ZERO
	if health<=0:
		hide()
		return
	var managed: bool=arena.has_method("update_pursuit_memory") and arena.update_pursuit_memory(self,delta)
	if not managed:
		# Fresh detection refreshes memory; losing range starts a continuous 8s timer.
		if sees_player():
			last_seen = arena.player.position; search_time = TARGET_MEMORY
			if state != "attack": state = "chase"
		elif state in ["chase","search","attack"]:
			search_time = maxf(0,search_time-delta)
			if arena.health <= 0: search_time = 0
			if search_time <= 0:
				if state != "attack": state = "return"
			elif arena.clear_line(position,arena.player.position):
				last_seen = arena.player.position
				if state != "attack": state = "chase"
			elif state == "chase": state = "search"
	if state == "attack":
		var previous_timer := timer
		timer += delta
		if timer>=float(stats.wind) and previous_timer<float(stats.wind)+float(stats.active) and not hit_player:
			if arena.in_sector(position,arena.player.position,attack_direction,float(stats.reach),70,7.0) and arena.clear_line(position,arena.player.position):
				arena.receive_zombie_hit(float(stats.damage),kind)
				hit_player = true
		if timer>=float(stats.wind)+float(stats.active)+float(stats.recover): state = ("chase" if arena.clear_line(position,arena.player.position) else "search") if search_time > 0 else "return"
	else:
		var lure: Dictionary={}
		if arena.get("traps")!=null and not sees_player():
			var index: int=arena.zombies.find(self)
			if index>=0 and index<arena.enemy_floors.size():lure=arena.traps.lure_target(position,"field",int(arena.enemy_floors[index]))
		if not lure.is_empty():
			if position.distance_to(lure.point)>8:velocity=arena.enemy_path_direction(self,lure.point)*float(stats.speed)
		elif state == "chase":
			if position.distance_to(arena.player.position)<=float(stats.start):
				state = "attack"
				attack_direction = position.direction_to(arena.player.position)
				facing = arena.cardinal(attack_direction)
				timer = 0
				hit_player = false
			else: velocity = arena.enemy_path_direction(self,last_seen)*float(stats.speed)
		elif state == "search":
			if position.distance_to(last_seen)>8:
				velocity = arena.enemy_path_direction(self,last_seen)*float(stats.speed)*65.0/75.0

		elif state == "return":
			velocity = arena.enemy_path_direction(self,home)*40
			if position.distance_to(home)<8: state = "idle"
		elif patrol_route.active():
			if patrol_route.looped and arena.has_method("player_clear_path"):
				patrol_route.advance_passed_straight_point(position, arena.player_clear_path)
			var waypoint: Vector2 = patrol_route.target(position, delta)
			var remaining := position.distance_to(waypoint)
			if remaining > patrol_route.arrival_distance:
				var speed := float(stats.speed)
				if patrol_route.looped:
					# A single physics step can be wider than the loop's arrival tolerance.
					speed = minf(speed, remaining / delta)
				velocity = arena.enemy_path_direction(self, waypoint) * speed
		elif patrol:
			patrol_time += delta
			var target := home+Vector2(sin(patrol_time*0.4)*25,0)
			velocity = position.direction_to(target)*25 if position.distance_to(target)>3 else Vector2.ZERO
	if velocity.length()>0:
		# Keep the current axis near diagonals; path corners must not flip every tick.
		if facing.x != 0 and absf(velocity.y) <= absf(velocity.x) * 1.3:
			facing = Vector2.RIGHT if velocity.x > 0 else Vector2.LEFT
		elif facing.y != 0 and absf(velocity.x) <= absf(velocity.y) * 1.3:
			facing = Vector2.DOWN if velocity.y > 0 else Vector2.UP
		else:
			facing = arena.cardinal(velocity)
	var previous_position := position
	move_and_slide()
	if arena.get("traps")!=null:
		var index: int=arena.zombies.find(self)
		if index>=0 and index<arena.enemy_floors.size():arena.traps.scan_actor(self,"field",int(arena.enemy_floors[index]),previous_position,position)
	if arena.has_method("after_pursuit_step"):arena.after_pursuit_step(self)
	var distance := position.distance_to(previous_position)
	var moving := distance > 0.001
	moving_grace = 0.12 if moving else maxf(0, moving_grace - delta)
	if moving: animation_time += distance / 75.0
	_update_visual(moving or moving_grace > 0)
	visual.modulate = Color("ffcccc") if flash>0 else Color.WHITE
	z_index = int(position.y)
	queue_redraw()

func _update_visual(moving: bool) -> void:
	var direction := "front"
	if facing == Vector2.UP: direction = "back"
	elif facing == Vector2.LEFT: direction = "left"
	elif facing == Vector2.RIGHT: direction = "right"
	if direction != visual_direction:
		visual_direction = direction
	visual.flip_h = false
	if kind != "normal" and pose_frames.get("left" if direction == "right" else direction,[]).size() == 9:
		var frames: Array = pose_frames["left" if direction == "right" else direction]
		var index := 0
		if state == "attack":
			index = 6 if timer < float(stats.wind) else 7 if timer < float(stats.wind)+float(stats.active) else 8
		elif moving:
			index = [3,4,5,4][int(animation_time*8.0)%4]
		else: index = int(idle_clock*2.0)%2
		visual.texture = frames[index]; visual.scale = Vector2.ONE
		visual.position = Vector2(0,-28); visual.flip_h = direction == "right"
		return
	var frames: Array = walk_frames.get(direction, [])
	var attacks: Array = attack_frames.get(direction, [])
	if state == "attack" and attacks.size() == 4:
		var index := 0
		if timer < 0.15: index = 0
		elif timer < 0.4: index = 1
		elif timer < 0.5: index = 2
		elif timer < 0.85: index = 3
		visual.texture = attacks[index]
		var attack_scale := 48.0 / (visual.texture.get_height() - 8.0)
		visual.scale = Vector2.ONE * attack_scale
		visual.position = Vector2(0, -(visual.texture.get_height() / 2.0 - 4.0) * attack_scale)
	elif not frames.is_empty():
		# Freeze a frame from this same sequence when idle; no unrelated static artwork.
		visual.texture = frames[int(animation_time*8.0) % frames.size()] if moving else frames[0]
		# Prepared frames share one canvas and feet line, with four-pixel margin.
		var factor := 48.0 / (visual.texture.get_height() - 8.0)
		visual.scale = Vector2.ONE * factor
		visual.position = Vector2(0, -(visual.texture.get_height() / 2.0 - 4.0) * factor)
	else:
		visual.texture = idle_frames[direction]
		visual.scale = Vector2.ONE * (48.0 / visual.texture.get_height())
		visual.position = Vector2(0, -24)

func receive_hit(damage: float,direction: Vector2,push: float) -> void:
	health = maxf(0,health-damage)
	flash = 0.15
	move_and_collide(direction*push)
	if health == 0:
		hide()
		collision_layer = 0
		collision_mask = 0
		if arena.has_method("school_enemy_died"):arena.school_enemy_died(self)
	queue_redraw()

func _draw() -> void:
	if health<=0: return
	if arena.has_method("can_observe") and not arena.can_observe(position): return
	draw_rect(Rect2(-12,-53,24,2),Color("343c39"))
	draw_rect(Rect2(-12,-53,24*clampf(health/max_health,0,1),2),Color("cf7966"))
	if state == "attack" and arena.debug_ranges:
		draw_line(Vector2.ZERO,attack_direction*float(stats.reach),Color("ffbc62") if timer<float(stats.wind) else Color("ff5151"),2)
	elif state == "search": draw_circle(Vector2(0,-58),2,Color("f4cb72"))
