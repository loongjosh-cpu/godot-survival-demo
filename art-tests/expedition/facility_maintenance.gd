extends Node2D
# One identity is retained across moves; refunds are committed only after ground preflight.
var arena
var jobs: Dictionary={}
var selected:=""
var selecting:=""
var preview:=Vector2.ZERO
var issue:=""
var preview_stamp:=""
func home():return arena.home_site
func _ready():process_mode=Node.PROCESS_MODE_ALWAYS
func eligible(id: String) -> bool:
	var station: Dictionary=home().stations.get(id,{})
	return not station.is_empty() and station.get("player_built",id.begins_with("build_")) and not station.get("build_site",false) and not station.get("destroyed",false) and station.has("build_spec")
func may_demolish(id: String) -> bool:
	if eligible(id) and home().stations[id].get("kind","")=="soundwall":return not arena.defending()
	return arena.home_durability.ledger.may_demolish(id)
func open(id: String="") -> void:
	if arena.phase!="home":return
	selected=id;selecting="";arena.stop_leisure();arena.stop_sleep();arena.cancel_command()
	arena.ui.page="facility_management";arena.ui.menu_open=true;arena.ui.rebuild()
func reject(text: String) -> bool:
	issue=text;arena.ui.notice(text);return false
func choose_move(id: String) -> void:
	if arena.logistics!=null and arena.logistics.busy(id):reject("无人机飞行中，不能搬移平台");return
	if not arena.labor_allowed():reject("袭击期间不能搬移或拆除");return
	if not eligible(id) or jobs.has(id):reject("此设施当前不可搬移");return
	if arena.hunting.occupied_large(id):reject("请先收取大型夹中的猎物");return
	selecting=id;selected=id;arena.ui.menu_open=false;arena.ui.rebuild()
	preview=arena.construction.snap_point(arena.get_global_mouse_position());queue_redraw()
func move_issue(id: String,point: Vector2,floor_index: int) -> String:
	if arena.logistics!=null and arena.logistics.busy(id):return "无人机飞行中，不能搬移平台"
	if not home().levels.has(floor_index):return "目标楼层不存在"
	if not eligible(id):return "此设施不可搬移"
	if arena.hunting.occupied_large(id):return "请先收取大型夹中的猎物"
	var station: Dictionary=home().stations[id]
	if station.floor==floor_index and station.foot.position==point:return "目标与原位置相同"
	return arena.construction.placement_issue(station.build_spec,point,id,floor_index)
func confirm_move(id: String,point: Vector2,floor_index: int) -> void:
	point=arena.construction.snap_point(point)
	var reason:=move_issue(id,point,floor_index)
	if reason!="":reject(reason);return
	arena.ui.ask("搬移：10游戏分钟，精力0。\n期间暂停此设施；回原设施旁长按E，松手暂停。",func():begin(id,"move",point,floor_index),"搬移")
func confirm_demolish(id: String) -> void:
	if arena.logistics!=null and arena.logistics.busy(id):reject("无人机飞行中，不能拆除平台");return
	if not eligible(id):reject("此设施不可拆除");return
	if arena.hunting.occupied_large(id):reject("请先收取大型夹中的猎物");return
	var text:="拆除：10游戏分钟，精力0。\n返还50%建材（向下取整），内部物品落地。\n"
	var station: Dictionary=home().stations[id]
	if station.has("plants"):
		for plant in station.plants:
			if not plant.crop.is_empty() and not plant.mature():text+="未成熟作物将损失。";break
	arena.ui.ask(text+"\n确认后回设施旁长按E。",func():begin(id,"demolish"),"拆除")
func begin(id: String,kind: String,point:=Vector2.ZERO,floor_index:=0) -> bool:
	if arena.phase!="home":return reject("请回家园管理设施")
	if not arena.labor_allowed():return reject("袭击期间不能搬移或拆除")
	if not eligible(id) or jobs.has(id):return reject("此设施已有任务或不可操作")
	if arena.logistics!=null and arena.logistics.busy(id):return reject("无人机飞行中，不能搬移或拆除平台")
	if arena.hunting.occupied_large(id):return reject("请先收取大型夹中的猎物")
	if arena.health<=20 or not arena.survival.can_accelerate():return reject("请先治疗或补充食物饮水")
	if kind not in ["move","demolish"]:return false
	if kind=="move":
		point=arena.construction.snap_point(point)
		var reason:=move_issue(id,point,floor_index)
		if reason!="":return reject(reason)
	if kind=="demolish" and not may_demolish(id):return reject("不能拆除固定设施或最后一件内部设施")
	var reserve:=0.0
	if arena.power.devices.has(id) and arena.power.devices[id].type=="battery":
		var total: float=arena.power.capacity()
		if total>0:reserve=arena.power.charge*float(arena.power.devices[id].capacity)/total
		arena.power.charge=maxf(0,arena.power.charge-reserve)
	jobs[id]={"kind":kind,"progress":0.0,"point":point,"floor":floor_index,"reserve":reserve,"issue":""}
	home().stations[id].maintenance=true
	arena.power.dispatch(arena.world_time);selected=id;selecting=""
	arena.stop_leisure();arena.stop_sleep();arena.cancel_command();arena.ui.menu_open=false;arena.ui.rebuild()
	return true
func release(id: String) -> void:
	if not jobs.has(id):return
	var reserve: float=jobs[id].reserve
	jobs.erase(id)
	if home().stations.has(id):home().stations[id].maintenance=false
	arena.power.charge+=reserve
	arena.power.spilled+=maxf(0,arena.power.charge-arena.power.capacity())
	arena.power.charge=minf(arena.power.charge,arena.power.capacity())
	arena.power.dispatch(arena.world_time)
func reconcile_charge() -> void:
	# A removed box must use remaining physical capacity, including boxes temporarily isolated.
	var excess: float=maxf(0,arena.power.charge-arena.power.capacity())
	var room: Dictionary={};var total_room:=0.0
	for id in jobs:
		if arena.power.devices.has(id) and arena.power.devices[id].type=="battery":
			room[id]=maxf(0,float(arena.power.devices[id].capacity)-float(jobs[id].reserve));total_room+=room[id]
	var retained: float=minf(excess,total_room)
	if retained>0:
		for id in room:jobs[id].reserve+=retained*float(room[id])/total_room
		arena.power.charge-=retained
	arena.power.spilled+=maxf(0,arena.power.charge-arena.power.capacity())
	arena.power.charge=minf(arena.power.charge,arena.power.capacity())
func cancel(id: String) -> void:
	release(id);queue_redraw()
	if arena.ui.menu_open:arena.ui.rebuild()
func advance(delta: float) -> float:
	if arena.phase!="home" or get_tree().paused or arena.ui.menu_open or arena.ui.has_open_workbench() or arena.sleeping or arena.player.velocity.length()>0.1 or not Input.is_physical_key_pressed(KEY_E):return 0
	var id: String=home().nearest()
	return progress(id,delta) if jobs.has(id) else 0.0
func progress(id: String,delta: float) -> float:
	if not jobs.has(id) or not arena.labor_allowed() or get_tree().paused or arena.phase!="home" or not home().accessible(id) or arena.health<=20 or not arena.survival.can_accelerate():return 0
	var job: Dictionary=jobs[id];var before: float=job.progress
	var actual: float=arena.advance_calendar(minf(maxf(0,delta)*120,(1-before)*600),false,0,true)
	if not jobs.has(id):return actual
	job.progress=before+actual/600
	if job.progress>=0.999999:finish(id)
	queue_redraw();return actual
func refund_records(id: String) -> Array:
	var station: Dictionary=home().stations[id]
	var result: Array=arena.home_durability.payload(id)
	for item in station.build_spec.inputs:
		var count:=floori(float(station.build_spec.inputs[item])*0.5)
		if count>0:result.append({"id":item,"quantity":count,"expires_at":-1.0})
	if arena.power.lamps.has(id):
		var lamp_spec: Dictionary=arena.power.lamp_spec(str(arena.power.lamps[id].get("kind","strong")))
		for item in lamp_spec.inputs:
			var count:=floori(float(lamp_spec.inputs[item])*0.5)
			if count>0:result.append({"id":item,"quantity":count,"expires_at":-1.0})
	if station.has("thermal"):
		for part in station.thermal.parts:
			for item in arena.thermal.refund(part):result.append({"id":item,"quantity":arena.thermal.refund(part)[item],"expires_at":-1.0})
	if station.has("plants"):
		for plant in station.plants:
			if plant.mature():
				var outputs: Dictionary=arena.homestead.harvest_outputs(plant)
				for item in outputs:result.append({"id":item,"quantity":outputs[item],"expires_at":-1.0})
	for panel in arena.homestead.all_panels():
		if panel.station_id==id and panel.get("fuel_left")!=null and is_equal_approx(float(panel.fuel_left),panel.fuel_capacity()) and panel.fuel_id!="":result.append({"id":panel.fuel_id,"quantity":1,"expires_at":-1.0})
	if arena.power.devices.has(id):
		var device: Dictionary=arena.power.devices[id]
		if device.type=="generator" and is_equal_approx(float(device.fuel_left),float(arena.power.FUEL_HEAT.get(device.fuel_id,-1))) and device.fuel_id!="":result.append({"id":device.fuel_id,"quantity":1,"expires_at":-1.0})
	if arena.fire_defense.states.has(id):
		var state: Dictionary=arena.fire_defense.states[id]
		if state.fuel_id!="" and is_equal_approx(state.fuel_left,float(arena.fire_defense.RULES.data.fuel_heat.get(state.fuel_id,-1))):result.append({"id":state.fuel_id,"quantity":1,"expires_at":-1.0})
	return result
func finish_reject(job: Dictionary,text: String) -> bool:
	if str(job.get("issue",""))!=text:job.issue=text;arena.ui.notice(text)
	return false
func finish(id: String) -> bool:
	if arena.phase!="home" or not jobs.has(id) or not eligible(id) or not arena.labor_allowed():return false
	if float(jobs[id].progress)<0.999999:return false
	var job: Dictionary=jobs[id];var station: Dictionary=home().stations[id]
	if job.kind=="move":
		var reason:=move_issue(id,job.point,job.floor)
		if reason!="":return finish_reject(job,reason)
		move_station(id,job.point,job.floor);release(id)
	else:
		if not may_demolish(id):return finish_reject(job,"不能拆除最后一件内部设施")
		var records:=refund_records(id);var old: bool=station.get("no_collision",false);station.no_collision=true
		var location: Vector2=arena.drops.safe_position(station.foot.get_center(),"home",station.floor)
		station.no_collision=old
		if not records.is_empty() and not location.is_finite():return finish_reject(job,"附近无安全落点，请清理后继续")
		# Same preflight geometry is used by commit. No backpack mutation or partial refund.
		station.no_collision=true
		for item in records:
			var dropped: Array=arena.drops.spawn(item.id,item.quantity,location,"home",station.floor,float(item.get("expires_at",-1)),"demolished_facility",item)
			assert(not dropped.is_empty())
		release(id);remove_station(id)
	home().refresh();arena.ui.rebuild();queue_redraw();return true
func move_station(id: String,point: Vector2,floor_index: int) -> void:
	var station: Dictionary=home().stations[id];var rect: Rect2=arena.construction.bounds(station.build_spec,point)
	var position:=Vector2(rect.get_center().x,rect.end.y);var offset: Vector2=position-station.position
	var parent: Node=home().levels[floor_index]
	for key in ["sprite","label","preview"]:
		if station.has(key) and is_instance_valid(station[key]):
			var node=station[key]
			if node.get_parent()!=parent:node.reparent(parent)
			node.position+=offset
			if key!="label":node.z_index+=int(offset.y)
	if station.has("body"):
		var body=station.body
		if body.get_parent()!=parent:body.reparent(parent)
		body.position=rect.get_center();body.set_meta("floor",floor_index)
	if arena.power.lamps.has(id):
		for key in ["sprite","glow"]:
			var node=arena.power.lamps[id][key]
			if node.get_parent()!=parent:node.reparent(parent)
			node.position+=offset;node.z_index+=int(offset.y)
	station.position=position;station.foot=rect;station.floor=floor_index
func remove_station(id: String) -> void:
	if arena.logistics!=null:arena.logistics.platforms.erase(id)
	if arena.hunting!=null:arena.hunting.traps.erase(id)
	if arena.armor_work!=null:arena.armor_work.jobs.erase(id)
	var station: Dictionary=home().stations[id]
	if arena.repairs!=null:arena.repairs.jobs.erase(id)
	for key in arena.homestead.jobs.keys():
		if arena.homestead.jobs[key].station==id:arena.homestead.jobs.erase(key)
	for collection in [arena.homestead.kitchens,arena.homestead.facilities]:
		if collection.has(id):
			var panel=collection[id];collection.erase(id)
			panel.order.cancel();panel.left.entries.clear()
			panel.active=false;panel.set_process(false);panel.set_physics_process(false);panel.frame.hide();panel.meter.hide();panel.status.hide();panel.queue_free()
	if station.has("grid"):station.grid.entries.clear()
	if station.has("plants"):
		for plant in station.plants:plant.clear()
	if station.has("preview"):station.preview.queue_free()
	arena.power.remove_station(id)
	if arena.raids!=null:arena.raids.turrets.erase(id)
	arena.home_durability.ledger.assets.erase(id)
	arena.construction.remove_station(id)
func handle_input(event: InputEvent) -> bool:
	if selecting=="" or arena.phase!="home" or arena.ui.menu_open:return false
	if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:selecting="";queue_redraw();return true
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:selecting="";queue_redraw();return true
		if event.button_index==MOUSE_BUTTON_LEFT:
			preview=arena.construction.snap_point(get_global_mouse_position());confirm_move(selecting,preview,home().level);return true
	return false
func _process(_delta: float) -> void:
	if selecting!="" and home().stations.has(selecting):
		preview=arena.construction.snap_point(get_global_mouse_position())
		var stamp:=str([selecting,preview,home().level,Vector2i(arena.player.position/24),home().stations.size()])
		if stamp!=preview_stamp:preview_stamp=stamp;issue=move_issue(selecting,preview,home().level)
	queue_redraw()
func _draw():
	if arena.phase!="home" or arena.ui.menu_open:return
	if selecting!="" and home().stations.has(selecting):
		var spec: Dictionary=home().stations[selecting].build_spec;var rect: Rect2=arena.construction.bounds(spec,preview)
		var maximum: Vector2=home().Grounding.limit(spec.art,Vector2(maxf(rect.size.x,32),maxf(rect.size.y,32)+24))
		draw_texture_rect(home().Grounding.texture(spec.art),home().Grounding.placement_rect(spec.art,Vector2(rect.get_center().x,rect.end.y),maximum),false,Color(1,1,1,0.45))
		draw_rect(rect,Color(0.3,0.8,0.4,0.35) if issue=="" else Color(0.9,0.3,0.2,0.35))
	for id in jobs:
		if not home().stations.has(id) or home().stations[id].floor!=home().level:continue
		var point: Vector2=home().stations[id].position+Vector2(-24,18)
		draw_rect(Rect2(point,Vector2(48,4)),Color("26352b"));draw_rect(Rect2(point,Vector2(48*jobs[id].progress,4)),Color("b5c885"))
