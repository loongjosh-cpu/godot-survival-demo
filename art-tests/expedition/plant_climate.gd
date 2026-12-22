extends Node2D
const SPECS=preload("res://expedition/data/plant_climate.json")
const STEP:=21600.0
var arena
var selected:=""
func state(station: Dictionary,time: float) -> Dictionary:
	if not station.has("thermal"):
		var env: Dictionary=arena.home_site.environment_at(station.position,station.floor,time)
		station.thermal={"parts":{},"covered":true,"shaded":false,"setpoint":22.0,"passive":float(env.temperature)+radiation(env,time),"index":floori(time/STEP)}
	return station.thermal
func integrated(station: Dictionary) -> bool:return station.get("build_spec",{}).has("continuous_watts") and station.has("plants")
func pad_id(id: String) -> String:return "thermal_"+id
func key(id: String) -> String:return arena.homestead.job_key(id,-2)
func job_for(id: String) -> Dictionary:return arena.homestead.jobs.get(key(id),{})
func removing(id: String,kind: String) -> bool:
	var job:=job_for(id)
	return job.get("kind","")=="thermal_remove" and job.part==kind
func covered(station: Dictionary) -> bool:
	var s:=state(station,arena.world_time)
	return integrated(station) or (s.parts.has("cover") and s.covered and not removing(station.id,"cover"))
func shaded(station: Dictionary) -> bool:
	var s:=state(station,arena.world_time)
	return s.parts.has("shade") and s.shaded and not removing(station.id,"shade")
func radiation(env: Dictionary,time: float) -> float:
	return 3.0 if not env.indoor and arena.weather.at(time).kind=="clear" and fmod(time,86400)>=21600 and fmod(time,86400)<64800 else 0.0
func sync_station(station: Dictionary,time: float):
	var s:=state(station,time);var index:=floori(time/STEP)
	for i in range(int(s.index)+1,index+1):
		var t: float=i*STEP;var env: Dictionary=arena.home_site.environment_at(station.position,station.floor,t)
		if station.get("maintenance",false):s.index=i;continue
		var r:=0.0 if shaded(station) else radiation(env,t)
		if covered(station):
			var bonus:=0.0
			if not env.indoor and not shaded(station) and fmod(t,86400)>=21600 and fmod(t,86400)<64800:
				bonus=3.0 if arena.weather.at(t).kind=="clear" else 1.0 if arena.weather.at(t).kind=="cloudy" else 0.0
			s.passive+=(float(env.temperature)+r+bonus-float(s.passive))*.5
		else:s.passive=float(env.temperature)+r
		s.index=i
func advance_to(time: float):
	for station in arena.home_site.stations.values():
		if station.has("plants") and not station.get("destroyed",false):sync_station(station,time)
func climate(station: Dictionary,time: float,env: Dictionary) -> Dictionary:
	var s:=state(station,time);var result:=env.duplicate(true)
	var natural: float=float(s.passive) if covered(station) and not station.get("maintenance",false) else float(env.temperature)+(0.0 if shaded(station) else radiation(env,time))
	result.scene_temperature=float(env.temperature);result.temperature=natural;result.growth_multiplier=1.0
	if shaded(station):result.light_level=maxi(0,int(result.light_level)-1)
	var enabled:=false;var boost:=8.0
	if integrated(station):
		enabled=arena.power.powered(station.id)
		boost=12.0 if int(station.build_spec.slots)==6 else 8.0
		if enabled:result.growth_multiplier=float(station.build_spec.get("growth_multiplier",1.2))
	elif s.parts.has("pad") and not removing(station.id,"pad"):enabled=arena.power.powered(pad_id(station.id))
	if enabled:result.temperature=maxf(natural,minf(float(s.setpoint),natural+boost))
	result.heating=enabled;result.setpoint=float(s.setpoint);result.natural_temperature=natural
	return result
func allowed(station: Dictionary,part: String) -> bool:
	return part in ["cover","pad"] and not integrated(station) or part=="shade" and not station.build_spec.get("mushroom_only",false)
func issue(id: String,part: String,remove: bool=false) -> String:
	if arena.phase!="home" or not arena.home_site.stations.has(id) or not arena.home_site.accessible(id):return "请靠近种植设施"
	var station: Dictionary=arena.home_site.stations[id]
	if not station.has("plants") or station.get("maintenance",false) or station.get("destroyed",false):return "设施当前不可操作"
	if not arena.labor_allowed():return "袭击期间不能安装或拆卸"
	if not allowed(station,part):return "该设施不支持此附属"
	for job in arena.homestead.jobs.values():
		if job.station==id:return "先完成或取消已有活动"
	var s:=state(station,arena.world_time)
	if s.parts.has(part)!=remove:return "尚未安装" if remove else "已安装，不能重复叠加"
	if arena.health<=20 or not arena.survival.can_accelerate() or (not remove and arena.survival.energy<=0):return "请先休息、治疗或补给"
	if not remove:
		var plan: Dictionary=arena.construction.plan(SPECS.data[part])
		if not plan.missing.is_empty():return "缺少："+"、".join(plan.missing)
	return ""
func start(id: String,part: String,remove: bool=false) -> bool:
	var reason:=issue(id,part,remove)
	if reason!="":arena.message(reason);return false
	var spec: Dictionary=SPECS.data[part];var lines: Array=[]
	if not remove:
		var plan: Dictionary=arena.construction.plan(spec);lines=plan.lines
		for line in lines:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
		arena.sync_store(-1)
	var job: Dictionary={"station":id,"slot":-2,"kind":"thermal_remove" if remove else "thermal_install","part":part,"energy":0 if remove else spec.energy,"minutes":10 if remove else spec.minutes,"progress":0.0,"sources":lines,"issue":""}
	if remove and part=="pad":
		var load_key:="load_"+pad_id(id);job.was_enabled=arena.power.loads[load_key].enabled;arena.power.loads[load_key].enabled=false
	arena.homestead.jobs[key(id)]=job;arena.power.dispatch(arena.world_time);arena.ui.back();arena.cancel_command();arena.message("靠近种植设施静止长按E，松手暂停");return true
func ask_remove(id: String,part: String):
	arena.ui.ask("拆卸耗10游戏分钟，精力0；返还50%安装材料（向下取整）。",start.bind(id,part,true),"拆卸附属")
func refund(part: String) -> Dictionary:
	var result: Dictionary={}
	for item in SPECS.data[part].inputs:
		var quantity:=floori(float(SPECS.data[part].inputs[item])*.5)
		if quantity>0:result[item]=quantity
	return result
func finish_job(job_key: String) -> bool:
	var job: Dictionary=arena.homestead.jobs[job_key];var station: Dictionary=arena.home_site.stations[job.station];var s:=state(station,arena.world_time)
	if job.kind=="thermal_remove":
		if not arena.drops.deliver(refund(job.part),station.position+Vector2(0,20),"home",station.floor,true):job.issue="附近无安全退料位置，请清理后继续";return false
		s.parts.erase(job.part)
		if job.part=="pad":arena.power.loads.erase("load_"+pad_id(station.id))
		if job.part=="cover":reset_passive(station)
	else:
		s.parts[job.part]=true
		if job.part=="cover":s.covered=true;reset_passive(station)
		if job.part=="shade":s.shaded=false
		if job.part=="pad":
			arena.power.register_load(pad_id(station.id),50,station.id)
			arena.power.loads["load_"+pad_id(station.id)].enabled=false
			arena.power.loads["load_"+pad_id(station.id)].thermal=true
	arena.homestead.jobs.erase(job_key);arena.power.dispatch(arena.world_time);arena.message("附属作业完成");return true
func cancel(job: Dictionary):
	if job.get("kind","")=="thermal_remove" and job.part=="pad":arena.power.loads["load_"+pad_id(job.station)].enabled=job.was_enabled
func reset_passive(station: Dictionary):
	var env: Dictionary=arena.home_site.environment_at(station.position,station.floor,arena.world_time)
	station.thermal.passive=float(env.temperature)+(0.0 if shaded(station) else radiation(env,arena.world_time));station.thermal.index=floori(arena.world_time/STEP)
func editable(id: String) -> bool:
	return arena.phase=="home" and arena.home_site.accessible(id) and not arena.home_site.stations[id].get("maintenance",false) and job_for(id).is_empty()
func toggle(id: String,part: String):
	if not editable(id):return
	var station: Dictionary=arena.home_site.stations[id];var s:=state(station,arena.world_time)
	if not s.parts.has(part):return
	if part=="cover":
		s.covered=not s.covered;reset_passive(station)
	elif part=="shade":s.shaded=not s.shaded
	elif part=="pad":arena.power.toggle("load_"+pad_id(id))
	arena.ui.rebuild()
func set_temperature(id: String,value: float):
	if not editable(id):return
	state(arena.home_site.stations[id],arena.world_time).setpoint=clampf(roundf(value),16,28);arena.ui.rebuild()
func open(id: String):
	if arena.phase!="home" or not arena.home_site.accessible(id):return
	selected=id;arena.stop_sleep();arena.cancel_command();arena.ui.page="plant_climate";arena.ui.menu_open=true;arena.ui.rebuild()
func _process(_dt: float):queue_redraw()
func _draw():
	if arena.phase!="home" or arena.ui.menu_open:return
	for station in arena.home_site.stations.values():
		if not station.has("thermal") or station.get("destroyed",false) or station.floor!=arena.home_site.level:continue
		var s: Dictionary=station.thermal;var point: Vector2=station.position+Vector2(-15,-35)
		if s.parts.has("cover") and s.covered:
			draw_arc(point+Vector2(0,5),18,PI,TAU,20,Color(.65,.9,.9,.7),1.5);draw_line(point+Vector2(-18,5),point+Vector2(18,5),Color(.65,.9,.9,.7),1)
		if s.parts.has("shade") and s.shaded:
			for row in range(4):draw_line(point+Vector2(-20,-16+row*3),point+Vector2(20,-16+row*3),Color(.35,.42,.25,.85),2)
		if s.parts.has("pad"):draw_line(point+Vector2(-15,9),point+Vector2(15,9),Color("df9663") if arena.power.powered(pad_id(station.id)) else Color("6f6754"),3)
