extends Node2D
const Plant = preload("res://systems/plant_state.gd")
const Bag = preload("res://expedition/bag.gd")
const Items = preload("res://expedition/items.gd")
const CROPS = preload("res://expedition/data/crop_catalog.json")
var arena
var kitchens: Dictionary={}
var jobs: Dictionary={}
var facilities: Dictionary={}
func work_panels() -> Array:
	var result: Array=kitchens.values(); result.append_array(facilities.values()); return result
var selected_station := ""
var serial := 0
func crop(id: String) -> Dictionary:
	for entry in CROPS.data:
		if entry.id==id: return entry
	return {}
func on_built(id: String, definition: Dictionary) -> void:
	var station: Dictionary=arena.home_site.stations[id]
	station.kind=definition.kind
	if definition.kind in ["drone_platform","network_station"]:
		arena.power.register_load(id,float(definition.continuous_watts));arena.logistics.register(id)
		if definition.kind=="drone_platform":
			var panel=load("res://expedition/drone_panel.gd").new();panel.arena=arena;panel.station_id=id;arena.ui.add_child(panel);facilities[id]=panel
			station.preview=Sprite2D.new();station.preview.z_index=2000;arena.home_site.levels[station.floor].add_child(station.preview)
		return
	if definition.kind=="flamer":arena.fire_defense.register(id);return
	if definition.kind=="soundwall":
		station.no_collision=true;station.body.set_meta("passable",true);station.body.collision_layer=0;arena.home_site.refresh();return
	if definition.kind in ["rain_collector","water_tank","weather_station"]:
		if definition.has("continuous_watts"):arena.power.register_load(id,float(definition.continuous_watts))
		arena.utilities.register(id,definition);return
	if definition.kind=="hunting_trap":arena.hunting.register(id);return
	if definition.kind in ["sandbag","bed","sofa","treadmill"]:return
	if definition.kind=="barbed_wire":
		station.no_collision=true;station.body.set_meta("passable",true);station.body.collision_layer=0;arena.home_site.refresh();return
	if definition.kind in ["turret","railgun"]:arena.raids.register_turret(id);return
	if definition.kind=="power":
		arena.power.on_built(id,definition)
		if definition.id=="wind_generator":arena.utilities.register(id,definition)
		return
	if definition.has("continuous_watts"): arena.power.register_load(id,float(definition.continuous_watts))
	if definition.kind=="cold_storage":
		station.grid=Bag.new(int(definition.capacity[0]),int(definition.capacity[1])); station.shared=false; return
	if definition.kind=="planter":
		station.plants=[]
		for i in range(int(definition.slots)): station.plants.append(Plant.new())
		if arena.thermal!=null:arena.thermal.state(station,arena.world_time)
	else:
		var path: String={"workbench":"workbench_panel","kitchen":"kitchen_panel","electric_kitchen":"electric_kitchen_panel","furnace":"furnace_panel","well":"well_panel","sewing":"sewing_panel","mill":"mill_panel","medical":"medical_panel","distiller":"distiller_panel","brewer":"brewing_panel","composter":"compost_panel","drying":"drying_panel","pickling":"pickling_panel","butcher":"butcher_panel"}[definition.kind]
		var kitchen=load("res://expedition/"+path+".gd").new()
		kitchen.arena=arena; kitchen.station_id=id; arena.ui.add_child(kitchen)
		if definition.kind in ["electric_kitchen","medical"]: arena.power.register_worker(id,20 if definition.kind=="medical" else 0)
		if definition.kind=="kitchen": kitchens[id]=kitchen
		else: facilities[id]=kitchen
		station.preview=Sprite2D.new(); station.preview.z_index=2000; arena.home_site.levels[station.floor].add_child(station.preview)
func open(id: String) -> void:
	if not arena.home_site.accessible(id) or arena.home_site.stations[id].get("maintenance",false): return
	arena.stop_sleep()
	if kitchens.has(id): kitchens[id].open(); return
	if facilities.has(id): facilities[id].open(); return
	selected_station=id; arena.ui.page="planter"; arena.ui.menu_open=true; arena.ui.rebuild()
func job_key(id: String, slot: int) -> String: return id+":"+str(slot)
func validate_action(id: String, slot: int, kind: String) -> String:
	if not arena.home_site.accessible(id): return "请靠近盆栽操作"
	if jobs.has(job_key(id,-2)):return "温控附属正在作业，先完成或取消"
	if jobs.has(job_key(id,-1)): return "生长灯正在安装，先完成或取消"
	var plants: Array=arena.home_site.stations[id].plants
	if slot<0 or slot>=plants.size(): return "无效种植槽"
	if jobs.has(job_key(id,slot)): return "已有活动；长按E继续或取消"
	var plant=plants[slot]
	if kind=="sow" and not plant.crop.is_empty(): return "该槽已有作物"
	if kind!="sow" and plant.crop.is_empty(): return "请先播种"
	if kind=="harvest" and not plant.mature(): return "作物尚未成熟"
	if kind=="fertilize" and (plant.fertilized or plant.mature()): return "本轮已施肥，或已成熟"
	if kind=="water" and plant.mature(): return "成熟待收无需浇水保鲜"
	return ""
func harvest_outputs(plant) -> Dictionary:
	var outputs: Dictionary={str(plant.crop.id):plant.yield_count()}
	if not plant.crop.has("regrow_hours"):outputs[str(plant.crop.seed)]=1
	return outputs
func fits_harvest(plant) -> bool:
	var probe=Bag.new(arena.bag.columns,arena.bag.rows); probe.entries=arena.bag.entries.duplicate(true)
	for item in harvest_outputs(plant):
		if probe.add(item,harvest_outputs(plant)[item])>0: return false
	return true
func crop_allowed(id: String,crop_id: String) -> bool:
	var mushroom_only: bool=arena.home_site.stations[id].get("build_spec",{}).get("mushroom_only",false)
	return mushroom_only==bool(crop(crop_id).get("dark_only",false))
func start_action(id: String, slot: int, kind: String, crop_id := "potato") -> bool:
	if not arena.labor_allowed(true):return false
	var issue:=validate_action(id,slot,kind)
	if issue!="": arena.message(issue); return false
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate(): arena.message("身体状态不允许劳动，请休息或补给"); return false
	var plant=arena.home_site.stations[id].plants[slot]
	var inputs: Dictionary={}; var energy:=3
	if kind=="sow":
		if crop(crop_id).is_empty(): return false
		if not crop_allowed(id,crop_id):arena.message("蘑菇只能种在菌床，菌床只接受蘑菇");return false
		arena.power.dispatch(arena.world_time)
		if not Plant.temperature_allowed(crop(crop_id),float(climate(arena.home_site.stations[id],arena.world_time).temperature)):arena.message("当前温度不在作物可生长范围内");return false
		inputs[str(crop(crop_id).seed)]=1
	elif kind=="water": inputs.raw_water=int(plant.crop.get("water_cost",1)); energy=1
	elif kind=="fertilize": inputs.fertilizer=1; energy=1
	elif not fits_harvest(plant): arena.message("背包需同时放下收获与返还种子；作物留在原位"); return false
	var plan=arena.construction.plan({"inputs":inputs})
	if not plan.missing.is_empty(): arena.message("缺少："+"、".join(plan.missing)); return false
	for line in plan.lines: arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	arena.sync_store(-1)
	jobs[job_key(id,slot)]={"station":id,"slot":slot,"kind":kind,"crop_id":crop_id,"energy":energy,"progress":0.0,"sources":plan.lines,"issue":""}
	arena.ui.back(); arena.cancel_command(); arena.message("近旁静止长按E："+action_name(kind)+" · 松手暂停，左键盆栽管理")
	return true
func action_name(kind: String) -> String: return {"sow":"播种","water":"浇水","fertilize":"施肥","harvest":"收获","lamp":"安装生长灯"}.get(kind,kind)
func nearest_job() -> String:
	var nearest: String=arena.home_site.nearest()
	for key in jobs:
		if jobs[key].station==nearest: return key
	return ""
func advance_work(delta: float) -> float:
	if arena.phase!="home" or get_tree().paused or arena.sleeping or arena.player.velocity.length()>0.1 or not Input.is_physical_key_pressed(KEY_E): return 0
	var key:=nearest_job()
	if key!="": return advance_job(key,delta)
	for panel in work_panels():
		if arena.home_site.nearest()!=panel.station_id: continue
		var actual: float=panel.advance_work(delta)
		if actual>0: return actual
	return 0
func advance_job(key: String, delta: float) -> float:
	if not arena.labor_allowed():return 0
	if not jobs.has(key) or get_tree().paused or arena.phase!="home" or (arena.survival.energy<=0 and float(jobs[key].energy)>0) or arena.health<=20 or not arena.survival.can_accelerate(): return 0
	var job: Dictionary=jobs[key]
	if not arena.home_site.accessible(job.station) or arena.home_site.stations[job.station].get("maintenance",false): return 0
	if float(job.progress)>=0.999999: finish_job(key); return 0
	var minutes:=float(job.get("minutes",10)); var duration:=minf(minutes/2,15)
	var seconds:=minf(maxf(delta,0),(1-float(job.progress))*duration)/duration*minutes*60
	var rate:=float(job.energy)/(minutes/60)
	if arena.survival.food_left>0: seconds=minf(seconds,arena.survival.food_left)
	if rate>0:seconds=minf(seconds,arena.survival.energy/(rate*arena.survival.energy_cost_scale())*3600)
	var actual: float=arena.advance_calendar(seconds,false,rate,true)
	if not jobs.has(key):return actual
	job.progress+=actual/(minutes*60)
	if job.progress>=0.999999: finish_job(key)
	return actual
func finish_job(key: String) -> bool:
	var job: Dictionary=jobs[key]
	if str(job.kind).begins_with("thermal_"):return arena.thermal.finish_job(key)
	var plant=arena.home_site.stations[job.station].plants[job.slot]
	match job.kind:
		"lamp":
			if not arena.power.mount(job.station,str(job.get("lamp_kind","strong")),job.get("lamp_returns",{})):
				job.issue="无法安全退回灯具材料，腾出空间后继续";return false
		"sow":
			if not Plant.temperature_allowed(crop(job.crop_id),float(climate(arena.home_site.stations[job.station],arena.world_time).temperature)):
				job.issue="当前温度不适，恢复温度后继续或取消退种";return false
			plant.sow(crop(job.crop_id))
		"water": plant.water_until=arena.world_time+86400
		"fertilize": plant.fertilized=true
		"harvest":
			if not fits_harvest(plant): job.issue="背包已满，整理后长按E完成收获"; arena.message(job.issue); return false
			for item in harvest_outputs(plant):
				var remainder: int=arena.bag.add(item,harvest_outputs(plant)[item]);assert(remainder==0)
			plant.harvested()
	jobs.erase(key); arena.message(action_name(job.kind)+"完成"); return true
func cancel_action(key: String) -> void:
	if not jobs.has(key): return
	var job: Dictionary=jobs[key]
	if arena.thermal!=null:arena.thermal.cancel(job)
	var remaining: Dictionary={}
	for line in job.sources:
		var rest: int=arena.construction.refund_to_source(line)
		if rest>0: remaining[line.id]=int(remaining.get(line.id,0))+rest
	arena.sync_store(-1)
	if not remaining.is_empty(): refund_packet(job.station,remaining)
	jobs.erase(key); arena.power.dispatch(arena.world_time);arena.message("活动取消，原料已退；已用时间和精力不退")
	if arena.ui.menu_open: arena.ui.rebuild()
func refund_packet(id: String, items: Dictionary) -> void:
	serial+=1; var station: Dictionary=arena.home_site.stations[id]; var packet_id:="plant_refund_"+str(serial)
	var point: Vector2=station.position+Vector2(32,24)
	arena.home_site.current_root=arena.home_site.levels[station.floor]
	arena.home_site.add_station(packet_id,"退料包",point,Rect2(point-Vector2(6,6),Vector2(12,12)),"res://expedition/art/school/container-supply-closed-v1.png",Vector2(20,20),station.floor)
	var packet: Dictionary=arena.home_site.stations[packet_id]
	packet.grid=Bag.new(2,2); packet.refund=true; packet.no_collision=true
	for item in items:
		var remainder: int=packet.grid.add(item,items[item]);assert(remainder==0)
	arena.home_site.apply_geometry()
func climate(station: Dictionary, time: float) -> Dictionary:
	var climate: Dictionary=arena.home_site.environment_at(station.position,station.floor,time)
	if arena.thermal!=null:climate=arena.thermal.climate(station,time,climate)
	if arena.power!=null and arena.power.lamps.has(station.id) and arena.power.lamps[station.id].powered:climate.light_level=mini(2,int(climate.light_level)+int(arena.power.lamps[station.id].get("light_bonus",2)))
	if station.get("build_spec",{}).get("mushroom_only",false):climate.light_level=0
	return climate
func advance_calendar(start: float, finish: float) -> void:
	if arena.power!=null: arena.power.advance(start,finish,advance_plants)
	else: advance_plants(start,finish)
	for panel in facilities.values():
		if panel.has_method("advance_background"):
			if arena.home_site.stations.get(panel.station_id,{}).get("maintenance",false):
				if panel.order.state=="working":panel.order.started_at+=finish-start;panel.order.deadline+=finish-start
				continue
			panel.advance_background(finish)
	Bag.calendar=finish
	if arena.drops!=null: arena.drops.expire(finish)
	expire_inventory()
	if arena.hunting!=null:arena.hunting.advance(start,finish)
func advance_plants(start: float, finish: float) -> void:
	if arena.logistics!=null:arena.logistics.advance(start,finish)
	if arena.thermal!=null:arena.thermal.advance_to(start)
	if arena.utilities!=null:arena.utilities.advance(start,finish)
	for station in arena.home_site.stations.values():
		if station.get("destroyed",false) or station.get("maintenance",false):continue
		if station.get("kind","")=="cold_storage":
			if arena.power.powered(station.id):
				for entry in station.grid.entries:
					if entry.has("expires_at") and float(entry.expires_at)>start: entry.expires_at+=(finish-start)*0.8
			station.grid.expire(finish)
		if station.get("kind","")=="planter":
			for plant in station.plants: plant.advance(start,finish,environment_for.bind(station))
	if arena.thermal!=null:arena.thermal.advance_to(finish)
func environment_for(time: float, station: Dictionary) -> Dictionary: return climate(station,time)
func all_panels() -> Array:
	var result: Array=[arena.ui.workbench]; result.append_array(work_panels()); return result
func expire_inventory() -> void:
	if arena.garage!=null:arena.garage.expire_cargo(arena.world_time)
	arena.bag.expire(arena.world_time)
	for index in range(-1,arena.containers.size()):
		if arena.grid_for_store(index).expire(arena.world_time): arena.sync_store(index)
	for station in arena.home_site.stations.values():
		if station.get("destroyed",false):continue
		if station.has("grid"): station.grid.expire(arena.world_time)
	for panel in all_panels():
		if panel.order.state in ["ready","working"]:
			for entry in panel.left.entries:
				if entry.has("expires_at") and float(entry.expires_at)<=arena.world_time and int(entry.get("locked",0))>0:
					panel.order.cancel(); panel.order.issue="食材变质，制作已取消，原料留在左侧"; break
		panel.left.expire(arena.world_time)
func _process(_delta: float) -> void:
	queue_redraw()
	for panel in work_panels():
		var id: String=panel.station_id; var station: Dictionary=arena.home_site.stations[id]
		station.preview.visible=arena.phase=="home" and station.floor==arena.home_site.level and panel.order.state in ["ready","working"]
		if station.preview.visible:
			station.preview.texture=arena.ui.icon(panel.order.recipe.outputs.keys()[0]); station.preview.scale=Vector2.ONE*18/station.preview.texture.get_width(); station.preview.position=station.position+Vector2(0,-station.size.y-8)
func _draw() -> void:
	if arena.phase!="home": return
	for station in arena.home_site.stations.values():
		if station.get("destroyed",false):continue
		if station.floor!=arena.home_site.level or station.get("kind","")!="planter": continue
		for i in range(station.plants.size()):
			var plant=station.plants[i]
			if plant.crop.is_empty(): continue
			var path: String="res://expedition/art/icons/plant_sprout.png" if plant.growth<plant.target()*0.3 else "res://expedition/art/icons/plant_foliage.png"
			if plant.mature() and plant.crop.id=="herb":path="res://expedition/art/icons/herb.png"
			if plant.mature() and plant.crop.has("mature_art"):path=str(plant.crop.mature_art)
			var point: Vector2=station.position+Vector2((i-(station.plants.size()-1)/2.0)*18,-station.size.y*0.5-8)
			if station.plants.size()>2: point=station.position+Vector2((i%3-1)*22,-station.size.y*0.6-12+int(i/3)*15)
			draw_texture_rect(arena.ui.icon(path.get_file().trim_suffix(".png")),Rect2(point-Vector2(10,20),Vector2(20,24)),false,Color(1,1,1,station.sprite.modulate.a))
	for key in jobs:
		var job: Dictionary=jobs[key]; var station: Dictionary=arena.home_site.stations[job.station]
		if station.floor!=arena.home_site.level: continue
		var point: Vector2=station.position+Vector2(-24,32+job.slot*6)
		draw_rect(Rect2(point,Vector2(48,4)),Color("172520")); draw_rect(Rect2(point,Vector2(48*job.progress,4)),Color("c2bb77"))

func handle_input(event: InputEvent) -> bool:
	if arena.phase!="home" or arena.ui.menu_open or arena.ui.has_open_workbench() or arena.ui.settings.opened: return false
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		var station: String=arena.home_site.nearest()
		if nearest_job()!="": return true
		for panel in work_panels():
			if panel.station_id==station and panel.order.state in ["ready","working"]: return true
	return false

func next_boundary(now: float,limit: float) -> float:
	for panel in facilities.values():
		if panel.order.has_method("next_boundary"):
			if arena.home_site.stations.get(panel.station_id,{}).get("maintenance",false):
				for entry in panel.left.entries:
					var deadline: float=float(entry.get("expires_at",-1))
					if int(entry.get("locked",0))>0 and deadline>now+0.000001:limit=minf(limit,deadline)
			else:limit=panel.order.next_boundary(now,limit)
	return limit
