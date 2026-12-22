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
var sleep_progress := 0.0
var sleeping := false
var combat_feedback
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
	return grid_for_store(-1 if phase == "home" else ui.loot_container) if accessible_store() else null

func sync_store(index: int) -> void:
	var totals := store_totals(index)
	for id in totals: totals[id] = 0
	totals.merge(storage_grids[index].totals(),true)

func deposit_to_warehouse() -> void:
	var grid = grid_for_store()
	for i in range(bag.entries.size()-1,-1,-1):
		var entry: Dictionary = bag.entries[i]
		var remaining: int = grid.add(entry.id,int(entry.quantity))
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
	for direction in ["front", "back", "left", "right"]:
		var frames: Array[Texture2D] = []
		for i in range(1,5):
			frames.append(load("res://pixelsprite/survivor-idle/%s/frame_%02d.png" % [direction,i]))
		idle_animations[direction] = frames
	if OS.get_cmdline_user_args().has("isolated-test"):
		save_path = "res://saves/test-run.json"
	super._ready()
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
	var data: Dictionary = Store.read(save_path, valid_save) if persistence_enabled else {}
	set_phase("home")
	if not data.is_empty(): restore_run(data)
	else: set_phase("home")
	if not loaded and data.is_empty():
		bag.add("water",2); bag.add("can",1)
	loaded = true
	ui.rebuild()
	get_tree().auto_accept_quit = false
	message("E搜索 / 右键或J攻击 / B背包 / Esc设置 / F换武器")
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
	phase = value
	for enemy in zombies: enemy.set_physics_process(phase == "field" and health > 0)
	for prop in container_sprites: prop.visible = phase == "field"
	for i in range(container_bodies.size()):
		container_bodies[i].position = container_position(i) + Vector2(0, -5)
		container_bodies[i].collision_layer = 1 if phase == "field" else 0
	if ui != null:
		ui.menu_open = phase != "field"
		if phase == "home": ui.page = "storage"
		ui.sync_pause()
	queue_redraw()
	publish_presentation()

func cancel_command() -> void:
	intent = ""
	searching = -1
	target_enemy = null
	target_container = -1

func motion_input() -> Vector2:
	if phase != "field": return Vector2.ZERO
	var manual := super.motion_input()
	if manual != Vector2.ZERO:
		cancel_command()
		return manual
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
	if not event is InputEventMouseButton or not event.pressed or phase != "field": return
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
			if container_sprites[i].visible and can_observe(container_position(i)) and Rect2(container_position(i) - Vector2(16, 28), Vector2(32, 36)).has_point(point):
				target_container = i
				intent = "container"
				return
		destination = point.clamp(Vector2(8, 8), Vector2(world_size)-Vector2(8,8))
		intent = "move"

func request_attack() -> void:
	if phase != "field" or equipment[active_slot] == "": return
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

func container_position(index: int) -> Vector2:
	return Vector2(containers[index].position[0], containers[index].position[1])

func begin_search(index: int) -> void:
	if hit_stun > 0: return
	if index < 0 or index >= containers.size() or phase != "field": return
	if not container_sprites[index].visible or not can_observe(container_position(index)): return
	if player.position.distance_to(container_position(index)) > 26 or not clear_line(player.position, container_position(index)): return
	var entry: Dictionary = containers[index]
	if float(entry.progress) >= float(entry.duration):
		ui.loot_container = index; ui.menu_open = true; ui.rebuild(); return
	if map_elapsed >= SEARCH_LIMIT: message("搜索期已结束，请撤离"); return
	if attack_time >= 0: return
	searching = index
	message("搜索中：移动或受击会中断，进度保留")

func _physics_process(delta: float) -> void:
	if not loaded or get_tree().paused: return
	idle_time += delta
	if phase == "field":
		super._physics_process(delta)
		map_elapsed += delta
		advance_calendar(delta * FIELD_RATE, true, 5.0)
		if searching >= 0:
			if map_elapsed >= SEARCH_LIMIT or player.velocity.length() > 0.1 or attack_time >= 0:
				searching = -1
			else:
				var entry: Dictionary = containers[searching]
				entry.progress = minf(float(entry.duration), float(entry.progress) + delta)
				if float(entry.progress) >= float(entry.duration):
					ui.loot_container = searching; searching = -1; ui.menu_open = true; ui.rebuild(); save_run()
		update_extraction(delta)
		if health <= 0: end_run("主角死亡，本次生存结束")
	else:
		locomotion_moving = false
		feedback_time = maxf(0, feedback_time - delta)
		if phase == "home" and not ui.menu_open and not sleeping:
			var worked: float=ui.workbench.advance_work(delta)
			if worked<=0: advance_calendar(delta * 6.0)
		_update_sprite()
	if sleeping and phase == "home": update_sleep(delta)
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
	return {"survival":survival.snapshot(), "health":health, "stamina":stamina, "stamina_max":stamina_limit(), "phase":phase, "world_minute":int(world_time / 60), "elapsed":int(map_elapsed), "extraction":extraction_elapsed, "equipment":equipment.duplicate(), "active_slot":active_slot, "search_progress":progress, "search_name":search_name}

func _update_sprite() -> void:
	sprite.flip_h = false; sprite.position = Vector2(0,-23)
	super._update_sprite()
	if locomotion_moving:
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
	advance_calendar(TRAVEL)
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
	if not survival.can_accelerate(): message("先补充食物和饮水，才能出发"); return
	var cost := departure_energy()
	if survival.energy+0.00001 < cost: message("去程需要%.1f精力，当前不足；未扣费" % cost); return
	survival.energy=maxf(0,survival.energy-cost)
	advance_calendar(TRAVEL)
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
	health = 0; attack_time = -1; buffered = false
	cancel_command()
	set_phase("ended")
	message(reason)
	ui.rebuild(); save_run()

func receive_damage(amount: float) -> void:
	if health <= 0 or amount <= 0: return
	cancel_command()
	searching = -1
	extraction_elapsed = 0
	if map_elapsed >= MAP_LIMIT: extraction_eligible = false
	super.receive_damage(amount)
	if health <= 0: end_run("主角死亡，本次生存结束")

func take_loot(id: String) -> void:
	if phase != "field": return
	while transfer_from_store(id): pass

func withdraw(id: String) -> void:
	if phase == "home": transfer_from_store(id)

func deposit() -> void:
	if phase != "home": return
	deposit_to_warehouse()
	ui.clear_selection(); ui.rebuild(); save_run()
	if not bag.entries.is_empty(): message("仓库已满，剩余物品留在背包")
func accessible_store() -> bool:
	if phase == "home": return ui.page == "storage"
	var index: int = ui.loot_container
	if phase != "field" or index < 0 or index >= containers.size(): return false
	return container_sprites[index].visible and can_observe(container_position(index)) and float(containers[index].progress) >= float(containers[index].duration) and player.position.distance_to(container_position(index)) <= 26 and clear_line(player.position, container_position(index))

func current_store() -> Dictionary:
	if not accessible_store(): return {}
	return stash if phase == "home" else containers[ui.loot_container].loot

func transfer_from_bag(index: int, amount: int = -1, cell: Vector2i = Vector2i(-1,-1)) -> bool:
	if not accessible_store() or index < 0 or index >= bag.entries.size(): return false
	var entry: Dictionary = bag.entries[index]
	var grid = current_grid()
	var quantity := int(entry.quantity) if amount < 0 else mini(amount,int(entry.quantity))
	if quantity <= 0: return false
	var remainder: int = grid.add(entry.id,quantity) if cell == Vector2i(-1,-1) else grid.add_at(entry.id,quantity,cell.x,cell.y)
	var moved := quantity-remainder
	if moved <= 0: message("容器放不下，物品留在背包"); return false
	bag.remove(index,moved); sync_store(-1 if phase == "home" else ui.loot_container)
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
	var remainder: int = bag.add(id,quantity) if cell == Vector2i(-1,-1) else bag.add_at(id,quantity,cell.x,cell.y)
	var moved := quantity-remainder
	if moved <= 0: message("背包放不下，物品保留在原容器"); return false
	grid.remove(index,moved); sync_store(-1 if phase == "home" else ui.loot_container)
	ui.clear_selection(); ui.rebuild(); save_run(); return true

func organize_inventory(source: String) -> void:
	if phase == "ended": return
	if source == "bag":
		if not bag.organize(): message("无法整理，保留原布局"); return
	else:
		if not accessible_store(): return
		if not current_grid().organize(): message("无法整理，保留原布局"); return
		var index: int = -1 if phase == "home" else ui.loot_container
		store_totals(index).clear(); sync_store(index)
	ui.clear_selection(); message("已整理：合并同类并按类别排列")
	ui.rebuild(); save_run()
func use_item(index: int) -> void:
	if index < 0 or index >= bag.entries.size() or phase == "ended": return
	var id: String = bag.entries[index].id
	if id in ["bandage", "medicine"]:
		if health >= 100: message("生命已满"); return
		health = minf(100, health + (25 if id == "bandage" else 50))
	elif id in ["can", "ration"]:
		survival.eat(30 if id == "can" else 25)
		message("已进食：饱餐108游戏分钟，精力消耗降低30%")
	elif id == "water":
		if survival.water >= 100: message("当前无需饮水"); return
		survival.drink()
		message("饮水恢复40，饥渴归零时暂停加速活动")
	else: message("该材料暂无使用动作"); return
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
	return survival.speed_scale()
func stamina_recovery_scale() -> float:
	return survival.stamina_regen_scale()
func stamina_limit() -> float:
	return survival.stamina_max()

func advance_calendar(seconds: float, field := false, energy_per_hour := 0.0, accelerated := false) -> float:
	var actual := maxf(0,seconds)
	if accelerated:
		if not survival.can_accelerate(): return 0
		actual = minf(actual,survival.time_to_zero(field))
	var damage: float = survival.advance(actual,field,energy_per_hour)
	world_time += actual
	health = maxf(0,health-damage)
	stamina = minf(stamina,stamina_limit())
	if health <= 0: end_run("因饥饿或缺水死亡，本次生存结束")
	return actual

func departure_energy() -> float:
	# Integrate the already confirmed food expiry and SAN modifier before deducting once.
	var preview = Survival.new(); preview.restore(survival.snapshot())
	preview.energy=preview.energy_max()
	var before: float=preview.energy
	preview.advance(TRAVEL,false,10.0)
	return before-preview.energy

func begin_sleep() -> void:
	if phase != "home" or survival.energy >= survival.energy_max(): message("当前无需休息"); return
	if not survival.can_accelerate(): message("先补充食物和饮水，才能睡眠"); return
	sleeping = true; sleep_progress = 0
	ui.menu_open = false; ui.rebuild(); message("恢复验证：临时木床，每小时20精力；再点休息可停止")

func update_sleep(delta: float) -> void:
	if ui.menu_open: return
	var actual := advance_calendar(minf(delta*720,3600-sleep_progress),false,0,true)
	sleep_progress += actual
	if sleep_progress >= 3599.999:
		survival.rest_hour(20); sleep_progress = 0
	if not survival.can_accelerate() or survival.energy >= survival.energy_max():
		sleeping = false; sleep_progress = 0; message("睡眠结束：精力已满或需要补给")

func stop_sleep() -> void:
	sleeping = false; sleep_progress = 0
	message("已停止睡眠，未完成的一小时不恢复精力")
