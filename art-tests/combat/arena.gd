extends Node2D

signal attack_started(direction: Vector2, weapon: Dictionary)
signal target_hit(target, direction: Vector2, weapon: Dictionary)

const Zombie = preload("res://combat/zombie.gd")
const Hud = preload("res://combat/hud.gd")
const WallVisual = preload("res://combat/wall_visual.gd")
const WEAPONS := [
	{"name":"Knife", "reach":22.0, "angle":60.0, "targets":1, "damage":20.0, "wind":0.12, "active":0.08, "recover":0.25, "cost":12.0, "push":3.0, "exposure":6.0},
	{"name":"Club", "reach":32.0, "angle":80.0, "targets":1, "damage":30.0, "wind":0.20, "active":0.10, "recover":0.35, "cost":20.0, "push":12.0, "exposure":24.0},
	{"name":"Axe", "reach":34.0, "angle":110.0, "targets":3, "damage":40.0, "wind":0.35, "active":0.12, "recover":0.50, "cost":32.0, "push":8.0, "exposure":42.0}]
const MODES := {"walk":{"speed":90.0,"radius":80.0},"sneak":{"speed":50.0,"radius":45.0},"run":{"speed":135.0,"radius":125.0}}
var world_size := Vector2i(864,528)
var walls: Array[Rect2] = [Rect2(288,144,24,192),Rect2(480,288,144,24),Rect2(600,96,24,120)]
var navigation := AStarGrid2D.new()
var player := CharacterBody2D.new()
var sprite := Sprite2D.new()
var camera := Camera2D.new()
var animations: Dictionary = {}
var zombies: Array = []
var mode := "walk"
var facing := Vector2.DOWN
var weapon_index := 0
var health := 100.0
var stamina := 100.0
var exhausted := false
var regen_delay := 0.0
var exposure := 0.0
var exposure_time := 0.0
var attack_time := -1.0
var attack_direction := Vector2.DOWN
var attack_weapon: Dictionary = {}
var hit_targets: Array = []
var buffered := false
var animation_time := 0.0
var locomotion_moving := false
var feedback := ""
var feedback_time := 0.0
var flash := 0.0
const HIT_STUN_DURATION := 0.5
var hit_stun := 0.0
var debug_ranges := false
var attack_count := 0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for direction in ["front","back","left","right"]:
		var frames: Array[Texture2D] = []
		for i in range(1,10):
			frames.append(load("res://pixelsprite/walk-%s-raw/frame_%02d.png" % [direction,i]))
		animations[direction] = frames
	_build_walls()
	_build_navigation()
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	player.platform_floor_layers = 0; player.platform_wall_layers = 0
	player.collision_layer = 2
	player.collision_mask = 5
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7
	shape.shape = circle
	player.add_child(shape)
	player.add_child(sprite)
	sprite.position.y = -23
	add_child(player)
	player.add_child(camera)
	camera.position_smoothing_enabled = false
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_speed = 8
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y
	var layer := CanvasLayer.new()
	var hud = create_hud()
	hud.arena = self
	layer.add_child(hud)
	add_child(layer)
	reset()

func create_hud():
	return Hud.new()

func motion_input() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))

func _build_walls() -> void:
	for rect in walls:
		for y in range(int(rect.position.y), int(rect.end.y), 24):
			var section = WallVisual.new()
			section.position = Vector2(rect.position.x, y)
			section.footprint_size = Vector2(rect.size.x, minf(24, rect.end.y - y))
			section.z_index = y + int(section.footprint_size.y)
			add_child(section)
	for rect in walls + [Rect2(-24,-24,912,24),Rect2(-24,528,912,24),Rect2(-24,0,24,528),Rect2(864,0,24,528)]:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		var collider := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		collider.shape = box
		body.position = rect.get_center()
		body.add_child(collider)
		add_child(body)

func _build_navigation() -> void:
	# A same-sized floor switch must also discard the previous solid cells.
	navigation = AStarGrid2D.new()
	navigation.region = Rect2i(Vector2i.ZERO,world_size/24)
	navigation.cell_size = Vector2(24,24)
	navigation.offset = Vector2(12,12)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for x in range(navigation.region.size.x):
		for y in range(navigation.region.size.y):
			for rect in walls:
				if rect.grow(7).has_point(Vector2(x*24+12,y*24+12)):
					navigation.set_point_solid(Vector2i(x,y))

func reset() -> void:
	for zombie in zombies:
		remove_child(zombie)
		zombie.queue_free()
	zombies.clear()
	player.position = Vector2(168,240)
	player.velocity = Vector2.ZERO
	mode = "walk"
	facing = Vector2.DOWN
	health = 100
	hit_stun = 0
	stamina = 100
	exhausted = false
	attack_time = -1
	buffered = false
	exposure = 0
	exposure_time = 0
	regen_delay = 0
	for pos in [Vector2(218,320),Vector2(360,220),Vector2(500,160),Vector2(650,390),Vector2(680,390),Vector2(710,410)]:
		spawn_zombie(pos, zombies.size() % 2 == 1)
	feedback = "1 Knife   2 Club   3 Axe | R Restart | F1 Ranges"
	feedback_time = 5

func spawn_zombie(pos: Vector2, patrol := false, kind := "normal"):
	var zombie = Zombie.new()
	zombie.kind = kind
	zombie.arena = self
	zombie.position = pos
	zombie.home = pos
	zombie.patrol = patrol
	add_child(zombie)
	zombies.append(zombie)
	return zombie

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SHIFT: toggle_mode("run")
			KEY_CAPSLOCK: toggle_mode("sneak")
			KEY_J: request_attack()
			KEY_1, KEY_2, KEY_3:
				if attack_time < 0: weapon_index = event.physical_keycode - KEY_1
			KEY_R: reset()
			KEY_F1: debug_ranges = not debug_ranges
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		request_attack()

func toggle_mode(target: String) -> void:
	if health <= 0: return
	if target == "run" and exhausted:
		message("Recover stamina before running")
		return
	mode = "walk" if mode == target else target

func message(value: String) -> void:
	feedback = value
	feedback_time = 2

func request_attack() -> void:
	if health <= 0 or hit_stun > 0: return
	if attack_time >= 0:
		var total := float(attack_weapon.wind + attack_weapon.active + attack_weapon.recover)
		if attack_time >= total - 0.12: buffered = true
		return
	var selected: Dictionary = WEAPONS[weapon_index]
	if stamina < float(selected.cost):
		message("Not enough stamina")
		return
	attack_weapon = selected
	attack_direction = facing
	attack_time = 0
	hit_targets.clear()
	buffered = false
	stamina -= float(selected.cost)
	regen_delay = 1
	attack_count += 1
	attack_started.emit(attack_direction, attack_weapon)

func _physics_process(delta: float) -> void:
	locomotion_moving = false
	feedback_time = maxf(0,feedback_time-delta)
	flash = maxf(0,flash-delta)
	exposure_time = maxf(0,exposure_time-delta)
	if exposure_time == 0: exposure = 0
	regen_delay = maxf(0,regen_delay-delta)
	if health > 0:
		var stunned := hit_stun > 0
		hit_stun = maxf(0,hit_stun-delta)
		var input := Vector2.ZERO if stunned else motion_input()
		if input != Vector2.ZERO and attack_time < 0:
			facing = cardinal(input)
		if mode == "run" and input != Vector2.ZERO:
			stamina = maxf(0,stamina-12*delta)
			regen_delay = 1
			if stamina == 0:
				exhausted = true
				mode = "walk"
		elif regen_delay == 0 and attack_time < 0:
			stamina = minf(stamina_limit(),stamina+15*delta*stamina_recovery_scale())
		if exhausted and stamina >= 20: exhausted = false
		player.velocity = input.normalized()*float(MODES[mode].speed)*movement_scale()*(0.5 if attack_time >= 0 else 1.0)
		var previous_position := player.position
		player.move_and_slide()
		# Animate actual displacement: holding movement against a wall is still idle.
		locomotion_moving = player.position.distance_squared_to(previous_position) > 0.0001
		animation_time = animation_time + delta * (float(MODES[mode].speed)/90.0) if locomotion_moving else 0
		_update_attack(delta)
	_update_sprite()
	queue_redraw()

func _update_attack(delta: float) -> void:
	if attack_time < 0: return
	attack_time += delta
	var wind := float(attack_weapon.wind)
	if attack_time >= wind and attack_time < wind + float(attack_weapon.active):
		var candidates: Array = []
		for z in zombies:
			if z.visible and z.health > 0 and not z in hit_targets and in_sector(player.position,z.position,attack_direction,float(attack_weapon.reach),float(attack_weapon.angle),7.0) and clear_line(player.position,z.position):
				candidates.append(z)
		candidates.sort_custom(func(a,b): return player.position.distance_squared_to(a.position)<player.position.distance_squared_to(b.position))
		for z in candidates:
			if hit_targets.size() >= int(attack_weapon.targets): break
			hit_targets.append(z)
			z.receive_hit(float(attack_weapon.damage),attack_direction,float(attack_weapon.push))
			target_hit.emit(z, attack_direction, attack_weapon)
			exposure = float(attack_weapon.exposure)
			exposure_time = 1.5
	if attack_time >= wind + float(attack_weapon.active) + float(attack_weapon.recover):
		attack_time = -1
		if buffered:
			buffered = false
			request_attack()

func receive_zombie_hit(amount: float,_kind: String) -> void:
	receive_damage(amount)

func receive_damage(amount: float) -> void:
	if health <= 0 or amount <= 0: return
	health = maxf(0,health-amount)
	hit_stun = HIT_STUN_DURATION
	player.velocity = Vector2.ZERO
	attack_time = -1
	buffered = false
	flash = 0.15
	if health == 0:
		player.velocity = Vector2.ZERO
		attack_time = -1
		buffered = false
		message("Run ended. Press R to restart")

func aggro_radius() -> float:
	return float(MODES[mode].radius)+exposure

func clear_line(a: Vector2,b: Vector2) -> bool:
	for rect in walls:
		if rect.has_point(a) or rect.has_point(b): return false
		var p := rect.position
		var q := rect.end
		for edge in [[p,Vector2(q.x,p.y)],[Vector2(q.x,p.y),q],[q,Vector2(p.x,q.y)],[Vector2(p.x,q.y),p]]:
			if Geometry2D.segment_intersects_segment(a,b,edge[0],edge[1]) != null: return false
	return true

func path_direction(a: Vector2,b: Vector2) -> Vector2:
	if clear_line(a,b): return a.direction_to(b)
	var start := Vector2i(clampi(int(a.x/24),0,navigation.region.size.x-1),clampi(int(a.y/24),0,navigation.region.size.y-1))
	var finish := Vector2i(clampi(int(b.x/24),0,navigation.region.size.x-1),clampi(int(b.y/24),0,navigation.region.size.y-1))
	if navigation.is_point_solid(start) or navigation.is_point_solid(finish): return Vector2.ZERO
	var path := navigation.get_point_path(start,finish)
	if path.size()<2: return Vector2.ZERO
	return a.direction_to(path[1])

func cardinal(value: Vector2) -> Vector2:
	if absf(value.x)>absf(value.y): return Vector2.RIGHT if value.x>0 else Vector2.LEFT
	return Vector2.DOWN if value.y>0 else Vector2.UP

func in_sector(origin: Vector2,target: Vector2,direction: Vector2,reach: float,degrees: float,target_radius: float = 0.0) -> bool:
	var offset := target-origin
	if offset.length()<0.01: return true
	var half := deg_to_rad(degrees/2)
	var angle := absf(direction.angle_to(offset))
	# Test the actual circular body against the sector, not only its foot-center.
	if angle <= half:
		return offset.length() <= reach+target_radius
	if target_radius <= 0: return false
	for side in [-1,1]:
		var edge := direction.rotated(half*side)*reach
		var closest := Geometry2D.get_closest_point_to_segment(offset,Vector2.ZERO,edge)
		if offset.distance_to(closest) <= target_radius: return true
	return false

func _update_sprite() -> void:
	# Offset the child camera by the fractional player position, preserving physics precision.
	camera.position = player.global_position.round()-player.global_position
	var direction := "front"
	if facing == Vector2.UP: direction = "back"
	elif facing == Vector2.LEFT: direction = "left"
	elif facing == Vector2.RIGHT: direction = "right"
	var frames: Array = animations[direction]
	sprite.texture = frames[int(animation_time*8)%9]
	sprite.scale = Vector2.ONE*(48.0/sprite.texture.get_height())
	sprite.modulate = Color("ff8989") if flash>0 else Color.WHITE
	player.z_index = int(player.position.y)

func _draw() -> void:
	draw_rect(Rect2(0,0,864,528),Color("263533"))
	for x in range(0,865,24): draw_line(Vector2(x,0),Vector2(x,528),Color("30413e"))
	for y in range(0,529,24): draw_line(Vector2(0,y),Vector2(864,y),Color("30413e"))
	if debug_ranges:
		draw_arc(player.position,aggro_radius(),0,TAU,64,Color(0.9,0.7,0.3,0.5),1)
	if attack_time >= 0 and debug_ranges:
		var angle := attack_direction.angle()
		var half := deg_to_rad(float(attack_weapon.angle)/2)
		var points := PackedVector2Array([player.position])
		for i in range(13): points.append(player.position+Vector2.from_angle(angle-half+2*half*i/12)*float(attack_weapon.reach))
		var active := attack_time>=float(attack_weapon.wind) and attack_time<float(attack_weapon.wind+attack_weapon.active)
		draw_colored_polygon(points,Color(1,0.8,0.35,0.65 if active else 0.15))

func enemy_path_direction(enemy, target: Vector2) -> Vector2:
	return path_direction(enemy.position,target)

# Overridden by the survival run; defaults keep the combat lab unchanged.
func movement_scale() -> float:
	return 1.0
func stamina_recovery_scale() -> float:
	return 1.0
func stamina_limit() -> float:
	return 100.0
