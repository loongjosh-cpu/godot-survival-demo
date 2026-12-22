extends Node2D
const ANIMALS=preload("res://expedition/data/hunting_animals.json")
const CAPTURE_RATE:=0.30
const LARGE_CAPTURE_RATE:=0.15
const EGG_RATE:=0.20
var arena
var traps: Dictionary={}
var selected:=""
var rng:=RandomNumberGenerator.new()
var random_value: Callable # Optional deterministic provider for noninteractive verification.
func _ready():rng.randomize()
func register(id: String) -> void:
	traps[id]={"last_day":floori(arena.world_time/86400),"records":[],"captured_at":-1.0,"rolls":0}
func is_large(id: String) -> bool:
	return arena.home_site.stations.get(id,{}).get("build_spec",{}).get("large_capture",false)
func occupied_large(id: String) -> bool:
	return is_large(id) and not records(id).is_empty()
func roll() -> float:
	var value: float=float(random_value.call()) if random_value.is_valid() else rng.randf()
	return clampf(value,0,0.999999999)
func live(id: String) -> bool:
	var station: Dictionary=arena.home_site.stations.get(id,{})
	return not station.is_empty() and not station.get("destroyed",false) and not station.get("build_site",false)
func records(id: String) -> Array:
	if not traps.has(id):return []
	expire(id,arena.world_time);return traps[id].records.duplicate(true)
func expire(id: String,now: float) -> void:
	for item in traps[id].records:
		if item.has("expires_at") and float(item.expires_at)<=now:
			item.id="spoiled_food";item.erase("expires_at")
func advance(start: float,finish: float) -> void:
	if arena.get_tree().paused or finish<start:return
	for day in range(floori(start/86400)+1,floori(finish/86400)+1):
		for id in traps:
			var state: Dictionary=traps[id]
			if day<=int(state.last_day):continue
			state.last_day=day
			if not live(id) or arena.home_site.stations[id].get("maintenance",false) or not state.records.is_empty():continue
			if is_large(id) and arena.repairs.jobs.has(id):continue
			state.rolls+=1
			if roll()>=(LARGE_CAPTURE_RATE if is_large(id) else CAPTURE_RATE):continue
			var chosen: Dictionary={};var pick:=roll();var cumulative:=0.0
			for animal in ANIMALS.data:
				cumulative+=float(animal.get("large_weight",0) if is_large(id) else animal.weight)
				if pick<cumulative/100.0:chosen=animal;break
			if chosen.is_empty():continue
			var captured: float=day*86400.0;state.captured_at=captured
			state.records.append({"id":chosen.carcass,"quantity":1,"expires_at":captured+259200})
			if chosen.bird and roll()<EGG_RATE:state.records.append({"id":"egg","quantity":1,"expires_at":captured+259200})
	for id in traps:expire(id,finish)
func collect(id: String) -> bool:
	if not live(id) or not traps.has(id) or arena.phase!="home" or not arena.home_site.accessible(id):return false
	if not arena.labor_allowed():arena.ui.notice("袭击期间不能收取猎物");return false
	if arena.home_site.stations[id].get("maintenance",false):return false
	var payload:=records(id)
	if payload.is_empty():return false
	arena.survival.calendar=arena.world_time;arena.survival.resolve_time();arena.medical.sync_modifiers(arena.survival,arena.world_time)
	var cost: float=arena.survival.energy_cost_scale()
	if arena.survival.energy+0.000001<cost:arena.ui.notice("精力不足，休息后再收取");return false
	var station: Dictionary=arena.home_site.stations[id]
	if not arena.drops.deliver_records(payload,station.position+Vector2(0,20),"home",station.floor):arena.ui.notice("附近没有安全落点，猎物仍在陷阱中");return false
	arena.survival.energy=maxf(0,arena.survival.energy-cost);traps[id].records.clear();traps[id].captured_at=-1
	arena.ui.rebuild();return true
func open(id: String) -> void:
	if not live(id) or not arena.home_site.accessible(id):return
	selected=id;arena.ui.page="hunting";arena.ui.menu_open=true;arena.ui.rebuild()
func interact(id: String) -> void:
	if not records(id).is_empty():collect(id)
	else:open(id)
func _process(_delta: float) -> void:
	for id in traps:
		if not live(id):continue
		var station: Dictionary=arena.home_site.stations[id]
		var path: String="res://expedition/art/home/hunting-trap-closed-runtime-v1.png" if not traps[id].records.is_empty() else "res://expedition/art/home/hunting-trap-open-runtime-v1.png"
		station.sprite.texture=load(path)
		station.sprite.modulate=Color("c4d0dd") if is_large(id) else Color.WHITE
	queue_redraw()
func _draw() -> void:
	if arena.phase!="home":return
	for id in traps:
		if not live(id):continue
		var station: Dictionary=arena.home_site.stations[id]
		if station.floor!=arena.home_site.level:continue
		if is_large(id):
			var point: Vector2=station.position+Vector2(0,-6)
			draw_arc(point,13,PI,TAU,12,Color("cbd1d4"),2)
			for x in [-9,-3,3,9]:draw_line(point+Vector2(x,-9),point+Vector2(x,-5),Color("dce3e5"),1)
		if traps[id].records.is_empty():continue
		var texture: Texture2D=arena.ui.icon(traps[id].records[0].id)
		if texture!=null:draw_texture_rect(texture,Rect2(station.position+Vector2(-9,-station.size.y-19),Vector2(18,18)),false)
