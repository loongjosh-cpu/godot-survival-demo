extends Node2D
const ACTION_TIME := 1.5
const INTERACTION_RANGE := 28.0
const ZOMBIE_INTERACTION_RANGE := 56.0
var arena
var entries: Array = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; z_index = 0
	for floor_index in range(1,arena.floor_sizes.size()):
		if arena.Layout.has_method("door_specs"):
			for spec in arena.Layout.door_specs(floor_index):add_entry(floor_index,spec.room,spec.side,spec.rect)
		else:
			for room in arena.Layout.rooms(floor_index):
				if room.kind in ["atrium","library","lobby"]:continue
				for gap in room.doors:
					var horizontal: bool=gap[0] in ["N","S"]
					var r: Rect2=room.rect
					var rect:=Rect2(gap[1],r.position.y if gap[0]=="N" else r.end.y-12,gap[2],12) if horizontal else Rect2(r.position.x if gap[0]=="W" else r.end.x-12,gap[1],12,gap[2])
					add_entry(floor_index,room,gap[0],rect)
	refresh()

func add_entry(floor_index: int,room: Dictionary,side: String,rect: Rect2) -> void:
	var horizontal: bool=rect.size.x>rect.size.y
	var body := StaticBody2D.new(); body.position = rect.get_center(); body.collision_mask = 0
	var collision := CollisionShape2D.new(); var shape := RectangleShape2D.new(); shape.size = rect.size
	collision.shape = shape; body.add_child(collision); add_child(body)
	var entry := {"floor":floor_index,"room":room,"side":side,"rect":rect,"open":false,"body":body,"actor":null,"elapsed":0.0,"closing":false,"started_health":0.0,"close_after":null,"entry_sign":0.0}
	var art := Node2D.new(); art.position = rect.position; art.z_index = int(rect.end.y) if horizontal else 1
	art.draw.connect(func(): draw_door(art,entry)); add_child(art); entry.art = art
	entries.append(entry)

func refresh() -> void:
	for entry in entries:
		var active: bool = arena.phase == "field" and entry.floor == arena.current_floor
		entry.art.visible = active
		entry.body.collision_layer = 1 if active and not entry.open else 0
		entry.art.queue_redraw()

func closed_rects() -> Array:
	var result: Array = []
	for entry in entries:
		if entry.floor == arena.current_floor and not entry.open: result.append(entry.rect)
	return result

func approach(index: int, point: Vector2) -> Vector2:
	var r: Rect2 = entries[index].rect
	var entry: Dictionary = entries[index]
	var outward: Vector2 = {"N":Vector2.UP,"S":Vector2.DOWN,"W":Vector2.LEFT,"E":Vector2.RIGHT}[entry.side]
	var sign_value := -1.0 if entry.room.rect.grow(-6).has_point(point) else 1.0
	var target := r.get_center()+outward*sign_value*24
	if r.size.x > r.size.y: target.x = clampf(point.x,r.position.x+12,r.end.x-12)
	else: target.y = clampf(point.y,r.position.y+12,r.end.y-12)
	return target

func player_approach(index: int, point: Vector2) -> Vector2:
	return approach(index, point)

func accessible(index: int, actor) -> bool:
	var entry: Dictionary = entries[index]
	if entry.floor != arena.current_floor or arena.phase != "field": return false
	var target := approach(index,actor.position)
	return distance_to(index,actor.position) <= (INTERACTION_RANGE if actor == arena.player else ZOMBIE_INTERACTION_RANGE) and arena.clear_line(actor.position,target)

func occupied(entry: Dictionary) -> bool:
	var r: Rect2 = entry.rect.grow(8)
	if r.has_point(arena.player.position): return true
	for i in range(arena.zombies.size()):
		if arena.enemy_floors[i] == entry.floor and arena.zombies[i].health > 0 and r.has_point(arena.zombies[i].position): return true
	return false

func begin(index: int, actor) -> bool:
	if get_tree().paused:return false
	if actor == arena.player and (arena.attack_time >= 0 or arena.hit_stun > 0): return false
	if not accessible(index,actor): return false
	var entry: Dictionary = entries[index]
	if entry.actor != null:
		if actor == arena.player: arena.message("门正在被操作")
		return true
	if actor == arena.player: entry.close_after = null
	entry.actor = actor; entry.elapsed = 0.0; entry.closing = entry.open
	entry.started_health = arena.health if actor == arena.player else actor.health
	if actor == arena.player: arena.message("正在%s门：1.5秒，移动/攻击/受伤中断" % ("关" if entry.closing else "开"))
	return true

func cancel_player() -> void:
	for entry in entries:
		if entry.actor == arena.player: entry.actor = null; entry.elapsed = 0.0; entry.art.queue_redraw()

func operation(actor) -> int:
	for i in range(entries.size()):
		if entries[i].actor == actor: return i
	return -1

func _physics_process(delta: float) -> void:
	if get_tree().paused or arena.phase != "field": return
	for entry in entries:
		var actor = entry.actor
		if actor == null:
			var follower = entry.close_after
			if follower != null and follower.health > 0 and entry.floor == arena.current_floor:
				var normal := Vector2.DOWN if entry.rect.size.x > entry.rect.size.y else Vector2.RIGHT
				var offset: Vector2 = follower.position-entry.rect.get_center()
				if offset.dot(normal)*entry.entry_sign < 0 and absf(offset.dot(normal)) >= 23 and follower.position.distance_to(entry.rect.get_center()) <= 36:
					entry.close_after = null
					begin(entries.find(entry),follower)
			continue
		var hp: float = arena.health if actor == arena.player else actor.health
		if (actor != arena.player and actor.state == "attack") or entry.floor != arena.current_floor or hp < entry.started_health or hp <= 0 or distance_to(entries.find(entry),actor.position) > (INTERACTION_RANGE if actor == arena.player else ZOMBIE_INTERACTION_RANGE)+4:
			entry.actor = null; entry.elapsed = 0.0; entry.art.queue_redraw(); continue
		entry.elapsed += delta
		if entry.elapsed >= ACTION_TIME:
			if not entry.closing or clear_threshold(entry):
				entry.open = not entry.closing
				if actor != arena.player and entry.open:
					entry.close_after = actor
					var normal := Vector2.DOWN if entry.rect.size.x > entry.rect.size.y else Vector2.RIGHT
					entry.entry_sign = signf((actor.position-entry.rect.get_center()).dot(normal))
				arena.apply_geometry(); arena.refresh_information()
				if actor == arena.player: arena.message("门已%s" % ("关闭" if entry.closing else "打开"))
			elif actor == arena.player: arena.message("门旁空间不足，保留开启")
			entry.actor = null; entry.elapsed = 0.0
		entry.art.queue_redraw()
	queue_redraw()

func draw_door(art: Node2D, entry: Dictionary) -> void:
	var size: Vector2 = entry.rect.size
	var horizontal := size.x > size.y
	var frame := Color("beb394")
	if horizontal:
		art.draw_rect(Rect2(0,-34,3,46),frame); art.draw_rect(Rect2(size.x-3,-34,3,46),frame)
		if not entry.open:
			art.draw_rect(Rect2(3,-32,size.x-6,42),Color("65533d")); art.draw_rect(Rect2(6,-29,size.x-12,34),Color("92774f"))
			art.draw_rect(Rect2(size.x/2-1,-29,2,34),Color("594b38")); art.draw_circle(Vector2(size.x/2+7,-8),2,Color("d6c49a"))
		else: art.draw_rect(Rect2(3,-32,7,42),Color("92774f"))
	else:
		art.draw_rect(Rect2(0,0,12,3),frame); art.draw_rect(Rect2(0,size.y-3,12,3),frame)
		if not entry.open:
			art.draw_rect(Rect2(1,3,10,size.y-6),Color("92774f")); art.draw_line(Vector2(3,size.y/2),Vector2(9,size.y/2),Color("d6c49a"),2)
		else: art.draw_rect(Rect2(1,3,10,7),Color("92774f"))
	if entry.actor != null and entry.actor != arena.player:
		var center: Vector2 = size/2
		art.draw_rect(Rect2(center+Vector2(-16,-48),Vector2(32,3)),Color("23332a"))
		art.draw_rect(Rect2(center+Vector2(-16,-48),Vector2(32*entry.elapsed/ACTION_TIME,3)),Color("d6bd79"))

func hit_rect(index: int) -> Rect2:
	var r: Rect2 = entries[index].rect
	return Rect2(r.position-Vector2(0,34),r.size+Vector2(0,34)).grow(4) if r.size.x > r.size.y else r.grow(6)

func _draw() -> void:
	if arena.phase != "field" or arena.ui.menu_open: return
	for i in range(entries.size()):
		if accessible(i,arena.player):
			var entry: Dictionary = entries[i]
			if entry.actor != null: return
			var label: String = "开门中…" if entry.actor != null and not entry.closing else "关门中…" if entry.actor != null else "E 关门" if entry.open else "E 开门"
			arena.ui.font.draw_string(get_canvas_item(),entry.rect.get_center()+Vector2(-24,26),label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("e8d6a0"))
			break

func distance_to(index: int, point: Vector2) -> float:
	var r: Rect2 = entries[index].rect
	return point.distance_to(point.clamp(r.position,r.end))

func clear_threshold(entry: Dictionary) -> bool:
	# Plan all relocations before committing any, so a failed squeeze cannot move half a crowd.
	var units: Array = [arena.player]
	for i in range(arena.zombies.size()):
		if arena.enemy_floors[i] == entry.floor and arena.zombies[i].health > 0: units.append(arena.zombies[i])
	var affected: Array = []
	for unit in units:
		if entry.rect.grow(8).has_point(unit.position): affected.append(unit)
	var plan: Array = []
	var normal := Vector2.DOWN if entry.rect.size.x > entry.rect.size.y else Vector2.RIGHT
	var tangent := Vector2.RIGHT if normal == Vector2.DOWN else Vector2.DOWN
	var center: Vector2 = entry.rect.get_center()
	var outward: Vector2 = {"N":Vector2.UP,"S":Vector2.DOWN,"W":Vector2.LEFT,"E":Vector2.RIGHT}[entry.side]
	for unit in affected:
		var side := signf((unit.position-center).dot(normal))
		if side == 0: side = signf(unit.velocity.dot(normal))
		if side == 0: side = signf(outward.dot(normal))
		var found := false
		for offset in [0,18,-18,36,-36]:
			var along: float = (unit.position-center).dot(tangent)+offset
			var half: float = (entry.rect.size.x if normal == Vector2.DOWN else entry.rect.size.y)/2.0-9
			if absf(along) > half: continue
			var candidate: Vector2 = center+tangent*along+normal*side*20
			var safe := true
			for other in units:
				if other in affected: continue
				if Geometry2D.get_closest_point_to_segment(other.position,unit.position,candidate).distance_to(other.position)<15: safe = false
			for move in plan:
				if candidate.distance_to(move.position)<16: safe = false
			if not safe: continue
			var old_mask: int = unit.collision_mask
			unit.collision_mask = 1
			var blocked: bool = unit.test_move(Transform2D(0,unit.position),candidate-unit.position)
			unit.collision_mask = old_mask
			if blocked: continue
			plan.append({"unit":unit,"position":candidate}); found = true; break
		if not found: return false
	for move in plan:
		move.unit.position = move.position; move.unit.velocity = Vector2.ZERO
	return true
