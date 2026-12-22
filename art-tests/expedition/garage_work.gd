extends "res://expedition/gate_work.gd"
const GARAGE=preload("res://expedition/data/garage.json")
var unlocked:=false
var vehicles: Dictionary={}
var selected:="walk"
var selection:="repair"
var target_car:="gas_car"
var trip_vehicle:="walk"
var cargo_car:=""
var trunks: Dictionary={}
const FUELS={"alcohol":30.0,"diesel":40.0,"gasoline":60.0}
func station() -> Dictionary:return arena.home_site.stations.garage
func spec_for(id: String) -> Dictionary:
	for spec in GARAGE.data:
		if spec.id==id:return spec
	return {}
func operational() -> bool:return unlocked and not station().get("destroyed",false)
func nearby() -> bool:
	if arena.phase!="home" or arena.home_site.level!=0:return false
	var rect: Rect2=station().foot
	return arena.player.position.distance_to(arena.player.position.clamp(rect.position,rect.end))<=arena.home_site.RANGE and arena.clear_line(arena.player.position,arena.home_site.approach("garage",arena.player.position))
func _ready():
	station().build_spec=spec_for("repair").duplicate(true);station().build_spec.merge({"art":"res://expedition/art/home/garage-repaired-v1.png","kind":"garage","footprint":[4,4]},true)
	arena.home_durability.sync()
func open():
	if arena.phase!="home":return
	arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.ui.page="garage";arena.ui.menu_open=true;arena.ui.rebuild()
func issue_for(id: String,car: String="") -> String:
	if not arena.labor_allowed():return "袭击期间不能作业"
	if not nearby():return "请靠近车库"
	if not job.is_empty():return "先完成或取消当前作业"
	if arena.repairs.jobs.has("garage"):return "先完成或取消维修包作业"
	var spec:=spec_for(id)
	if spec.is_empty():return "未知作业"
	if id=="repair":
		if operational():return "车库已可使用，耐久维修请用维修包"
	else:
		if not operational():return "请先修复车库"
		if spec.has("factor") and vehicles.has(id):return "已拥有该载具"
		if not spec.has("factor"):
			if car not in ["gas_car","electric_car"] or not vehicles.has(car):return "先选择已拥有的小汽车"
			var kind: String="trunk" if id.begins_with("trunk") else "economy" if id.begins_with("economy") else "trailer"
			var level: int=2 if id.ends_with("2") else 1
			if int(vehicles[car].get(kind,0))!=level-1:return "请按顺序改装，不能重复升级"
		if spec.work_wh>0 and (not arena.power.workers.has("garage") or not arena.power.workers.garage.enabled):return "请启用车库供电"
	var missing: Array=arena.construction.plan(spec).missing
	if not missing.is_empty():return "缺少："+"、".join(missing)
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():return "请先休息、治疗或补给"
	return ""
func begin_recipe(id: String,car: String="") -> bool:
	var reason:=issue_for(id,car)
	if reason!="":arena.message(reason);return false
	var spec:=spec_for(id);var plan: Dictionary=arena.construction.plan(spec)
	for line in plan.lines:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	job={"spec":spec.duplicate(true),"sources":plan.lines,"progress":0.0,"car":car};arena.sync_store(-1);arena.ui.back();arena.cancel_command();return true
func advance(dt: float) -> float:
	if job.is_empty() or arena.phase!="home" or arena.ui.menu_open or arena.ui.has_open_workbench() or get_tree().paused or arena.sleeping or arena.player.velocity.length()>.1 or not Input.is_physical_key_pressed(KEY_E) or not nearby():return 0
	return advance_job(dt)
func advance_job(dt: float) -> float:
	if job.is_empty() or not nearby() or get_tree().paused or not arena.labor_allowed() or arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():return 0
	var spec: Dictionary=job.spec;var duration:=minf(float(spec.minutes)/2,15);var rate:=float(spec.energy)/(float(spec.minutes)/60)
	var seconds:=minf(maxf(dt,0),(1-float(job.progress))*duration)/duration*float(spec.minutes)*60
	if arena.survival.food_left>0:seconds=minf(seconds,arena.survival.food_left)
	seconds=minf(seconds,arena.survival.energy/(rate*arena.survival.energy_cost_scale())*3600)
	var actual: float=arena.power.work_clock(seconds,false,rate,true,"garage",float(spec.work_wh)/(float(spec.minutes)/60),arena.advance_calendar) if spec.work_wh>0 else arena.advance_calendar(seconds,false,rate,true)
	if job.is_empty():return actual
	job.progress+=actual/(float(spec.minutes)*60)
	if job.progress>=.999999:finish()
	queue_redraw();return actual
func finish():
	var spec: Dictionary=job.spec;var id: String=spec.id
	if id=="repair":
		unlocked=true;station().destroyed=false;station().enabled=true;station().no_collision=false
		var asset: Dictionary=arena.home_durability.ledger.assets.garage;asset.health=300;station().health=300;station().sprite.show();station().label.show();station().name="车库";station().label.text="车库";station().sprite.texture=load("res://expedition/art/home/garage-repaired-v1.png")
		for body in arena.home_site.bodies:
			if int(body.get_meta("floor"))==0 and body.position==station().foot.get_center():body.set_meta("destroyed",false)
		arena.power.register_worker("garage",20)
	elif spec.has("factor"):vehicles[id]={"trunk":0,"economy":0,"trailer":0}
	else:
		var kind: String="trunk" if id.begins_with("trunk") else "economy" if id.begins_with("economy") else "trailer"
		vehicles[job.car][kind]=2 if id.ends_with("2") else 1
	job.clear();arena.home_site.refresh();arena.power.dispatch(arena.world_time)
func choose(id: String):
	if id!="walk" and not vehicles.has(id):return
	selected=id;arena.ui.rebuild()
func factor() -> float:return 1.0 if selected=="walk" else float(spec_for(selected).factor)
func energy_fee() -> float:
	if selected not in ["motorcycle","gas_car","electric_car"]:return 0
	var rate: float=5.0 if selected=="motorcycle" else 7.5 if selected=="gas_car" else 250.0
	return rate*(arena.TRAVEL/3600.0)*(1.0-.15*int(vehicles[selected].get("economy",0)))
func departure_issue() -> String:
	if selected=="walk":return ""
	if not vehicles.has(selected):return "所选载具当前不可用"
	if selected=="electric_car" and arena.power.charge+.000001<energy_fee():return "家园蓄电不足，未扣费"
	if selected in ["motorcycle","gas_car"] and float(vehicles[selected].get("fuel_left",0))+.000001<energy_fee():return "车辆燃料不足，请到车库装料；未扣费"
	return ""
func commit_departure() -> bool:
	if departure_issue()!="":return false
	var fee:=energy_fee()
	if selected=="electric_car":
		arena.power.charge=maxf(0,arena.power.charge-fee);arena.power.consumed+=fee
	elif selected in ["motorcycle","gas_car"]:
		vehicles[selected].fuel_left=maxf(0,float(vehicles[selected].get("fuel_left",0))-fee)
		if vehicles[selected].fuel_left<.000001:vehicles[selected].fuel_id=""
	trip_vehicle=selected
	return true
func fuel_issue(car: String,fuel: String) -> String:
	if arena.phase!="home" or not nearby():return "请靠近家园车库装料"
	if car not in ["motorcycle","gas_car"] or not vehicles.has(car) or not FUELS.has(fuel):return "不适用的车辆或燃料"
	if float(vehicles[car].get("fuel_left",0))>.000001 and vehicles[car].get("fuel_id","")!=fuel:return "先耗尽原燃料才能换种"
	return ""
func load_fuel(car: String,fuel: String) -> bool:
	var reason:=fuel_issue(car,fuel)
	if reason!="":arena.message(reason);return false
	var plan: Dictionary=arena.construction.plan({"inputs":{fuel:1}})
	if not plan.missing.is_empty():arena.message("缺少"+arena.Items.info(fuel).name);return false
	for line in plan.lines:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	arena.sync_store(-1);vehicles[car].fuel_id=fuel;vehicles[car].fuel_left=float(vehicles[car].get("fuel_left",0))+FUELS[fuel];arena.ui.rebuild();return true
func unload_fuel(car: String) -> bool:
	if arena.phase!="home" or not nearby() or not vehicles.has(car):return false
	var fuel: String=vehicles[car].get("fuel_id","")
	if not FUELS.has(fuel) or float(vehicles[car].get("fuel_left",0))+.000001<FUELS[fuel]:arena.message("没有完整未耗用的燃料可卸回");return false
	if arena.bag.add(fuel,1)>0:arena.message("背包已满，燃料保留在车辆");return false
	vehicles[car].fuel_left=maxf(0,float(vehicles[car].fuel_left)-FUELS[fuel])
	if vehicles[car].fuel_left<.000001:vehicles[car].fuel_id=""
	arena.ui.rebuild();return true
func trunk(car: String):
	if car not in ["gas_car","electric_car"] or not vehicles.has(car):return null
	var level: int=int(vehicles[car].get("trunk",0))
	if not trunks.has(car):trunks[car]=arena.Bag.new(4,4)
	trunks[car].columns=5 if level==2 else 4;trunks[car].rows=4 if level==0 else 5
	return trunks[car]
func cargo_accessible(car: String) -> bool:
	if car not in ["gas_car","electric_car"] or not vehicles.has(car):return false
	if arena.phase=="home":return nearby()
	if arena.phase!="field" or trip_vehicle!=car:return false
	for point in arena.exits:
		if arena.player.position.distance_to(point)<=26 and arena.clear_line(arena.player.position,point):return true
	return false
func open_cargo(car: String):
	if not cargo_accessible(car):arena.message("请靠近家园车库或本次出行的撤离点");return
	cargo_car=car;arena.cancel_command();arena.ui.clear_selection();arena.ui.loot_container=-1;arena.ui.page="trunk";arena.ui.menu_open=true;arena.ui.rebuild()
func open_vehicles():
	if arena.phase!="home" or not nearby():arena.message("请靠近家园车库管理车辆");return
	arena.ui.clear_selection();arena.ui.page="vehicles";arena.ui.menu_open=true;arena.ui.rebuild()
func expire_cargo(now: float):
	for grid in trunks.values():grid.expire(now)
func records() -> Array:
	var result: Array=[]
	if not job.is_empty():
		for line in job.sources:result.append({"id":line.id,"quantity":line.quantity,"expires_at":-1.0})
	return result
func destroyed():
	job.clear();unlocked=false
func handle_input(event: InputEvent) -> bool:
	if arena.defending() or arena.phase!="home" or arena.ui.menu_open or not (event is InputEventKey) or not event.pressed or event.echo or event.physical_keycode!=KEY_E or not nearby():return false
	if not job.is_empty():return true
	if station().get("destroyed",false):open();return true
	return false
func _draw():
	if job.is_empty() or arena.phase!="home" or arena.home_site.level!=0:return
	var point: Vector2=station().position+Vector2(-24,12)
	draw_rect(Rect2(point,Vector2(48,4)),Color("172520"));draw_rect(Rect2(point,Vector2(48*job.progress,4)),Color("c2bb77"))
