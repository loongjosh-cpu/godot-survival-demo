extends Node2D
const Items=preload("res://expedition/items.gd")
const Bag=preload("res://expedition/bag.gd")
var arena
var entries: Dictionary={}
var seeded: Dictionary={}
var serial:=0
var pending:=-1
func level() -> int: return arena.home_site.level if arena.phase=="home" else int(arena.get("current_floor")) if arena.get("current_floor")!=null else 0
func active(entry: Dictionary) -> bool:
	return arena.phase==entry.scope and level()==int(entry.floor)
func observable(entry: Dictionary) -> bool:
	return active(entry) and (entry.scope=="home" or arena.can_observe(entry.position))
func geometry(scope: String,floor_index: int) -> Array:
	if scope=="home":
		var result: Array=arena.home_site.structure(floor_index)
		for station in arena.home_site.stations.values():
			if station.floor==floor_index and station.get("enabled",true) and not station.get("no_collision",false): result.append(station.foot)
		return result
	if arena.get("floor_sizes")!=null:
		var result: Array=arena.Layout.walls(floor_index)
		if arena.doors!=null:
			for door in arena.doors.entries:
				if door.floor==floor_index and not door.open: result.append(door.rect)
		for container in arena.containers:
			if int(container.get("floor",0))==floor_index: result.append(Rect2(Vector2(container.position[0]-12,container.position[1]-10),Vector2(24,10)))
		return result
	return arena.field_walls
func area(scope: String,floor_index: int) -> Rect2:
	if scope=="home": return arena.home_site.ground_bounds() if floor_index==0 else arena.home_site.HOUSE.grow(-12)
	var size: Vector2=Vector2(arena.floor_sizes[floor_index]) if arena.get("floor_sizes")!=null else Vector2(arena.field_size)
	return Rect2(Vector2(12,12),size-Vector2(24,24))
func safe_position(point: Vector2,scope: String,floor_index: int) -> Vector2:
	var obstacles:=geometry(scope,floor_index); var bounds:=area(scope,floor_index)
	var candidates: Array[Vector2]=[point.round()]
	for radius in [16,32,48,72]:
		for offset in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]: candidates.append((point+offset*radius).round())
	for candidate in candidates:
		if not bounds.has_point(candidate): continue
		var blocked:=false
		for obstacle in obstacles:
			if obstacle.grow(7).has_point(candidate): blocked=true; break
		if not blocked: return candidate
	return Vector2.INF
func spawn(id: String,quantity: int,point: Vector2,scope: String,floor_index: int,deadline: float=-1,source: String="drop",state: Dictionary={}) -> Array:
	var added: Array=[]
	if Items.info(id).is_empty() or quantity<=0: return added
	var location:=safe_position(point,scope,floor_index)
	if not location.is_finite(): return added
	var expiry:=Bag.expiry(id,deadline)
	for entry in entries.values():
		if entry.id!=id or entry.scope!=scope or entry.floor!=floor_index or entry.position.distance_to(location)>12: continue
		if not Bag.Filter.same(entry,state):continue
		var moved:=mini(quantity,int(Items.info(id).stack)-int(entry.quantity))
		if moved<=0: continue
		entry.quantity+=moved; quantity-=moved; Bag.inherit_expiry(entry,expiry); added.append(entry.uid)
	while quantity>0:
		serial+=1; var amount:=mini(quantity,int(Items.info(id).stack)); quantity-=amount
		var entry: Dictionary={"uid":serial,"id":id,"quantity":amount,"position":location,"scope":scope,"floor":floor_index,"source":source}
		Bag.inherit_expiry(entry,expiry);Bag.inherit_state(entry,state)
		var visual=load("res://expedition/ground_pickup.gd").new(); visual.system=self; visual.uid=serial; visual.position=location; visual.z_index=int(location.y)+1; add_child(visual); entry.visual=visual; entries[serial]=entry; added.append(serial)
		var next:=safe_position(location+Vector2(12,0),scope,floor_index)
		if next.is_finite(): location=next
	return added
func deliver(outputs: Dictionary,point: Vector2,scope: String,floor_index: int,use_backpack:=true) -> bool:
	var pack=Bag.new(arena.bag.columns,arena.bag.rows); pack.entries=arena.bag.entries.duplicate(true)
	var overflow: Array=[]
	for id in outputs:
		if Items.info(id).is_empty() or int(outputs[id])<=0: return false
		var expiry:=Bag.expiry(id)
		var rest: int=pack.add(id,outputs[id],expiry) if use_backpack else int(outputs[id])
		if rest>0: overflow.append({"id":id,"quantity":rest,"expires_at":expiry})
	var location:=safe_position(point,scope,floor_index)
	if not overflow.is_empty() and not location.is_finite(): return false
	arena.bag.entries=pack.entries
	for entry in overflow: spawn(entry.id,entry.quantity,location,scope,floor_index,entry.expires_at,"crafted")
	if not overflow.is_empty(): arena.message("成品已放在设施旁" if not use_backpack else "背包已满，余下成品已放在设施旁")
	return true
func discard(index: int,amount: int=-1) -> bool:
	if arena.phase not in ["home","field"] or index<0 or index>=arena.bag.entries.size(): return false
	var entry: Dictionary=arena.bag.entries[index]; var count:=int(entry.quantity) if amount<0 else mini(amount,int(entry.quantity))
	var ids:=spawn(entry.id,count,arena.player.position+Vector2(0,18),arena.phase,level(),float(entry.get("expires_at",-1)),"discarded",entry)
	if ids.is_empty(): arena.message("附近没有可放置物品的地面"); return false
	arena.bag.remove(index,count); arena.ui.clear_selection(); arena.ui.rebuild(); return true
func pick(uid: int) -> int:
	if not entries.has(uid) or get_tree().paused: return 0
	var entry: Dictionary=entries[uid]
	if not observable(entry) or arena.player.position.distance_to(entry.position)>24 or not arena.clear_line(arena.player.position,entry.position): return 0
	var before: int=entry.quantity; var rest: int=arena.bag.add(entry.id,before,float(entry.get("expires_at",-1)),entry)
	var moved:=before-rest
	entry.quantity=rest
	if rest==0: entry.visual.queue_free(); entries.erase(uid)
	if moved>0: arena.message("拾取 "+Items.info(entry.id).name+" ×"+str(moved))
	if rest>0: arena.message("背包装不下，地面保留剩余物品")
	return moved
func hit(point: Vector2) -> int:
	var target:=-1; var distance:=INF
	for entry in entries.values():
		if not observable(entry): continue
		if not Rect2(entry.position-Vector2(11,20),Vector2(22,24)).has_point(point): continue
		var delta: float=point.distance_to(entry.position-Vector2(0,8))
		if delta<distance: target=entry.uid; distance=delta
	return target
func command(uid: int) -> bool:
	if get_tree().paused or not entries.has(uid) or not observable(entries[uid]): return false
	arena.stop_sleep(); arena.cancel_command(); pending=uid; arena.intent="pickup"; return true
func movement() -> Vector2:
	if get_tree().paused: return Vector2.ZERO
	if not entries.has(pending) or not observable(entries[pending]): pending=-1; arena.intent=""; return Vector2.ZERO
	var target: Vector2=entries[pending].position
	if arena.player.position.distance_to(target)<=24 and arena.clear_line(arena.player.position,target):
		var uid:=pending; pending=-1; arena.intent=""; pick(uid); return Vector2.ZERO
	var direction: Vector2=arena.path_direction(arena.player.position,target)
	if direction==Vector2.ZERO: pending=-1; arena.intent=""; arena.message("无法到达物品附近")
	return direction
func handle_input(event: InputEvent) -> bool:
	if arena.phase not in ["home","field"] or get_tree().paused or arena.ui.menu_open or arena.ui.has_open_workbench() or arena.ui.settings.opened: return false
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var uid:=hit(get_global_mouse_position())
		if uid>=0: command(uid); return true
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		var nearest:=-1; var distance:=25.0
		for entry in entries.values():
			if observable(entry) and arena.clear_line(arena.player.position,entry.position) and arena.player.position.distance_to(entry.position)<distance:
				nearest=entry.uid; distance=arena.player.position.distance_to(entry.position)
		if nearest>=0: arena.cancel_command(); pick(nearest); return true
	return false
func expire(now: float) -> void:
	for entry in entries.values():
		if entry.has("expires_at") and float(entry.expires_at)<=now: entry.id="spoiled_food"; entry.erase("expires_at")
func populate(points: Array,generation: String) -> void:
	for point in points:
		var key: String=generation+":"+str(point.key)
		if seeded.has(key): continue
		if not spawn(point.id,int(point.quantity),Vector2(point.position[0],point.position[1]),"field",int(point.floor),-1,"map").is_empty(): seeded[key]=true
func _process(_delta: float) -> void:
	for entry in entries.values():
		entry.visual.visible=observable(entry)
		entry.visual.queue_redraw()

func deliver_records(records: Array,point: Vector2,scope: String,floor_index: int) -> bool:
	var pack=Bag.new(arena.bag.columns,arena.bag.rows);pack.entries=arena.bag.entries.duplicate(true)
	var overflow: Array=[]
	for record in records:
		var rest: int=pack.add(record.id,int(record.quantity),float(record.get("expires_at",-1)),record)
		if rest>0:
			var copy: Dictionary=record.duplicate(true);copy.quantity=rest;overflow.append(copy)
	var location:=safe_position(point,scope,floor_index)
	if not overflow.is_empty() and not location.is_finite():return false
	arena.bag.entries=pack.entries
	for record in overflow:spawn(record.id,int(record.quantity),location,scope,floor_index,float(record.get("expires_at",-1)),"armor_work",record)
	return true
