extends Node2D
const RULES=preload("res://expedition/data/fire_defense.json")
const DIRECTIONS=[Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT]
const NAMES=["down","up","left","right"]
const JETS=[preload("res://expedition/art/effects/flame-jet-0.png"),preload("res://expedition/art/effects/flame-jet-1.png"),preload("res://expedition/art/effects/flame-jet-2.png"),preload("res://expedition/art/effects/flame-jet-3.png")]
const GROUND=[preload("res://expedition/art/effects/ground-fire-0.png"),preload("res://expedition/art/effects/ground-fire-1.png"),preload("res://expedition/art/effects/ground-fire-2.png")]
var arena
var clock:=0.0
var states: Dictionary={}
var zones: Dictionary={}
var serial:=0
var selected:=""
var feedback_at: Dictionary={}
func register(id: String) -> void:
	states[id]={"enabled":false,"direction":0,"fuel_id":"","fuel_left":0.0,"spray_left":0.0,"ready_at":0.0,"zone":-1,"chosen_fuel":"alcohol"}
func open(id: String) -> void:
	if not arena.home_site.accessible(id):return
	selected=id;arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.ui.page="flamer";arena.ui.menu_open=true;arena.ui.rebuild()
func stop(state: Dictionary,at: float) -> void:
	if state.spray_left>0:state.spray_left=0.0;state.ready_at=at+float(RULES.data.cooldown_seconds)
func end_battle() -> void:
	for state in states.values():stop(state,clock)
func toggle(id: String) -> void:
	if not states.has(id):return
	states[id].enabled=not states[id].enabled
	if not states[id].enabled:stop(states[id],clock)
	arena.ui.rebuild()
func set_direction(id: String,index: int) -> void:
	if arena.defending() or index<0 or index>3:return
	states[id].direction=index;update_sprite(id);arena.ui.rebuild()
func update_sprite(id: String) -> void:
	var station: Dictionary=arena.home_site.stations.get(id,{})
	if station.is_empty() or station.get("destroyed",false):return
	station.sprite.texture=load("res://expedition/art/home/flamer-"+NAMES[int(states[id].direction)]+"-runtime-v1.png")
func load_fuel(id: String,fuel: String="alcohol") -> bool:
	if not states.has(id) or not RULES.data.fuel_heat.has(fuel) or not arena.home_site.accessible(id) or arena.home_site.stations[id].get("maintenance",false):return false
	var state: Dictionary=states[id]
	if state.fuel_left>.000001:return false
	var plan: Dictionary=arena.construction.plan({"inputs":{fuel:1}})
	if not plan.missing.is_empty():arena.ui.notice("缺少"+arena.Items.info(fuel).name);return false
	for line in plan.lines:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	state.fuel_id=fuel;state.fuel_left=float(RULES.data.fuel_heat[fuel]);arena.sync_store(-1);arena.ui.rebuild();return true
func unload_fuel(id: String) -> bool:
	if not states.has(id) or not arena.home_site.accessible(id) or arena.home_site.stations[id].get("maintenance",false):return false
	var state: Dictionary=states[id]
	if not is_equal_approx(state.fuel_left,float(RULES.data.fuel_heat.get(state.fuel_id,-1))):return false
	if arena.bag.add(state.fuel_id,1)>0:arena.ui.notice("背包装不下燃料");return false
	stop(state,clock);state.fuel_left=0;state.fuel_id="";arena.ui.rebuild();return true
func snapshot(id: String) -> Dictionary:
	var station: Dictionary=arena.home_site.stations[id];var direction: Vector2=DIRECTIONS[int(states[id].direction)];var foot: Rect2=station.foot
	var origin: Vector2=foot.get_center()+direction*(foot.size.y*.5 if direction.y!=0 else foot.size.x*.5)+direction*.01
	return {"source":id,"source_foot":foot,"floor":station.floor,"origin":origin,"direction":direction,"patches":{}}
func inside(zone: Dictionary,point: Vector2) -> bool:
	var offset: Vector2=point-zone.origin;var right: Vector2=Vector2(zone.direction.y,-zone.direction.x)
	return absf(offset.dot(right))<=24 and offset.dot(zone.direction)>=0 and offset.dot(zone.direction)<48
func visible_point(zone: Dictionary,point: Vector2) -> bool:
	if zone.get("portable",false):return not arena.fire_items.cast(zone.visibility_origin,point,zone.get("scope","home"),int(zone.floor)).blocked
	var station: Dictionary=arena.home_site.stations.get(zone.source,{})
	var ignore: String=zone.source if station.get("foot",Rect2())==zone.source_foot else ""
	return arena.raids.line_clear(zone.origin,point,int(zone.floor),ignore)
func local_point(zone: Dictionary,x: float,y: float) -> Vector2:
	return zone.origin+Vector2(zone.direction.y,-zone.direction.x)*x+zone.direction*y
func triggering(zone: Dictionary) -> bool:
	for actor in arena.raids.actors:
		if is_instance_valid(actor) and actor.health>0 and actor.raid_floor==zone.floor and inside(zone,actor.position) and visible_point(zone,actor.position):return true
	return false
func refresh_zone(zone: Dictionary,until: float) -> void:
	for y in range(6):
		for x in range(6):
			if visible_point(zone,local_point(zone,-24+x*8+4,y*8+4)):zone.patches[Vector2i(x,y)]=until
func exposure(zone: Dictionary,point: Vector2,before: float,dt: float) -> float:
	if not inside(zone,point) or not visible_point(zone,point):return 0
	var offset: Vector2=point-zone.origin;var right:=Vector2(zone.direction.y,-zone.direction.x)
	var cell:=Vector2i(clampi(floori((offset.dot(right)+24)/8),0,5),clampi(floori(offset.dot(zone.direction)/8),0,5))
	return maxf(0,minf(before+dt,float(zone.patches.get(cell,before)))-maxf(before,float(zone.get("starts_at",before))))
func add_ground(point: Vector2,scope: String,floor_index: int,seconds: float,at_time: float=-1) -> int:
	serial+=1
	var start: float=clock if at_time<0 else at_time
	var zone: Dictionary={"source":"","source_foot":Rect2(),"scope":scope,"floor":floor_index,"origin":point-Vector2(0,24),"visibility_origin":point,"portable":true,"direction":Vector2.DOWN,"patches":{},"starts_at":start}
	refresh_zone(zone,start+seconds)
	if zone.patches.is_empty():return -1
	zones[serial]=zone;queue_redraw();return serial
func clear_patches(point: Vector2,scope: String,floor_index: int,apply: bool=true) -> int:
	var count:=0;var area:=Rect2(point-Vector2(24,24),Vector2(48,48))
	for zone in zones.values():
		if zone.get("scope","home")!=scope or zone.floor!=floor_index:continue
		for cell in zone.patches.keys():
			var location:=local_point(zone,-24+cell.x*8+4,cell.y*8+4)
			if float(zone.patches[cell])<=clock or not area.has_point(location) or arena.fire_items.cast(arena.player.position,location,scope,floor_index).blocked:continue
			count+=1
			if apply:zone.patches.erase(cell)
	queue_redraw();return count
func exposure_at(scope: String,floor_index: int,point: Vector2,before: float,dt: float) -> float:
	var exposed:=0.0
	for zone in zones.values():
		if zone.get("scope","home")==scope and zone.floor==floor_index:exposed=maxf(exposed,exposure(zone,point,before,dt))
	return exposed
func hurt_actor(actor,scope: String,floor_index: int,before: float,dt: float) -> void:
	if not is_instance_valid(actor) or actor.health<=0:return
	var exposed:=exposure_at(scope,floor_index,actor.position,before,dt)
	if exposed<=0:return
	actor.health=maxf(0,actor.health-float(RULES.data.damage_per_second)*exposed)
	if clock>=float(feedback_at.get(actor.get_instance_id(),0)) or actor.health<=0:
		actor.receive_hit(0,Vector2.ZERO,0);feedback_at[actor.get_instance_id()]=clock+.5
	actor.queue_redraw()
func damage_targets(before: float,dt: float) -> void:
	if zones.is_empty():return
	for actor in arena.raids.actors:
		if is_instance_valid(actor):hurt_actor(actor,"home",actor.raid_floor,before,dt)
	if arena.get("enemy_floors")!=null and zones.values().any(func(zone):return zone.get("scope","home")=="field"):
		for i in range(arena.zombies.size()):
			if i<arena.enemy_floors.size() and int(arena.enemy_floors[i])>=0:hurt_actor(arena.zombies[i],"field",int(arena.enemy_floors[i]),before,dt)
	if arena.phase not in ["home","field"] or arena.health<=0 or arena.travelling:return
	var floor_index: int=arena.home_site.level if arena.phase=="home" else int(arena.get("current_floor")) if arena.get("current_floor")!=null else 0
	var exposed:=exposure_at(arena.phase,floor_index,arena.player.position,before,dt)
	if exposed>0:
		arena.health=maxf(0,arena.health-float(RULES.data.damage_per_second)*exposed)
		if arena.health<=0:arena.end_run("在火区中失去生命，本次生存结束")
func advance(seconds: float,can_start: bool=true) -> void:
	if get_tree().paused or arena.phase=="ended":return
	can_start=can_start and arena.defending() and arena.raids.schedule.stage=="battle"
	var remaining:=maxf(0,seconds)
	while remaining>.0000001:
		var dt:=minf(remaining,1.0/30.0);remaining-=dt;var before:=clock
		for id in states.keys():
			var state: Dictionary=states[id];var station: Dictionary=arena.home_site.stations.get(id,{})
			if station.is_empty() or station.get("destroyed",false):stop(state,clock);states.erase(id);continue
			if not can_start or not state.enabled or station.get("maintenance",false):stop(state,clock)
			elif state.spray_left<=0 and clock+.0000001>=state.ready_at and state.fuel_left>.000001:
				var zone:=snapshot(id)
				if triggering(zone):
					serial+=1;zones[serial]=zone;state.zone=serial;state.spray_left=float(RULES.data.spray_seconds)
			if state.spray_left>0:
				var use:=minf(dt,minf(state.spray_left,state.fuel_left/float(RULES.data.heat_per_second)));var heat:=use*float(RULES.data.heat_per_second)
				state.fuel_left=maxf(0,state.fuel_left-heat);arena.power.burned_heat+=heat
				refresh_zone(zones[state.zone],clock+use+float(RULES.data.linger_seconds))
				if state.fuel_left<=.000001:state.fuel_left=0.0
				if state.spray_left-use<=.0000001 or state.fuel_left<=.000001:stop(state,clock+use)
				else:state.spray_left-=use
		clock+=dt
		if arena.fire_items!=null:arena.fire_items.advance(dt,before)
		if arena.traps!=null:arena.traps.advance(dt,before)
		damage_targets(before,dt)
		for key in zones.keys():
			var zone: Dictionary=zones[key]
			for cell in zone.patches.keys():
				if zone.patches[cell]<=clock+.0000001:zone.patches.erase(cell)
			if zone.patches.is_empty() and not states.values().any(func(state):return state.zone==key and state.spray_left>0):zones.erase(key)
		if arena.phase=="ended":break
	queue_redraw()
func _draw() -> void:
	if arena.phase not in ["home","field"]:return
	for zone in zones.values():
		if zone.get("scope","home")!=arena.phase or zone.floor!=(arena.home_site.level if arena.phase=="home" else arena.fire_items.floor_now()):continue
		var ground: Texture2D=GROUND[int(clock*8)%3]
		draw_set_transform(zone.origin,zone.direction.angle()-PI/2)
		for cell in zone.patches:
			if not visible_point(zone,local_point(zone,-24+cell.x*8+4,cell.y*8+4)):continue
			var point:=Vector2(-24+cell.x*8,cell.y*8);var deadline: float=zone.patches[cell]
			var src:=Rect2(Vector2(cell.x,cell.y)*ground.get_size()/6,ground.get_size()/6)
			draw_texture_rect_region(ground,Rect2(point,Vector2(8,8)),src,Color(1,1,1,minf(1,(deadline-clock)/2)))
		draw_set_transform(Vector2.ZERO)
	for id in states:
		var state: Dictionary=states[id]
		if state.spray_left<=0 or not zones.has(state.zone):continue
		var zone: Dictionary=zones[state.zone]
		if zone.get("scope","home")!=arena.phase or zone.floor!=(arena.home_site.level if arena.phase=="home" else arena.fire_items.floor_now()):continue
		var jet: Texture2D=JETS[int(clock*12)%4];draw_set_transform(zone.origin,zone.direction.angle()-PI/2)
		for cell in zone.patches:
			if not visible_point(zone,local_point(zone,-24+cell.x*8+4,cell.y*8+4)):continue
			var point:=Vector2(-24+cell.x*8,cell.y*8)
			draw_texture_rect_region(jet,Rect2(point,Vector2(8,8)),Rect2(Vector2(cell.x,cell.y)*jet.get_size()/6,jet.get_size()/6))
		draw_set_transform(Vector2.ZERO)
