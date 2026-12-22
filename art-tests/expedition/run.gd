extends "res://combat/arena.gd"

signal presentation_changed(state: Dictionary)
var presentation_cache: Dictionary = {}

const Bag = preload("res://expedition/bag.gd")
const Items = preload("res://expedition/items.gd")
const Store = preload("res://expedition/save_store.gd")
const Interface = preload("res://expedition/interface.gd")
const Feedback = preload("res://expedition/combat_feedback.gd")
const Survival = preload("res://systems/survival.gd")
var survival = Survival.new()
var medical=preload("res://systems/injury_state.gd").new()
var medical_pause:=false
var homestead
var thermal
var power
var drops
var merchant
var container_gates
var backpacks=preload("res://expedition/backpack_loadout.gd").new()
var construction
var home_site
var weather=preload("res://systems/home_weather.gd").new()
var utilities
var fire_defense
var fire_items
var traps
var home_durability
var raids
var repairs
var gate_work
var garage
var logistics
var trip_travel:=TRAVEL
var maintenance
var training
var armor_work
var hunting
var legacy_world_bodies: Array = []
var legacy_world_visuals: Array = []
var field_walls: Array = []
var field_size := Vector2i(864,528)
var sleep_progress := 0.0
var sleep_energy_pending:=0.0
var sleeping := false
var sleep_station:="bed"
var sleep_hours_left:=0
var sleep_selected_hours:=1
var travelling:=false
var cold_environment: Dictionary={} # Explicit weather adapter; empty means no travel/field weather has been authored.
var leisure_kind:=""
var leisure_station:=""
var leisure_elapsed:=0.0
var combat_feedback
var activity_visual
const SEARCH_LIMIT := 500.0
const MAP_LIMIT := 600.0
const FIELD_RATE := 36.0
const TRAVEL := 10800.0
var save_path := "res://saves/run.json"
var bag = Bag.new()
var stash: Dictionary = {}
var storage_grids: Dictionary = {}
const STORAGE_SIZES = [Vector2i(6,4),Vector2i(8,5),Vector2i(6,4),Vector2i(8,5),Vector2i(6,4)]

func store_totals(index: int) -> Dictionary:
	return stash if index < 0 else containers[index].loot

func grid_for_store(index: int = -1):
	# First actual shared facility: 4×6 material cabinet. Other facilities follow later.
	var size: Vector2i = Vector2i(4,6) if index < 0 else container_size(index)
	var totals := store_totals(index)
	var positive: Dictionary = {}
	for id in totals:
		if int(totals[id]) > 0: positive[id] = int(totals[id])
	if not storage_grids.has(index) or storage_grids[index].totals() != positive:
		var grid = Bag.new(size.x,size.y)
		for id in positive:
			var remaining: int = grid.add(id,positive[id])
			assert(remaining == 0,"Initial storage inventory exceeds capacity")
		storage_grids[index] = grid
	return storage_grids[index]

func current_grid():
	if not accessible_store(): return null
	if ui.page=="trunk":return garage.trunk(garage.cargo_car)
	if phase=="home" and construction!=null: return construction.current_grid()
	return grid_for_store(-1 if phase == "home" else ui.loot_container)

func sync_store(index: int) -> void:
	var totals := store_totals(index)
	for id in totals: totals[id] = 0
	totals.merge(storage_grids[index].totals(),true)

func deposit_to_warehouse() -> void:
	if home_site!=null and home_site.stations.storage.get("destroyed",false): return
	var grid = grid_for_store()
	for i in range(bag.entries.size()-1,-1,-1):
		var entry: Dictionary = bag.entries[i]
		var remaining: int = grid.add(entry.id,int(entry.quantity),float(entry.get("expires_at",-1)),entry)
		bag.remove(i,int(entry.quantity)-remaining)
	sync_store(-1)
var equipment: Array = ["knife", "club"]
var active_slot := 0
var phase := "home"
var world_time := 28800.0
var map_elapsed := 0.0
var extraction_elapsed := 0.0
var extraction_eligible := false
var extraction_zone := -1
var completed_trips := 0
var containers: Array = []
var container_sprites: Array[Sprite2D] = []
var container_bodies: Array[StaticBody2D] = []
var exits: Array[Vector2] = [Vector2(72, 408), Vector2(804, 72)]
var intent := ""
var destination := Vector2.ZERO
var target_enemy
var target_container := -1
var searching := -1
var ui
var autosave := 0.0
var loaded := false
var persistence_enabled := false
var idle_animations: Dictionary = {}
var idle_time := 0.0

func create_hud():
	ui = Interface.new()
	return ui

func _ready() -> void:
	backpacks.arena=self
	for direction in ["front", "back", "left", "right"]:
		var frames: Array[Texture2D] = []
		for i in range(1,5):
			frames.append(load("res://pixelsprite/survivor-idle/%s/frame_%02d.png" % [direction,i]))
		idle_animations[direction] = frames
	if OS.get_cmdline_user_args().has("isolated-test"):
		save_path = "res://saves/test-run.json"
	super._ready()
	normalize_walk_frames()
	field_walls=walls.duplicate(); field_size=world_size
	for child in get_children():
		if child is StaticBody2D: legacy_world_bodies.append(child)
		elif child.get_script()==WallVisual: legacy_world_visuals.append(child)
	home_site=load("res://expedition/home_site.gd").new(); home_site.arena=self; add_child(home_site)
	construction=load("res://expedition/construction.gd").new(); construction.arena=self; construction.z_index=2001; add_child(construction)
	combat_feedback = Feedback.new(); combat_feedback.arena = self
	add_child(combat_feedback)
	containers = create_containers()
	for entry in containers:
		var prop := Sprite2D.new()
		prop.position = Vector2(entry.position[0], entry.position[1])
		add_child(prop)
		container_sprites.append(prop)
		# Top-down collision occupies the base, rather than the tall artwork.
		var body := StaticBody2D.new()
		body.position = prop.position + Vector2(0, -5)
		body.collision_layer = 1
		body.collision_mask = 0
		var collider := CollisionShape2D.new()
		var footprint := RectangleShape2D.new()
		footprint.size = Vector2(24, 10)
		collider.shape = footprint
		body.add_child(collider)
		add_child(body)
		container_bodies.append(body)
	container_gates=load("res://expedition/container_gates.gd").new();container_gates.arena=self;add_child(container_gates)
	homestead=load("res://expedition/homestead_production.gd").new(); homestead.arena=self; homestead.z_index=2002; add_child(homestead)
	power=load("res://expedition/home_power.gd").new(); power.arena=self; add_child(power)
	thermal=load("res://expedition/plant_climate.gd").new();thermal.arena=self;thermal.z_index=2002;add_child(thermal)
	drops=load("res://expedition/world_drops.gd").new(); drops.arena=self; add_child(drops)
	merchant=load("res://expedition/home_merchant.gd").new();merchant.arena=self;add_child(merchant)
	Bag.calendar=world_time
	survival.calendar=world_time
	for index in range(-1,containers.size()): grid_for_store(index)
	var data: Dictionary = Store.read(save_path, valid_save) if persistence_enabled else {}
	set_phase("home")
	if not data.is_empty(): restore_run(data)
	else: set_phase("home")
	if not loaded and data.is_empty():
		bag.add("water",2); bag.add("can",1); bag.add("wood",3); bag.add("cloth_bag",1)
		if not OS.get_cmdline_user_args().has("no-starting-supplies"):
			load("res://expedition/test_starting_supplies.gd").install(self)
	home_durability=load("res://expedition/home_durability.gd").new();home_durability.arena=self;add_child(home_durability)
	raids=load("res://expedition/home_raid.gd").new();raids.arena=self;raids.z_index=2003;add_child(raids)
	repairs=load("res://expedition/home_repairs.gd").new();repairs.arena=self;repairs.z_index=2002;add_child(repairs)
	gate_work=load("res://expedition/gate_work.gd").new();gate_work.arena=self;gate_work.z_index=2002;add_child(gate_work)
	activity_visual=load("res://expedition/activity_visual.gd").new();activity_visual.arena=self;add_child(activity_visual)
	hunting=load("res://expedition/hunting.gd").new();hunting.arena=self;hunting.z_index=2001;add_child(hunting)
	armor_work=load("res://expedition/armor_work.gd").new();armor_work.arena=self;armor_work.z_index=2001;add_child(armor_work)
	training=load("res://expedition/treadmill.gd").new();training.arena=self;training.z_index=2001;add_child(training)
	maintenance=load("res://expedition/facility_maintenance.gd").new();maintenance.arena=self;maintenance.z_index=2002;add_child(maintenance)
	utilities=load("res://expedition/home_utilities.gd").new();utilities.arena=self;add_child(utilities)
	fire_defense=load("res://expedition/fire_defense.gd").new();fire_defense.arena=self;fire_defense.z_index=2004;add_child(fire_defense)
	fire_items=load("res://expedition/fire_items.gd").new();fire_items.arena=self;fire_items.z_index=2005;add_child(fire_items)
	traps=load("res://expedition/trap_items.gd").new();traps.arena=self;traps.z_index=2005;add_child(traps)
	garage=load("res://expedition/garage_work.gd").new();garage.arena=self;garage.z_index=2002;add_child(garage)
	logistics=load("res://expedition/drone_logistics.gd").new();logistics.arena=self;add_child(logistics)
	weather.forecast(world_time)
	loaded = true
	feedback=""
	ui.rebuild()
	get_tree().auto_accept_quit = false

	publish_presentation()

func create_containers() -> Array:
	return [
		{"position": [156, 156], "name": "住宅抽屉", "duration": 2.0, "progress": 0.0, "loot": {"paper": 12, "thread": 8, "bandage": 2}},
		{"position": [240, 360], "name": "材料柜", "duration": 4.0, "progress": 0.0, "loot": {"wood": 18, "iron": 12, "cloth": 6}},
		{"position": [420, 144], "name": "食品柜", "duration": 4.0, "progress": 0.0, "loot": {"can": 4, "ration": 3, "water": 3, "seeds": 6}},
		{"position": [552, 384], "name": "工具箱", "duration": 6.0, "progress": 0.0, "loot": {"parts": 12, "axe": 1, "iron": 10}},
		{"position": [744, 216], "name": "贵重物资箱", "duration": 6.0, "progress": 0.0, "loot": {"gold": 5, "electronics": 6, "medicine": 2}}]

func container_size(index: int) -> Vector2i:
	var custom: Array = containers[index].get("capacity",[])
	return Vector2i(int(custom[0]),int(custom[1])) if custom.size() == 2 else STORAGE_SIZES[index]

func reset() -> void:
	# Base setup needs its battle reset; gameplay never uses R to erase a saved run.
	super.reset()

func set_phase(value: String) -> void:
	if value!="field" and container_gates!=null:container_gates.cancel()
	phase = value
	for enemy in zombies:
		var enabled: bool=phase=="field" and health>0 and enemy.health>0
		enemy.visible=enabled; enemy.set_physics_process(enabled)
		enemy.collision_layer=4 if enabled else 0; enemy.collision_mask=7 if enabled else 0
	for prop in container_sprites: prop.visible = phase == "field"
	for i in range(container_bodies.size()):
		container_bodies[i].position = container_position(i) + Vector2(0, -5)
		container_bodies[i].collision_layer = 1 if phase == "field" else 0
	if ui != null:
		ui.menu_open = phase == "ended"
		if phase == "home": ui.page = "storage"
		ui.sync_pause()
	if home_site!=null:
		if phase=="home": home_site.level=0
		home_site.refresh()
		if phase=="home":
			cancel_command(); player.position=home_site.ARRIVAL; player.velocity=Vector2.ZERO
		elif phase=="field" and not has_method("apply_floor"):
			world_size=field_size; walls.assign(field_walls); _build_navigation()
			camera.limit_right=world_size.x; camera.limit_bottom=world_size.y
		camera.reset_physics_interpolation(); camera.reset_smoothing()
	queue_redraw()
	publish_presentation()

func cancel_command() -> void:
	if raids!=null:raids.gate_action=-1
	if container_gates!=null:container_gates.cancel()
	if drops!=null: drops.pending=-1
	intent = ""
	if home_site!=null: home_site.pending=""
	searching = -1
	target_enemy = null
	target_container = -1

func motion_input() -> Vector2:
	if phase=="home" and home_site!=null: return home_site.movement()
	if phase != "field": return Vector2.ZERO
	var manual := super.motion_input()
	if manual != Vector2.ZERO:
		cancel_command()
		return manual
	if intent=="pickup" and drops!=null: return drops.movement()
	if intent == "": return Vector2.ZERO
	var goal := destination
	var reach := 4.0
	if intent == "enemy":
		if not is_instance_valid(target_enemy) or target_enemy.health <= 0 or not can_observe(target_enemy.position):
			cancel_command()
			return Vector2.ZERO
		goal = target_enemy.position
		reach = float(WEAPONS[weapon_index].reach) - 2.0
	elif intent == "container":
		goal = container_position(target_container)
		reach = 25.0
	if player.position.distance_to(goal) <= reach and clear_line(player.position, goal):
		var action := intent
		if action == "enemy" and attack_time >= 0: return Vector2.ZERO
		intent = ""
		if action == "enemy" and attack_time < 0:
			facing = cardinal(goal - player.position)
			request_attack()
		elif action == "container": begin_search(target_container)
		return Vector2.ZERO
	return path_direction(player.position, goal)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		medical_pause=false
		if raids!=null:raids.blocked_work=false
		if maintenance!=null and maintenance.jobs.has(home_site.nearest()) and phase=="home" and not ui.menu_open:
			get_viewport().set_input_as_handled();return
		if training!=null and training.station_id!="" and phase=="home" and not ui.menu_open:
			get_viewport().set_input_as_handled();return
		if armor_work!=null and armor_work.jobs.has(home_site.nearest()) and phase=="home" and not ui.menu_open:
			get_viewport().set_input_as_handled();return
		if leisure_kind!="" and phase=="home" and not ui.menu_open:
			get_viewport().set_input_as_handled();return
	if drops!=null and drops.handle_input(event): get_viewport().set_input_as_handled(); return
	if repairs!=null and repairs.handle_input(event):get_viewport().set_input_as_handled();return
	if gate_work!=null and gate_work.handle_input(event):get_viewport().set_input_as_handled();return
	if garage!=null and garage.handle_input(event):get_viewport().set_input_as_handled();return
	if homestead!=null and homestead.handle_input(event): get_viewport().set_input_as_handled(); return
	if maintenance!=null and maintenance.handle_input(event):get_viewport().set_input_as_handled();return
	if construction!=null and construction.handle_input(event): get_viewport().set_input_as_handled(); return
	if phase=="home" and home_site!=null and not ui.menu_open:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
			var id: String=home_site.nearest()
			if id=="workbench" and ui.workbench.order.state in ["ready","working"]: return
			if id!="": home_site.interact(id); get_viewport().set_input_as_handled(); return
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if sleeping: stop_sleep()
			var point:=get_global_mouse_position()
			if defending():
				for enemy in zombies:
					if enemy.visible and enemy.health>0 and Rect2(enemy.position-Vector2(12,48),Vector2(24,54)).has_point(point):cancel_command();target_enemy=enemy;intent="enemy";get_viewport().set_input_as_handled();return
			var id: String=home_site.point_target(point)
			if id!="": home_site.command(id)
			else: cancel_command(); destination=point.clamp(Vector2(42,42),Vector2(world_size)-Vector2(42,42)); intent="move"
			get_viewport().set_input_as_handled(); return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_B:
				ui.toggle_character()
			KEY_SHIFT:
				if not ui.menu_open: toggle_mode("run")
			KEY_CTRL:
				if event.location != KEY_LOCATION_RIGHT and not ui.menu_open: toggle_mode("sneak")
			KEY_F: switch_weapon()
			KEY_E:
				if phase == "field":
					var nearest := -1
					var distance := 26.0
					for i in range(containers.size()):
						if not container_sprites[i].visible or not can_observe(container_position(i)): continue
						var d := player.position.distance_to(container_position(i))
						if d < distance: nearest = i; distance = d
					if nearest >= 0: cancel_command(); begin_search(nearest)
			KEY_J: cancel_command(); request_attack()
			KEY_F1: debug_ranges = not debug_ranges
	if not event is InputEventMouseButton or not event.pressed or (phase != "field" and not (phase=="home" and defending())): return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		cancel_command()
		request_attack()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		cancel_command()
		var point := get_global_mouse_position()
		for enemy in zombies:
			if enemy.visible and enemy.health > 0 and can_observe(enemy.position) and Rect2(enemy.position - Vector2(12, 48), Vector2(24, 54)).has_point(point):
				target_enemy = enemy
				intent = "enemy"
				return
		for i in range(containers.size()):
			if container_sprites[i].visible and can_observe(container_position(i)) and container_hit(i,point):
				target_container = i
				intent = "container"
				return
		destination = point.clamp(Vector2(8, 8), Vector2(world_size)-Vector2(8,8))
		intent = "move"

func defending() -> bool:
	return home_durability!=null and home_durability.ledger.live
func labor_allowed(notify:=false) -> bool:
	if not defending():return true
	if notify:message("袭击进行中，只能防御；工作与原料已保留")
	return false

func request_attack() -> void:
	if traps!=null and traps.busy():return
	if fire_items!=null and fire_items.busy():return
	if (phase != "field" and not (phase=="home" and defending())) or equipment[active_slot] == "": return
	searching = -1
	super.request_attack()

func switch_weapon() -> void:
	select_weapon(1 - active_slot)

func select_weapon(slot: int) -> void:
	if slot < 0 or slot > 1 or phase == "ended": return
	if attack_time >= 0: message("收招结束后才能换武器"); return
	active_slot = slot
	weapon_index = maxi(0,Items.weapon(equipment[active_slot]))
	ui.rebuild()
	save_run()

func container_hit(index: int,point: Vector2) -> bool:
	return Rect2(container_position(index)-Vector2(16,28),Vector2(32,36)).has_point(point)

func container_position(index: int) -> Vector2:
	return Vector2(containers[index].position[0], containers[index].position[1])

func container_access_line(index: int) -> bool:
	return clear_line(player.position,container_position(index))

func begin_search(index: int) -> void:
	if hit_stun > 0: return
	if index < 0 or index >= containers.size() or phase != "field": return
	if not container_sprites[index].visible or not can_observe(container_position(index)): return
	if player.position.distance_to(container_position(index)) > 26 or not container_access_line(index): return
	if container_gates!=null and container_gates.locked(index):container_gates.begin(index);return
	if container_gates!=null:container_gates.cancel()
	var entry: Dictionary = containers[index]
	if float(entry.progress) >= float(entry.duration):
		ui.page="storage"; ui.loot_container = index; ui.menu_open = true; ui.rebuild(); return
	if map_elapsed >= SEARCH_LIMIT: message("搜索期已结束，请撤离"); return
	if attack_time >= 0: return
	searching = index
	message("搜索中：移动或受击会中断，进度保留")

func _physics_process(delta: float) -> void:
	if not loaded or get_tree().paused: return
	var trap_action: bool=traps!=null and traps.busy()
	if fire_defense!=null and not defending():fire_defense.advance(delta,false)
	idle_time += delta
	if phase == "field":
		super._physics_process(delta)
		if phase!="field":return
		advance_calendar(delta * FIELD_RATE, true, 5.0)
		if phase!="field":return
		map_elapsed += delta
		if container_gates!=null:container_gates.tick(delta)
		if searching >= 0:
			if map_elapsed >= SEARCH_LIMIT or player.velocity.length() > 0.1 or attack_time >= 0:
				searching = -1
			else:
				var entry: Dictionary = containers[searching]
				entry.progress = minf(float(entry.duration), float(entry.progress) + delta)
				if float(entry.progress) >= float(entry.duration):
					ui.page="storage"; ui.loot_container = searching; searching = -1; ui.menu_open = true; ui.rebuild(); save_run()
		update_extraction(delta)
		if health <= 0: end_run("主角死亡，本次生存结束")
	elif phase=="home":
		super._physics_process(delta)
		if phase!="home":return
		if raids!=null and not defending():raids.advance_gate(delta)
		if not ui.menu_open and not sleeping:
			if trap_action:
				advance_calendar(delta * (36.0 if defending() else 6.0))
			else:
				var worked: float=training.advance(delta) if training!=null else 0.0
				if worked<=0 and armor_work!=null:worked=armor_work.advance(delta)
				if worked<=0:worked=advance_leisure(delta)
				if worked<=0 and maintenance!=null:worked=maintenance.advance(delta)
				if worked<=0:worked=repairs.advance(delta) if repairs!=null else 0.0
				if worked<=0 and gate_work!=null:worked=gate_work.advance(delta)
				if worked<=0 and garage!=null:worked=garage.advance(delta)
				if worked<=0:worked=homestead.advance_work(delta) if homestead!=null and not defending() else 0.0
				if worked<=0: worked=construction.advance(delta) if construction!=null else 0.0
				if worked<=0: worked=ui.workbench.advance_work(delta)
				if worked<=0: advance_calendar(delta * (36.0 if defending() else 6.0))
	else:
		locomotion_moving=false; _update_sprite()
	if sleeping and phase == "home": update_sleep(delta)
	if activity_visual!=null:activity_visual.tick(delta)
	update_props()
	if combat_feedback != null: combat_feedback.tick(delta)
	autosave += delta
	if autosave >= 5: autosave = 0; save_run()
	queue_redraw()
	publish_presentation()

func presentation_state() -> Dictionary:
	var progress := 0.0
	var search_name := ""
	if searching >= 0 and searching < containers.size():
		progress = float(containers[searching].progress) / float(containers[searching].duration)
		search_name = containers[searching].name
	var result: Dictionary={"survival":survival.snapshot(), "health":health, "stamina":stamina, "stamina_max":stamina_limit(), "phase":phase, "world_minute":int(world_time / 60), "elapsed":int(map_elapsed), "extraction":extraction_elapsed, "equipment":equipment.duplicate(), "active_slot":active_slot, "search_progress":progress, "search_name":search_name}
	result.defending=defending()
	if raids!=null:result.raid_stage=raids.schedule.stage;result.raid_day=int((raids.Schedule.FIRST+raids.schedule.index*raids.Schedule.INTERVAL)/86400)+1
	if raids!=null and raids.gate_action>=0:
		result.home_gate_action=("关门" if raids.gate_open else "开门");result.home_gate_progress=raids.gate_action/1.5
	if container_gates!=null and container_gates.active>=0:
		result.tool_action=container_gates.describe(container_gates.active);result.tool_progress=float(containers[container_gates.active].tool_progress)/float(container_gates.RULES.data.seconds)
	return result

# Normalize existing PixelSprite source frames once to the idle animation's
# logical pixel grid. Keep source files intact and a fixed scale per direction.
func clean_walk_image(texture: Texture2D) -> Image:
	var image := texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel := image.get_pixel(x,y)
			if pixel.a < 96.0/255.0: image.set_pixel(x,y,Color.TRANSPARENT)
	return image

func normalize_walk_frames() -> void:
	for direction in animations:
		var source: Array = animations[direction]
		var heights: Array[int] = []
		for texture in source:
			heights.append(clean_walk_image(texture).get_used_rect().size.y)
		heights.sort()
		var factor := 44.0 / float(heights[heights.size()/2])
		var frames: Array[Texture2D] = []
		for texture in source:
			var image: Image = clean_walk_image(texture)
			image.convert(Image.FORMAT_RGBA8)
			image.resize(maxi(1,roundi(image.get_width()*factor)),maxi(1,roundi(image.get_height()*factor)),Image.INTERPOLATE_NEAREST)
			var bounds := image.get_used_rect()
			var canvas := Image.create(96,88,false,Image.FORMAT_RGBA8)
			canvas.fill(Color.TRANSPARENT)
			var offset := Vector2i(48-roundi(bounds.get_center().x),80-bounds.end.y)
			canvas.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),offset)
			frames.append(ImageTexture.create_from_image(canvas))
		animations[direction]=frames

func _update_sprite() -> void:
	sprite.flip_h = false; sprite.position = Vector2(0,-23)
	super._update_sprite()
	if locomotion_moving:
		sprite.scale=Vector2.ONE; sprite.position=Vector2(0,-36)
		idle_time = 0
	elif not idle_animations.is_empty():
		var direction := "front"
		if facing == Vector2.UP: direction = "back"
		elif facing == Vector2.LEFT: direction = "left"
		elif facing == Vector2.RIGHT: direction = "right"
		var frames: Array = idle_animations[direction]
		sprite.texture = frames[int(idle_time * 4) % frames.size()]
		sprite.scale = Vector2.ONE; sprite.position = Vector2(0,-36)

func publish_presentation() -> void:
	var state := presentation_state()
	if state != presentation_cache:
		presentation_cache = state
		presentation_changed.emit(state)

func update_extraction(delta: float) -> void:
	if phase != "field": return
	var zone := -1
	for i in range(exits.size()):
		if player.position.distance_to(exits[i]) < 24: zone = i; break
	if zone != extraction_zone:
		extraction_elapsed = 0
		extraction_eligible = zone >= 0 and map_elapsed < MAP_LIMIT
		extraction_zone = zone
	if zone >= 0 and extraction_eligible:
		extraction_elapsed += delta
		if extraction_elapsed >= 5: extract(); return
	if map_elapsed >= MAP_LIMIT and not extraction_eligible: end_run("错过撤离期限，本次生存结束")

func extract() -> void:
	if phase != "field": return
	cancel_command(); attack_time = -1; buffered = false; ui.loot_container = -1
	travelling=true
	advance_calendar(trip_travel)
	travelling=false
	if phase == "ended": return
	deposit_to_warehouse()
	completed_trips += 1
	cancel_command()
	attack_time = -1; buffered = false
	ui.loot_container = -1
	set_phase("home")
	message("撤离成功，仓库满，未入库物资留在背包" if not bag.entries.is_empty() else "撤离成功，物资已入库；可准备下一次出发")
	ui.rebuild()
	save_run()

func deploy() -> void:
	if phase != "home": return
	if home_site!=null and not home_site.accessible("gate"): message("请到院门旁准备出发"); return
	if raids!=null and raids.departure_blocked():message("尸群封锁，不能新外出；仍可在家准备");return
	if not survival.can_accelerate(): message("先补充食物和饮水，才能出发"); return
	if garage!=null and garage.departure_issue()!="":message(garage.departure_issue());return
	var cost := departure_energy()
	if survival.energy+0.00001 < cost: message("去程需要%.1f精力，当前不足；未扣费" % cost); return
	if garage!=null and not garage.commit_departure():return
	survival.energy=maxf(0,survival.energy-cost)
	trip_travel=TRAVEL*(garage.factor() if garage!=null else 1.0)
	travelling=true
	advance_calendar(trip_travel)
	travelling=false
	if phase == "ended": return
	map_elapsed = 0; extraction_elapsed = 0; extraction_eligible = false; extraction_zone = -1
	player.position = Vector2(168, 240)
	player.velocity = Vector2.ZERO
	attack_time = -1; buffered = false; exposure = 0; exposure_time = 0; hit_stun = 0
	ui.loot_container = -1
	set_phase("field")
	ui.rebuild(); save_run()

func end_run(reason: String) -> void:
	if phase == "ended": return
	stop_leisure();stop_sleep()
	if activity_visual!=null:activity_visual.hide();sprite.visible=true
	ui.page="storage"
	health = 0; attack_time = -1; buffered = false
	cancel_command()
	set_phase("ended")
	message(reason)
	ui.rebuild(); save_run()

func receive_damage(amount: float) -> void:
	if amount>0 and traps!=null and traps.stage in ["windup","recover"]:traps.cancel()
	if amount>0 and fire_items!=null and fire_items.stage=="windup":fire_items.cancel()
	if health <= 0 or amount <= 0: return
	cancel_command()
	searching = -1
	extraction_elapsed = 0
	if map_elapsed >= MAP_LIMIT: extraction_eligible = false
	var before_health: float=health
	super.receive_damage(amount)
	if health<before_health:survival.sanity=maxf(0,survival.sanity-3);survival.resolve_time()
	if health <= 0: end_run("主角死亡，本次生存结束")

func take_loot(id: String) -> void:
	if phase != "field": return
	while transfer_from_store(id): pass

func withdraw(id: String) -> void:
	if phase == "home": transfer_from_store(id)

func deposit() -> void:
	if phase != "home" or not accessible_store(): return
	if construction!=null and construction.readonly(): message("退款包只允许取出"); return
	for i in range(bag.entries.size()-1,-1,-1): transfer_from_bag(i)
	ui.clear_selection(); ui.rebuild(); save_run()
	if not bag.entries.is_empty(): message("仓库已满，剩余物品留在背包")
func accessible_store() -> bool:
	if ui.page=="trunk":return ui.menu_open and garage!=null and garage.cargo_accessible(garage.cargo_car)
	if phase == "home": return ui.page in ["storage","water"] and (home_site==null or home_site.accessible(construction.selected_storage if construction!=null else "storage"))
	var index: int = ui.loot_container
	if phase != "field" or index < 0 or index >= containers.size(): return false
	if container_gates!=null and container_gates.locked(index):return false
	return container_sprites[index].visible and can_observe(container_position(index)) and float(containers[index].progress) >= float(containers[index].duration) and player.position.distance_to(container_position(index)) <= 26 and container_access_line(index)

func sync_current_store() -> void:
	if ui.page=="trunk":return
	if phase=="home" and construction!=null and construction.selected_storage!="storage": return
	sync_store(-1 if phase=="home" else ui.loot_container)

func current_store() -> Dictionary:
	if not accessible_store(): return {}
	if ui.page=="trunk":return current_grid().totals()
	return current_grid().totals() if phase=="home" and construction!=null and construction.selected_storage!="storage" else stash if phase == "home" else containers[ui.loot_container].loot

func transfer_from_bag(index: int, amount: int = -1, cell: Vector2i = Vector2i(-1,-1)) -> bool:
	if ui.page!="trunk" and phase=="home" and construction!=null and construction.readonly(): message("退款包只允许取出"); return false
	if not accessible_store() or index < 0 or index >= bag.entries.size(): return false
	var entry: Dictionary = bag.entries[index]
	var grid = current_grid()
	var quantity := int(entry.quantity) if amount < 0 else mini(amount,int(entry.quantity))
	if quantity <= 0: return false
	var remainder: int = grid.add(entry.id,quantity,float(entry.get("expires_at",-1)),entry) if cell == Vector2i(-1,-1) else grid.add_at(entry.id,quantity,cell.x,cell.y,float(entry.get("expires_at",-1)),entry)
	var moved := quantity-remainder
	if moved <= 0: message("容器放不下，物品留在背包"); return false
	bag.remove(index,moved); sync_current_store()
	ui.clear_selection(); ui.rebuild(); save_run(); return true

func transfer_from_store(id: String, cell: Vector2i = Vector2i(-1,-1), amount: int = -1, index: int = -1) -> bool:
	if not accessible_store() or Items.info(id).is_empty(): return false
	var grid = current_grid()
	if index < 0:
		for i in range(grid.entries.size()):
			if grid.entries[i].id == id: index = i; break
	if index < 0 or index >= grid.entries.size() or grid.entries[index].id != id: return false
	var quantity := int(grid.entries[index].quantity)
	if amount >= 0: quantity = mini(quantity,amount)
	if quantity <= 0: return false
	var deadline: float=float(grid.entries[index].get("expires_at",-1))
	var remainder: int = bag.add(id,quantity,deadline,grid.entries[index]) if cell == Vector2i(-1,-1) else bag.add_at(id,quantity,cell.x,cell.y,deadline,grid.entries[index])
	var moved := quantity-remainder
	if moved <= 0: message("背包放不下，物品保留在原容器"); return false
	grid.remove(index,moved); sync_current_store()
	ui.clear_selection(); ui.rebuild(); save_run(); return true

func organize_inventory(source: String) -> void:
	if phase == "ended": return
	if source == "bag":
		if not bag.organize(): message("无法整理，保留原布局"); return
	else:
		if not accessible_store(): return
		if not current_grid().organize(): message("无法整理，保留原布局"); return
		sync_current_store()
	ui.clear_selection(); message("已整理：合并同类并按类别排列")
	ui.rebuild(); save_run()
func use_item(index: int) -> void:
	if index < 0 or index >= bag.entries.size() or phase == "ended": return
	if bag.entries[index].has("expires_at") and float(bag.entries[index].expires_at)<=world_time:
		bag.expire(world_time);ui.rebuild();return
	survival.calendar=world_time;survival.resolve_time()
	var id: String = bag.entries[index].id
	var definition: Dictionary=Items.info(id)
	if id in ["molotov","extinguisher"]:fire_items.begin(index);return
	if id in ["lure","mine"]:traps.begin(index);return
	if id=="canteen":load("res://expedition/canteen.gd").apply(self,index,"drink");return
	if id=="guitar":begin_leisure("guitar");return
	if id=="repair_kit":repairs.open();return
	if id in ["fermented_liquid","whiskey"]:alcohol_confirm(index);return
	if id=="sleeping_pill":
		if not survival.cure_insomnia():ui.notice("当前没有失眠");return
		bag.remove(index);ui.rebuild();publish_presentation();return
	var prior_sanity_scale: float=survival.sanity_recovery_scale()
	if definition.get("mental_consumable",false):
		if survival.sanity>=100 or health<=float(definition.health_cost):return
		var count: int=int(survival.daily_food.get(id,0)) if survival.food_day==floori(world_time/86400) else 0
		if count>=2:return
		health-=float(definition.health_cost);survival.recover_sanity(survival.food_sanity(id,float(definition.food_sanity),world_time));bag.remove(index);ui.rebuild();save_run();return
	if id=="raw_meat" and survival.hunger>=100:return
	if Items.info(id).has("raw_hunger"):
		survival.hunger=minf(100,survival.hunger+float(definition.raw_hunger)); survival.sanity=clampf(survival.sanity+float(definition.get("raw_sanity",-2)),0,100)
		survival.water=minf(100,survival.water+float(definition.get("food_water",0)))
		if survival.hunger>=20: survival.hunger_zero=0
		if survival.water>=20: survival.water_zero=0
		if id=="raw_meat":
			medical.infect("parasites",world_time);medical.sync_modifiers(survival,world_time)
		if definition.get("raw_cure","")=="parasites" and medical.diseases.has("parasites"):
			medical.diseases.erase("parasites");medical.sync_modifiers(survival,world_time)
			message("已生食大蒜：饱腹+8、精神-2，寄生虫已治愈")
	elif Items.info(id).has("cooked_hunger"):
		survival.eat(float(definition.cooked_hunger))
		survival.water=minf(100,survival.water+float(definition.get("food_water",0)))
		if survival.water>=20: survival.water_zero=0
		survival.sanity=clampf(survival.sanity+survival.food_sanity(id,float(definition.get("food_sanity",0)),world_time)*prior_sanity_scale,0,100)
	elif id in medical.MEDICAL_ITEMS:
		var result: Dictionary=medical.treat(id,health,world_time)
		if not result.effective:message(result.text);return
		health=minf(100,health+float(result.heal));medical_pause=false;medical.sync_modifiers(survival,world_time)
		message(result.text)
	elif id in ["can", "ration"]:
		survival.eat(30 if id == "can" else 25)
	elif id=="raw_water":
		if survival.water>=100:message("当前无需饮水，生水未消耗");return
		survival.drink(float(definition.get("drink_value",40)))
		medical.infect("gastro",world_time)
		medical.sync_modifiers(survival,world_time)
	elif id == "water":
		if survival.water >= 100: message("当前无需饮水"); return
		survival.drink()
		message("饮水恢复40，饥渴归零时暂停加速活动")
	else: message("该材料暂无使用动作"); return
	if definition.has("food_buff"):survival.apply_buff(definition.food_buff)
	survival.resolve_time()
	bag.remove(index); ui.rebuild(); save_run()

func equip_item(index: int, slot: int) -> void:
	if slot < 0 or slot > 1: return
	if index < 0 or index >= bag.entries.size() or attack_time >= 0 or phase == "ended": return
	var id: String = bag.entries[index].id
	if Items.weapon(id) < 0: return
	var before: Array = bag.entries.duplicate(true)
	bag.remove(index)
	if equipment[slot] != "" and bag.add(equipment[slot], 1) > 0:
		bag.restore(before); message("背包放不下被替换的武器"); return
	equipment[slot] = id
	weapon_index = maxi(0,Items.weapon(equipment[active_slot]))
	ui.rebuild(); save_run()

func unequip_to_bag(slot: int, cell: Vector2i) -> void:
	if slot < 0 or slot > 1 or equipment[slot] == "" or attack_time >= 0 or phase == "ended": return
	if bag.add_at(equipment[slot],1,cell.x,cell.y) != 0: return
	equipment[slot] = ""
	weapon_index = maxi(0,Items.weapon(equipment[active_slot]))
	ui.clear_selection(); ui.rebuild(); save_run()

func move_equipment(source: int, target: int) -> void:
	if source < 0 or source > 1 or target < 0 or target > 1 or source == target or equipment[source] == "" or attack_time >= 0 or phase == "ended": return
	var old: String = equipment[target]
	equipment[target] = equipment[source]; equipment[source] = old
	weapon_index = maxi(0,Items.weapon(equipment[active_slot]))
	ui.clear_selection(); ui.rebuild(); save_run()

func update_props() -> void:
	if home_site!=null: home_site.update_appearance()
	for i in range(container_sprites.size()):
		var opened := float(containers[i].progress) >= float(containers[i].duration)
		var path := "res://expedition/art/container-%s.png" % ("open" if opened else "closed")
		if ResourceLoader.exists(path):
			var prop: Sprite2D = container_sprites[i]
			prop.texture = load(path)
			prop.scale = Vector2.ONE * (32.0 / prop.texture.get_height())
			prop.offset.y = -prop.texture.get_height() / 2.0
			prop.z_index = int(prop.position.y)

func save_data() -> Dictionary:
	var data := save_core_data()
	data.survival = survival.snapshot()
	data.mode = mode
	data.exhausted = exhausted
	var layouts: Dictionary = {}
	for index in range(-1,containers.size()): layouts[str(index)] = grid_for_store(index).entries.duplicate(true)
	data.storage_layouts = layouts
	data.version = 2
	return data

func save_core_data() -> Dictionary:
	var enemies: Array = []
	for enemy in zombies:
		enemies.append({"position": [enemy.position.x, enemy.position.y], "health": enemy.health, "state": enemy.state, "last_seen": [enemy.last_seen.x, enemy.last_seen.y], "facing": [enemy.facing.x, enemy.facing.y], "attack_direction": [enemy.attack_direction.x, enemy.attack_direction.y], "timer": enemy.timer, "search_time": enemy.search_time, "hit_player": enemy.hit_player, "patrol_time": enemy.patrol_time})
	var hit_indices: Array = []
	for enemy in hit_targets: hit_indices.append(zombies.find(enemy))
	return {"version": 1, "phase": phase, "bag": bag.entries, "stash": stash, "equipment": equipment, "active_slot": active_slot, "health": health, "stamina": stamina, "world_time": world_time, "map_elapsed": map_elapsed, "trips": completed_trips, "containers": containers, "enemies": enemies, "player": [player.position.x, player.position.y], "facing": [facing.x, facing.y], "exposure": exposure, "exposure_time": exposure_time, "regen_delay": regen_delay, "attack_time": attack_time, "attack_weapon": attack_weapon, "attack_direction": [attack_direction.x, attack_direction.y], "hit_targets": hit_indices, "buffered": buffered, "extraction_elapsed": extraction_elapsed, "extraction_eligible": extraction_eligible, "extraction_zone": extraction_zone}

func save_run() -> void:
	if persistence_enabled and loaded and not Store.write(save_path, save_data()): message("存档失败，请检查工作空间权限")

func valid_save(data: Dictionary) -> bool:
	if int(data.get("version",1)) >= 2 and not data.has("storage_layouts"): return false
	if not data.has_all(["bag", "stash", "equipment", "containers", "player", "enemies", "facing", "attack_direction", "phase"]): return false
	if not data.bag is Array or not data.stash is Dictionary or not data.equipment is Array or not data.containers is Array or not data.enemies is Array: return false
	if not str(data.phase) in ["home", "field", "ended"] or data.equipment.size() != 2 or data.containers.size() != containers.size() or data.enemies.size() != zombies.size(): return false
	var probe = Bag.new()
	if not probe.restore(data.bag): return false
	for id in data.equipment:
		if not id is String or (id != "" and Items.weapon(id) < 0): return false
	for id in data.stash:
		if Items.info(str(id)).is_empty() or not numeric(data.stash[id]) or float(data.stash[id]) < 0: return false
	for key in ["player", "facing", "attack_direction"]:
		if not vector_data(data[key]): return false
	for key in ["health", "stamina", "world_time", "map_elapsed", "trips", "attack_time", "extraction_elapsed", "extraction_zone", "active_slot"]:
		if not data.has(key) or not numeric(data[key]): return false
	if float(data.health) < 0 or float(data.health) > 100 or float(data.stamina) < 0 or float(data.stamina) > 100 or float(data.map_elapsed) < 0: return false
	if int(data.active_slot) not in [0, 1] or int(data.extraction_zone) < -1 or int(data.extraction_zone) >= exits.size(): return false
	for entry in data.containers:
		if not entry is Dictionary or not entry.has_all(["position", "name", "duration", "progress", "loot"]): return false
		if not vector_data(entry.position) or not entry.loot is Dictionary or not entry.name is String or not numeric(entry.duration) or not numeric(entry.progress): return false
		if float(entry.duration) <= 0 or float(entry.progress) < 0 or float(entry.progress) > float(entry.duration): return false
		for id in entry.loot:
			if Items.info(str(id)).is_empty() or not numeric(entry.loot[id]) or float(entry.loot[id]) < 0: return false
	for enemy in data.enemies:
		if not enemy is Dictionary or not enemy.has_all(["position", "health", "state", "last_seen", "facing", "attack_direction", "timer", "search_time", "hit_player", "patrol_time"]): return false
		for key in ["position", "last_seen", "facing", "attack_direction"]:
			if not vector_data(enemy[key]): return false
		for key in ["health", "timer", "search_time", "patrol_time"]:
			if not numeric(enemy[key]): return false
	if data.has("storage_layouts"):
		if not data.storage_layouts is Dictionary: return false
		for index in range(-1,containers.size()):
			var key := str(index)
			if not data.storage_layouts.has(key) or not data.storage_layouts[key] is Array: return false
			var size: Vector2i = Vector2i(4,6) if index < 0 else container_size(index)
			var grid = Bag.new(size.x,size.y)
			if not grid.restore(data.storage_layouts[key]): return false
			var totals: Dictionary = data.stash if index < 0 else data.containers[index].loot
			var positive: Dictionary = {}
			for id in totals:
				if int(totals[id]) > 0: positive[id] = int(totals[id])
			if grid.totals() != positive: return false
	else:
		# Legacy totals must fit the new finite storage before importing them.
		for index in range(-1,containers.size()):
			var size: Vector2i = Vector2i(4,6) if index < 0 else container_size(index)
			var grid = Bag.new(size.x,size.y)
			var totals: Dictionary = data.stash if index < 0 else data.containers[index].loot
			for id in totals:
				if grid.add(id,int(totals[id])) > 0: return false
	if float(data.attack_time) >= 0:
		if not data.get("attack_weapon") is Dictionary or not data.attack_weapon.has_all(WEAPONS[0].keys()): return false
	return true

func numeric(value) -> bool:
	return (value is int or value is float) and is_finite(float(value))

func vector_data(value) -> bool:
	return value is Array and value.size() == 2 and numeric(value[0]) and numeric(value[1])

func restore_run(data: Dictionary) -> void:
	if not valid_save(data) or not bag.restore(data.bag): return
	if data.containers.size() != containers.size() or data.equipment.size() != 2: return
	for id in data.equipment:
		if id != "" and Items.weapon(id) < 0: return
	survival.restore(data.get("survival",{}))
	stash = data.stash; equipment = data.equipment; active_slot = clampi(int(data.get("active_slot", 0)), 0, 1)
	mode = str(data.get("mode", "walk")) if str(data.get("mode", "walk")) in MODES else "walk"
	exhausted = bool(data.get("exhausted", false))
	weapon_index = maxi(0,Items.weapon(equipment[active_slot]))
	health = float(data.get("health", 100)); stamina = float(data.get("stamina", 100))
	world_time = float(data.get("world_time", 28800)); map_elapsed = float(data.get("map_elapsed", 0)); completed_trips = int(data.get("trips", 0))
	containers = data.containers
	storage_grids.clear()
	if data.has("storage_layouts"):
		for index in range(-1,containers.size()): grid_for_store(index).restore(data.storage_layouts[str(index)])
	player.position = Vector2(data.player[0], data.player[1])
	facing = Vector2(data.facing[0], data.facing[1])
	exposure = float(data.get("exposure", 0)); exposure_time = float(data.get("exposure_time", 0)); regen_delay = float(data.get("regen_delay", 0))
	attack_time = float(data.get("attack_time", -1)); attack_weapon = data.get("attack_weapon", {})
	attack_direction = Vector2(data.attack_direction[0], data.attack_direction[1])
	# Preserve attack hit guards after load; already-hit enemies cannot be struck twice.
	hit_targets.clear()
	buffered = bool(data.get("buffered", false))
	for index in data.get("hit_targets", []):
		if int(index) >= 0 and int(index) < zombies.size(): hit_targets.append(zombies[int(index)])
	for i in range(mini(zombies.size(), data.enemies.size())):
		var enemy = zombies[i]
		var saved: Dictionary = data.enemies[i]
		enemy.position = Vector2(saved.position[0], saved.position[1]); enemy.health = float(saved.health)
		enemy.state = saved.state; enemy.last_seen = Vector2(saved.last_seen[0], saved.last_seen[1]); enemy.facing = Vector2(saved.facing[0], saved.facing[1])
		enemy.attack_direction = Vector2(saved.attack_direction[0], saved.attack_direction[1]); enemy.timer = float(saved.timer); enemy.search_time = float(saved.search_time); enemy.hit_player = saved.hit_player; enemy.patrol_time = float(saved.patrol_time)
		if enemy.health <= 0: enemy.hide(); enemy.collision_layer = 0; enemy.collision_mask = 0
	extraction_elapsed = float(data.get("extraction_elapsed", 0)); extraction_eligible = bool(data.get("extraction_eligible", false)); extraction_zone = int(data.get("extraction_zone", -1))
	set_phase(str(data.get("phase", "home")))
	if phase=="home": player.position=Vector2(data.player[0],data.player[1])

func new_run() -> void:
	bag.entries.clear(); stash.clear(); equipment = ["knife", "club"]; active_slot = 0; weapon_index = 0
	survival = Survival.new()
	world_time = 28800; completed_trips = 0; map_elapsed = 0
	for entry in containers: entry.progress = 0
	# Reset loot through scene recreation after saving a fresh initialization marker.
	loaded = false
	if persistence_enabled:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(save_path + suffix): DirAccess.remove_absolute(save_path + suffix)
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_run(); get_tree().quit()

func _draw() -> void:
	super._draw()
	if phase != "field": return
	for i in range(exits.size()):
		draw_circle(exits[i], 24, Color(0.2, 0.65, 0.45, 0.25))
		draw_arc(exits[i], 24, 0, TAU, 32, Color("83c4a0"), 2)
		draw_string(ThemeDB.fallback_font, exits[i] + Vector2(-17, 4), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	if intent != "": draw_arc(destination if intent == "move" else player.position, 5, 0, TAU, 16, Color("e6c875"), 1)

func can_observe(_point: Vector2) -> bool:
	return true

func movement_scale() -> float:
	return survival.speed_scale()*medical.movement_scale(world_time)
func stamina_recovery_scale() -> float:
	return survival.stamina_regen_scale()*medical.regen_scale(world_time)*(training.regen_scale() if training!=null else 1.0)
func stamina_limit() -> float:
	return survival.stamina_max()*medical.stamina_scale(world_time)

func receive_zombie_hit(amount: float,kind: String) -> void:
	if health<=0 or amount<=0:return
	receive_damage(backpacks.armor_hit(amount))
	searching=-1
	if health<=0:end_run("被丧尸击倒，本次生存结束");return
	var wound: String=medical.hit(kind,world_time)
	if wound!="":message("新增"+medical.NAMES[wound]+" · 状态图标可查看处理方式")
	publish_presentation()

func advance_calendar(seconds: float, field := false, energy_per_hour := 0.0, accelerated := false) -> float:
	if phase=="ended":return 0
	if raids!=null:
		raids.sync(world_time)
		if accelerated and raids.blocked_work:return 0
	if accelerated and defending():return 0
	survival.calendar=world_time;survival.resolve_time()
	medical.sync_modifiers(survival,world_time)
	if accelerated and (medical_pause or health<=20 or not survival.can_accelerate()): return 0
	var target: float=world_time+maxf(0,seconds);var actual:=0.0
	while world_time<target-0.000001:
		medical.sync_modifiers(survival,world_time)
		var finish: float=survival.next_boundary(world_time,medical.next_boundary(world_time,target),field)
		finish=weather.cold_boundary(world_time,weather.boundary(world_time,finish))
		var exposure: Dictionary=exposure_environment()
		if not exposure.is_empty():finish=medical.exposure_boundary(world_time,finish,bool(exposure.danger),sleeping)
		elif sleeping:finish=medical.exposure_boundary(world_time,finish,false,true)
		if merchant!=null:finish=merchant.next_boundary(world_time,finish)
		if raids!=null:finish=raids.next_boundary(world_time,finish)
		if homestead!=null:finish=homestead.next_boundary(world_time,finish)
		var sanity_loss: float=medical.sanity_rate(world_time)
		var total_sanity_loss: float=sanity_loss+survival.sanity_loss_rate()
		if total_sanity_loss>0:
			for threshold in [80.0,50.0,20.0,0.0]:
				if survival.sanity>threshold:finish=minf(finish,world_time+(survival.sanity-threshold)/total_sanity_loss*3600)
		var interval: float=finish-world_time;var rate: float=medical.damage_rate(world_time)
		if accelerated:
			if energy_per_hour>0:interval=minf(interval,survival.energy/(energy_per_hour*survival.energy_cost_scale())*3600)
			interval=minf(interval,survival.time_to_zero(field))
			if rate>0:interval=minf(interval,maxf(0,(health-20)/rate*3600))
		if interval<=0.000001:break
		var previous_time:=world_time
		if total_sanity_loss>0 and survival.sanity<=20:survival.energy=minf(survival.energy,survival.energy_cap(0))
		if sleeping:
			sleep_energy_pending+=interval/3600*sleep_rate()*(1.2 if survival.sanity>80 else 1.0)*survival.product("energy_recovery")*(0.5 if survival.insomnia_since>=0 else 1.0)
		var damage: float=survival.advance(interval,field,energy_per_hour)
		survival.sanity=clampf(survival.sanity-sanity_loss*interval/3600,0,100)
		survival.energy=minf(survival.energy,survival.energy_max())
		if not exposure.is_empty() or sleeping:medical.advance_cold(previous_time,previous_time+interval,bool(exposure.get("danger",false)),sleeping)
		world_time+=interval;actual+=interval
		survival.calendar=world_time;survival.resolve_time()
		if merchant!=null:merchant.sync(world_time,true)
		if raids!=null:raids.prepare_turrets()
		if homestead!=null:homestead.advance_calendar(previous_time,world_time)
		if raids!=null:
			raids.advance(interval);raids.sync(world_time)
		Bag.calendar=world_time
		health=maxf(0,health-damage-rate*interval/3600)
		if accelerated and rate>0 and health<=20.000001:health=20
		var result: Dictionary=medical.resolve(world_time)
		medical.sync_modifiers(survival,world_time)
		stamina=minf(stamina,stamina_limit())
		if not result.new_diseases.is_empty():
			var names: Array[String]=[]
			for id in result.new_diseases:
				if not names.has(medical.NAMES[id]):names.append(medical.NAMES[id])
			message("出现"+"、".join(names)+"，请查看状态和对应药物")
		if result.lethal:health=0;end_run("丧尸感染到期，本次生存结束");break
		if health<=0:end_run("因出血、疾病或饥渴死亡，本次生存结束");break
		if accelerated and raids!=null and raids.blocked_work:break
		if accelerated and (result.checked or health<=20):
			medical_pause=true;stop_sleep()
			message("感染风险已判定，请查看状态；重新按E继续" if result.checked else "生命过低，已停止快进，请先治疗")
			break
	stamina=minf(stamina,stamina_limit())
	return actual

func departure_energy() -> float:
	var preview=Survival.new();preview.restore(survival.snapshot())
	preview.calendar=world_time
	var cursor:=world_time;var finish: float=world_time+TRAVEL*(garage.factor() if garage!=null else 1.0);var cost:=0.0
	while cursor<finish-0.000001:
		medical.sync_modifiers(preview,cursor)
		var stop: float=preview.next_boundary(cursor,medical.next_boundary(cursor,finish))
		var rate: float=medical.sanity_rate(cursor)
		var total_rate: float=rate+preview.sanity_loss_rate()
		if preview.food_left>0:stop=minf(stop,cursor+preview.food_left)
		if total_rate>0:
			for threshold in [80.0,50.0,20.0,0.0]:
				if preview.sanity>threshold:stop=minf(stop,cursor+(preview.sanity-threshold)/total_rate*3600)
		var interval: float=stop-cursor
		if interval<=0.000001:break
		cost+=interval/3600*10*preview.energy_cost_scale()
		preview.advance(interval,false,0)
		preview.sanity=clampf(preview.sanity-rate*interval/3600,0,100)
		cursor=stop
	return cost

func sleep_rate() -> float:
	if home_site==null:return 20
	return float(home_site.stations.get(sleep_station,{}).get("build_spec",{}).get("sleep_restore",20))
func open_sleep(id: String) -> void:
	if not labor_allowed(true) or not home_site.accessible(id):return
	if id!="bed" and home_site.stations[id].get("kind","")!="bed":return
	stop_leisure();stop_sleep();sleep_station=id;sleep_selected_hours=1
	ui.page="sleep";ui.menu_open=true;ui.rebuild()
func begin_sleep(id: String="bed",hours: int=0) -> void:
	if home_site!=null and (not home_site.stations.has(id) or (id!="bed" and home_site.stations[id].get("kind","")!="bed")):return
	sleep_station=id
	sleep_hours_left=maxi(0,hours)
	if raids!=null:raids.blocked_work=false
	if not labor_allowed(true):return
	if home_site!=null and not home_site.accessible(sleep_station): ui.notice("请走到床边休息"); return
	if health<=20: ui.notice("生命过低，先治疗再休息"); return
	if phase != "home" or not sleep_has_benefit(): ui.notice("当前没有睡眠收益"); return
	if not survival.can_accelerate(): ui.notice("请先补充食物和饮水"); return
	medical_pause=false
	sleeping = true; sleep_progress = 0;sleep_energy_pending=0
	cancel_command(); player.velocity=Vector2.ZERO
	ui.menu_open = false; ui.rebuild(); message("床边休息：E起身，或移动停止；未完成一小时不恢复精力")

func update_sleep(delta: float) -> void:
	if not sleeping:return
	if not labor_allowed():stop_sleep();return
	if ui.menu_open: return
	if health<=20 or (home_site!=null and not home_site.accessible(sleep_station)): stop_sleep(); return
	var previous_progress:=sleep_progress
	var restore:=sleep_rate();var limited:=sleep_hours_left>0
	var actual := advance_calendar(minf(delta*720,3600-sleep_progress),false,0,true)
	var completed:=previous_progress+actual
	if completed >= 3599.999:
		survival.energy=minf(survival.energy_max(),survival.energy+sleep_energy_pending);sleep_energy_pending=0
		var day: int=floori(world_time/86400)
		if survival.sleep_reward_day!=day:
			var mental: float={20:10,30:12,40:15,60:20}.get(int(restore),10)
			survival.recover_sanity(mental);survival.sleep_reward_day=day
		sleep_progress = 0
		if limited:
			sleep_hours_left=maxi(0,sleep_hours_left-1)
			if sleep_hours_left==0:sleeping=false;message("睡眠结束：已完成设定小时数")
	else:sleep_progress=completed if sleeping else 0.0
	if not survival.can_accelerate() or not sleep_has_benefit():
		sleeping = false; sleep_progress = 0; message("睡眠结束：无剩余收益或需要补给")

func stop_sleep() -> void:
	if not sleeping: return
	sleeping = false; sleep_progress = 0
	message("已停止睡眠，未完成的一小时不恢复精力")

func sleep_has_benefit() -> bool:
	return survival.energy<survival.energy_max()-0.000001 or (survival.sleep_reward_day!=floori(world_time/86400) and survival.sanity<100) or float(medical.diseases.get("cold",0))>world_time
func all_statuses() -> Array:
	var states: Array=medical.statuses(world_time)
	states.append_array(survival.statuses(world_time))
	if training!=null:states.append_array(training.statuses())
	return states
func alcohol_confirm(index: int) -> void:
	var entry: Dictionary=bag.entries[index]
	var preview: Dictionary=survival.alcohol_preview(entry.id,world_time)
	if not preview.effective:ui.notice("精神已满或今日该酒收益已用尽");return
	var id: String=entry.id
	if survival.drink_alcohol(id,world_time):bag.remove(index);ui.clear_selection();ui.rebuild();publish_presentation()

func outdoor_environment() -> Dictionary:
	var time: float=world_time;var kind: String=weather.at(time).kind
	var indoor: bool=has_method("apply_floor") and int(get("current_floor"))>0
	var hour:=fmod(time,86400)/3600
	var light: int=0 if hour<6 or hour>=18 else clampi((1 if indoor else 2)+int({"clear":0,"cloudy":-1,"rain":-2}[kind]),0,2)
	return {"temperature":float(weather.sample(time).school) if indoor else weather.temperature(time),"indoor":indoor,"light_level":light,"weather":kind}
func exposure_environment() -> Dictionary:
	if not cold_environment.is_empty():return cold_environment
	if travelling:
		var vehicle: String=garage.trip_vehicle if garage!=null else "walk"
		return {"danger":weather.at(world_time).kind=="rain" and vehicle not in ["gas_car","electric_car"]}
	var environment: Dictionary=home_site.environment() if phase=="home" and home_site!=null else outdoor_environment() if phase=="field" else {}
	return {} if environment.is_empty() else {"danger":weather.at(world_time).kind=="rain" and not environment.indoor}
func begin_leisure(kind: String,station: String="") -> void:
	if training!=null:training.station_id=""
	if kind not in ["sofa","guitar"]:return
	if phase!="home":ui.notice("请回家园休息或弹奏");return
	if not labor_allowed(true):return
	if leisure_kind==kind and leisure_station==station:
		ui.menu_open=false;ui.rebuild();return
	if survival.sanity>=100:ui.notice("精神已满");return
	if int(survival.leisure_days.get(kind,-1))==floori(world_time/86400):ui.notice("今日该活动已完成");return
	if kind=="sofa" and not home_site.accessible(station):return
	if kind=="guitar" and bag.count("guitar")<1:return
	stop_sleep();stop_leisure();cancel_command()
	leisure_kind=kind;leisure_station=station;leisure_elapsed=0
	player.velocity=Vector2.ZERO;ui.menu_open=false;ui.rebuild()
func stop_leisure() -> void:
	leisure_kind="";leisure_station="";leisure_elapsed=0
func advance_leisure(delta: float) -> float:
	if leisure_kind=="":return 0
	if not labor_allowed() or player.velocity.length()>0.1 or (leisure_kind=="sofa" and not home_site.accessible(leisure_station)) or (leisure_kind=="guitar" and bag.count("guitar")==0):stop_leisure();return 0
	if ui.menu_open or ui.settings.opened or get_tree().paused or not Input.is_physical_key_pressed(KEY_E):return 0
	return progress_leisure(delta)
func progress_leisure(delta: float) -> float:
	if leisure_kind=="" or not labor_allowed() or get_tree().paused:return 0
	var kind:=leisure_kind
	var before:=leisure_elapsed
	var actual: float=advance_calendar(minf(maxf(0,delta)*120,1800-before),false,0,true)
	if leisure_kind=="":return actual
	leisure_elapsed=before+actual
	if leisure_elapsed>=1800-0.000001:
		var day:=floori(world_time/86400)
		if int(survival.leisure_days.get(kind,-1))!=day:
			survival.recover_sanity(10 if kind=="sofa" else 8);survival.leisure_days[kind]=day
		stop_leisure()
	return actual

func aggro_radius() -> float:
	return super.aggro_radius()*backpacks.aggro_scale()

