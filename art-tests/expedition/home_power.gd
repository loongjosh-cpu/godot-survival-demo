extends Node2D
const LAMP=preload("res://expedition/data/grow_lamp.json")
const LAMPS=preload("res://expedition/data/grow_lamps.json")
func lamp_spec(kind: String="strong") -> Dictionary:return LAMPS.data.get(kind,{})
func lamp_busy(id: String) -> bool:return arena.homestead.jobs.has(arena.homestead.job_key(id,-1))
func lamp_change(id: String,kind: String) -> Dictionary:
	var wanted: Dictionary=lamp_spec(kind);var old: Dictionary=lamp_spec(str(lamps[id].get("kind","strong"))) if lamps.has(id) else {"inputs":{}}
	var inputs: Dictionary={};var returns: Dictionary={}
	for item in wanted.inputs:
		var amount:=int(wanted.inputs[item])-int(old.inputs.get(item,0))
		if amount>0:inputs[item]=amount
	for item in old.inputs:
		var amount:=int(old.inputs[item])-int(wanted.inputs.get(item,0))
		if amount>0:returns[item]=amount
	return {"inputs":inputs,"returns":returns}
var arena
var devices: Dictionary={}
var lamps: Dictionary={}
var workers: Dictionary={}
var loads: Dictionary={}
var charge:=0.0
var produced:=0.0
var consumed:=0.0
var burned_heat:=0.0
var spilled:=0.0
var sunny:=true # Test/debug permission; actual weather must also be clear.
const FUEL_HEAT={"charcoal":10.0,"alcohol":30.0,"diesel":40.0,"gasoline":60.0}
var selected_fuels: Dictionary={}
var sequence:=0
var selected:=""
func on_built(id: String,spec: Dictionary):
	sequence+=1; devices[id]={"id":id,"type":spec.power_type,"watts":float(spec.watts),"capacity":float(spec.capacity_wh),"enabled":true,"sequence":sequence}
	if spec.power_type=="generator": devices[id].merge({"heat_per_hour":float(spec.heat_per_hour),"fuel_left":0.0,"fuel_id":"","enabled":false},true)
func suspended(id: String) -> bool:
	return arena.home_site.stations.get(id,{}).get("maintenance",false)
func capacity() -> float:
	var result:=0.0
	for device in devices.values():
		if not suspended(device.id):result+=device.capacity
	return result
func daylight(time: float) -> bool: return fmod(time,86400)>=21600 and fmod(time,86400)<64800
func supply(time: float) -> float:
	var result: float=arena.training.watts() if arena.training!=null else 0.0
	for device in devices.values():
		if suspended(device.id):continue
		if device.type=="generator":
			if device.enabled and device.fuel_left>0.000001: result+=device.watts
			continue
		if device.type=="wind":
			if device.enabled and arena.weather.at(time).wind:result+=device.watts
			continue
		if device.type!="solar" or not device.enabled or not sunny or arena.weather.at(time).kind!="clear": continue
		var station: Dictionary=arena.home_site.stations[device.id]
		if arena.home_site.environment_at(station.position,station.floor,time).light_level>=2: result+=device.watts
	return result
func dispatch(time: float) -> float:
	return allocate(supply(time),daylight(time))
func overview(time: float) -> Dictionary:
	var served:=dispatch(time)
	var requested:=0.0; var waiting:=0; var disabled:=0
	var entries: Array=lamps.values(); entries.append_array(loads.values()); entries.append_array(workers.values())
	for entry in entries:
		if not entry.enabled or suspended(str(entry.get("station",entry.id))): disabled+=1; continue
		var lamp: bool=lamps.has(entry.id)
		if lamp and lamp_busy(entry.id):disabled+=1;continue
		var watts: float=float(entry.get("watts",100.0))
		requested+=watts
		if watts>0 and not entry.powered: waiting+=1
	var generation:=supply(time)
	var net:=generation-served
	var estimate:=-1.0
	if net< -0.000001 and charge>0: estimate=charge/-net*3600
	elif net>0.000001 and capacity()>charge: estimate=(capacity()-charge)/net*3600
	var change:=-1.0
	change=arena.weather.boundary(time,INF)-time
	for device in devices.values():
		if suspended(device.id):continue
		if device.type=="generator" and device.enabled and device.fuel_left>0.000001:
			var remaining: float=device.fuel_left/device.heat_per_hour*3600
			change=remaining if change<0 else minf(change,remaining)
	# Manual lamps do not change state at day/night boundaries; only solar does.
	var has_solar:=false
	for device in devices.values():
		if suspended(device.id):continue
		if device.type=="solar" and device.enabled: has_solar=true
	if has_solar:
		var hour:=fmod(time,86400)/3600
		var boundary:=floorf(time/86400)*86400+(21600 if hour<6 else 64800 if hour<18 else 108000)
		change=boundary-time if change<0 else minf(change,boundary-time)
	return {"change_seconds":change,"generation":generation,"served":served,"requested":requested,"unserved":maxf(0,requested-served),"waiting":waiting,"disabled":disabled,"net":net,"estimate_seconds":estimate}

func register_worker(id: String,standby_watts:=0.0) -> void:
	sequence+=1; workers[id]={"id":id,"type":"work","watts":standby_watts,"standby_watts":standby_watts,"capacity":0.0,"enabled":true,"priority":2,"sequence":sequence,"powered":false}
func register_load(id: String,watts: float,station_id: String="") -> void:
	sequence+=1; var key:="load_"+id
	loads[key]={"id":key,"station":id if station_id=="" else station_id,"type":"continuous","watts":watts,"capacity":0.0,"enabled":true,"priority":2,"sequence":sequence,"powered":false}
	dispatch(arena.world_time)
func powered(id: String) -> bool: return loads.has("load_"+id) and loads["load_"+id].powered
func can_work(id: String,watts: float) -> bool:
	if not workers.has(id): return false
	var worker: Dictionary=workers[id]; worker.watts=watts+float(worker.get("standby_watts",0)); dispatch(arena.world_time)
	var result: bool=worker.powered; worker.watts=float(worker.get("standby_watts",0)); dispatch(arena.world_time); return result
func work_clock(seconds: float,sleeping: bool,rate: float,working: bool,id: String,watts: float,clock: Callable) -> float:
	var worker: Dictionary=workers[id]; worker.watts=watts+float(worker.get("standby_watts",0))
	var demand:=dispatch(arena.world_time)
	if not worker.powered: worker.watts=float(worker.get("standby_watts",0)); dispatch(arena.world_time); return 0
	var start: float=arena.world_time; var hour:=fmod(start,86400)/3600
	var boundary:=floorf(start/86400)*86400+(21600 if hour<6 else 64800 if hour<18 else 108000)
	var allowed:=minf(seconds,boundary-start)
	allowed=arena.weather.boundary(start,start+allowed)-start
	for device in devices.values():
		if suspended(device.id):continue
		if device.type=="generator" and device.enabled and device.fuel_left>0.000001: allowed=minf(allowed,device.fuel_left/device.heat_per_hour*3600)
	var deficit:=demand-supply(start)
	if deficit>0 and charge>0.000001: allowed=minf(allowed,charge/deficit*3600)
	var actual: float=clock.call(allowed,sleeping,rate,working)
	worker.watts=float(worker.get("standby_watts",0)); dispatch(arena.world_time); return actual
func allocate(watts: float,is_day: bool) -> float:
	var ordered: Array=lamps.values()
	ordered.append_array(workers.values())
	ordered.append_array(loads.values())
	ordered.sort_custom(func(a,b): return a.priority>b.priority if a.priority!=b.priority else a.sequence<b.sequence)
	var used:=0.0
	for lamp in ordered:
		lamp.powered=false
		var continuous: bool=lamp.get("type","") in ["work","continuous"]; var requested: float=float(lamp.get("watts",100.0))
		if suspended(str(lamp.get("station",lamp.id))):continue
		if not lamp.enabled or (not continuous and lamp_busy(lamp.id)) or requested<=0: continue
		if charge>0.000001 or used+requested<=watts+0.000001: lamp.powered=true; used+=requested
	return used
func advance(start: float,finish: float,grow: Callable) -> void:
	var cursor:=start
	while cursor<finish-0.000001:
		var day:=floorf(cursor/86400)*86400; var hour:=fmod(cursor,86400)/3600
		var boundary:=day+(21600 if hour<6 else 64800 if hour<18 else 108000)
		var end:=minf(finish,boundary); var generation:=supply(cursor); var demand:=dispatch(cursor)
		end=arena.weather.boundary(cursor,end)
		for device in devices.values():
			if suspended(device.id):continue
			if device.type=="generator" and device.enabled and device.fuel_left>0.000001:
				end=minf(end,cursor+device.fuel_left/device.heat_per_hour*3600)
		if demand>generation and charge>0.000001: end=minf(end,cursor+charge/(demand-generation)*3600)
		# Grow only under this interval's actual power allocation, before changing the stored charge.
		grow.call(cursor,end)
		var incoming:=generation*(end-cursor)/3600; var outgoing:=demand*(end-cursor)/3600
		var next:=charge+incoming-outgoing
		spilled+=maxf(0,next-capacity()); charge=clampf(next,0,capacity()); produced+=incoming; consumed+=outgoing
		for device in devices.values():
			if suspended(device.id):continue
			if device.type=="generator" and device.enabled:
				var burned: float=minf(device.fuel_left,device.heat_per_hour*(end-cursor)/3600)
				device.fuel_left=maxf(0,device.fuel_left-burned);burned_heat+=burned
		cursor=end
	dispatch(finish)
func load_fuel(id: String,fuel: String="charcoal") -> bool:
	if suspended(id):return false
	if not arena.home_site.accessible(id) or not devices.has(id): return false
	var device: Dictionary=devices[id]
	if device.type!="generator" or device.fuel_left>0.000001: return false
	if not FUEL_HEAT.has(fuel):return false
	var plan=arena.construction.plan({"inputs":{fuel:1}})
	if not plan.missing.is_empty(): arena.message("缺少"+arena.Items.info(fuel).name); return false
	for line in plan.lines: arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	arena.sync_store(-1); device.fuel_id=fuel; device.fuel_left=FUEL_HEAT[fuel]; dispatch(arena.world_time); arena.ui.rebuild(); return true
func unload_fuel(id: String) -> bool:
	if suspended(id):return false
	if not arena.home_site.accessible(id) or not devices.has(id): return false
	var device: Dictionary=devices[id]
	if device.type!="generator" or not is_equal_approx(device.fuel_left,float(FUEL_HEAT.get(device.fuel_id,-1))): arena.message("只能取出完整未消耗的一份燃料"); return false
	if arena.bag.add(device.fuel_id,1)>0: arena.message("背包已满，燃料留在发电机"); return false
	device.fuel_left=0.0; device.fuel_id=""; dispatch(arena.world_time); arena.ui.rebuild(); return true
func start_lamp(id: String,kind: String="strong") -> bool:
	if suspended(id) or not arena.labor_allowed(true) or lamp_spec(kind).is_empty():return false
	var home=arena.home_site; var production=arena.homestead
	if home.stations.get(id,{}).get("build_spec",{}).get("mushroom_only",false):arena.message("菌床永久遮光，不能安装生长灯");return false
	if not home.accessible(id) or not home.stations[id].has("plants"):return false
	if lamps.has(id) and lamps[id].get("kind","strong")==kind:return false
	for job in production.jobs.values():
		if job.station==id:arena.message("先完成或取消此设施已有活动");return false
	if arena.health<=20 or arena.survival.energy<=0 or not arena.survival.can_accelerate():arena.message("身体状态不允许安装，请休息或补给");return false
	var spec: Dictionary=lamp_spec(kind);var change:=lamp_change(id,kind)
	var plan=arena.construction.plan(change)
	if not plan.missing.is_empty():arena.message("缺少："+"、".join(plan.missing));return false
	for line in plan.lines:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	arena.sync_store(-1)
	production.jobs[production.job_key(id,-1)]={"station":id,"slot":-1,"kind":"lamp","lamp_kind":kind,"lamp_returns":change.returns,"energy":float(spec.energy),"minutes":float(spec.minutes),"progress":0.0,"sources":plan.lines,"issue":""}
	dispatch(arena.world_time);arena.ui.back();arena.cancel_command();arena.message("在种植设施旁静止长按E安装；松手暂停");return true
func mount(id: String,kind: String="strong",returns: Dictionary={}) -> bool:
	if lamp_spec(kind).is_empty():return false
	var station: Dictionary=arena.home_site.stations[id];var spec: Dictionary=lamp_spec(kind)
	if not returns.is_empty() and not arena.drops.deliver(returns,station.position+Vector2(0,20),"home",station.floor,true):return false
	if lamps.has(id):
		for key in ["sprite","glow"]:
			if lamps[id].has(key):lamps[id][key].queue_free()
	sequence+=1;lamps[id]={"id":id,"kind":kind,"watts":float(spec.watts),"light_bonus":int(spec.light_bonus),"enabled":false,"priority":2,"sequence":sequence,"powered":false}
	var sprite:=Sprite2D.new();sprite.texture=load(spec.art);sprite.position=station.position+Vector2(18,-4);sprite.z_index=int(station.position.y)+1
	arena.home_site.Grounding.configure(sprite,spec.art,Vector2(24,28))
	arena.home_site.levels[station.floor].add_child(sprite);lamps[id].sprite=sprite
	var glow:=Node2D.new();glow.position=station.position+Vector2(18,-12);glow.z_index=int(station.position.y)
	glow.draw.connect(func():glow.draw_circle(Vector2.ZERO,16,Color(0.95,0.86,0.48,0.09));glow.draw_circle(Vector2.ZERO,10,Color(0.95,0.86,0.48,0.12)))
	arena.home_site.levels[station.floor].add_child(glow);lamps[id].glow=glow;dispatch(arena.world_time);return true
func toggle(id: String) -> void:
	if lamps.has(id) and lamp_busy(id):return
	var entry: Dictionary=lamps[id] if lamps.has(id) else workers[id] if workers.has(id) else loads[id] if loads.has(id) else devices.get(id,{})
	if not entry.is_empty() and entry.get("thermal",false) and arena.thermal.removing(entry.station,"pad"):return
	if entry.is_empty() or entry.get("type","")=="battery" or suspended(str(entry.get("station",entry.id))): return
	entry.enabled=not entry.enabled; dispatch(arena.world_time); arena.ui.rebuild()
func priority(id: String,value: int) -> void:
	var entry: Dictionary=lamps[id] if lamps.has(id) else workers[id] if workers.has(id) else loads.get(id,{})
	if entry.is_empty() or suspended(str(entry.get("station",entry.id))): return
	entry.priority=clampi(value,1,3); dispatch(arena.world_time); arena.ui.rebuild()
func open(id: String) -> void:
	if arena.phase!="home": return
	if id!="" and not arena.home_site.accessible(id): return
	selected=id; arena.stop_sleep(); arena.ui.page="power"; arena.ui.menu_open=true; dispatch(arena.world_time); arena.ui.rebuild()
func _process(_delta: float):
	for lamp in lamps.values():
		lamp.sprite.modulate=Color("fff1b2") if lamp.powered else Color("707d70")
		lamp.glow.visible=lamp.powered


func remove_station(id: String) -> void:
	if lamps.has(id):
		for key in ["sprite","glow"]:
			if lamps[id].has(key):lamps[id][key].queue_free()
		lamps.erase(id)
	workers.erase(id);devices.erase(id)
	for load_id in loads.keys():
		if loads[load_id].station==id:loads.erase(load_id)
	if arena.maintenance!=null:arena.maintenance.reconcile_charge()
	else:charge=minf(charge,capacity())
	dispatch(arena.world_time)
