extends Node
# World adapter for approved facility destruction. Raid controller supplies actual hits.
const State=preload("res://systems/home_defense_state.gd")
var arena
var ledger=State.new()
var issue:=""
var battle_start: Dictionary={}
var last_report: Dictionary={}
var terminal_health:=-1.0
func report_snapshot() -> Dictionary:
	var facilities: Dictionary={}
	for id in ledger.assets:
		if not arena.home_site.stations.has(id):continue
		var asset: Dictionary=ledger.assets[id]
		facilities[id]={"name":arena.home_site.stations[id].name,"health":asset.health,"maximum":asset.maximum}
	return {"facilities":facilities,"health":arena.health,"sanity":arena.survival.sanity,"medical":arena.medical.statuses(arena.world_time).duplicate(true),"consumed":arena.power.consumed,"produced":arena.power.produced,"fuel_heat":arena.power.burned_heat,"charge":arena.power.charge,"time":arena.world_time}
func _ready():sync()
func category(id: String,station: Dictionary) -> String:
	if station.get("build_site",false) or station.get("refund",false) or station.has("to") or id in ["gate","merchant"]:return ""
	if id=="bed":return "living"
	if id=="garage":return "garage"
	if id=="workbench":return "production"
	if station.get("kind","") in ["rain_collector","weather_station","workbench","network_station","drone_platform"]:return "production"
	if id=="storage" or station.has("grid"):return "storage"
	var kind: String=station.get("kind",station.get("build_spec",{}).get("kind",""))
	if kind in ["bed","sofa"]:return "living"
	if kind in ["flamer","turret","railgun","sandbag","barbed_wire"]:return kind
	if kind=="planter":return "planting"
	if kind in ["kitchen","electric_kitchen","well","furnace","sewing","mill","power","treadmill","medical","distiller","brewer","composter","drying","pickling","hunting_trap","butcher"]:return "production"
	return ""
func sync():
	for id in arena.home_site.stations:
		var station: Dictionary=arena.home_site.stations[id]
		if station.get("destroyed",false):continue
		var group:=category(id,station)
		if group!="" and not ledger.assets.has(id):ledger.register(id,group,true,50 if id=="garage" else -1,id=="garage")
		if ledger.assets.has(id):
			station.health=ledger.assets[id].health;station.max_health=ledger.assets[id].maximum
func begin_battle():
	sync()
	if ledger.live:return
	battle_start=report_snapshot()
	terminal_health=-1
	arena.survival.sanity=maxf(0,arena.survival.sanity-5)
	arena.survival.resolve_time()
	ledger.begin();arena.stop_leisure();arena.stop_sleep();arena.cancel_command();arena.player.velocity=Vector2.ZERO
	arena.construction.placing=""
	if arena.maintenance!=null:arena.maintenance.selecting=""
	arena.ui.menu_open=false
	for panel in arena.homestead.all_panels():panel.active=false;panel.frame.hide()
	arena.ui.clear_selection();arena.ui.sync_pause();arena.ui.rebuild()
	arena.message("家园遭袭 · 工作已暂停，进度与原料保留")
func payload(id: String) -> Array:
	var station: Dictionary=arena.home_site.stations[id];var records: Array=[];var grids: Array=[]
	if id=="storage":grids.append(arena.grid_for_store())
	if station.has("grid") and not grids.has(station.grid):grids.append(station.grid)
	if arena.repairs!=null and arena.repairs.jobs.has(id):records.append({"id":"repair_kit","quantity":1,"expires_at":-1.0})
	if id=="gate" and arena.gate_work!=null and not arena.gate_work.job.is_empty():
		for line in arena.gate_work.job.sources:records.append({"id":line.id,"quantity":line.quantity,"expires_at":-1.0})
	for panel in arena.homestead.all_panels():
		if panel.station_id==id and not grids.has(panel.left):grids.append(panel.left)
	for grid in grids:
		for item in grid.entries:records.append(item.duplicate(true))
	if not station.get("filter",{}).is_empty():records.append(station.filter.duplicate(true))
	for job in arena.homestead.jobs.values():
		if job.station!=id:continue
		for line in job.sources:records.append({"id":line.id,"quantity":int(line.quantity),"expires_at":float(line.get("expires_at",-1))})
	if arena.hunting!=null:records.append_array(arena.hunting.records(id))
	if arena.logistics!=null:records.append_array(arena.logistics.records(id))
	if arena.armor_work!=null:records.append_array(arena.armor_work.records(id))
	if id=="garage" and arena.garage!=null:records.append_array(arena.garage.records())
	return records
func hit(id: String,amount: float) -> Dictionary:
	issue="";sync()
	if get_tree().paused or not ledger.live or not ledger.assets.has(id) or amount<=0:return {}
	var station: Dictionary=arena.home_site.stations[id]
	if station.get("destroyed",false):return {}
	var lethal: bool=amount>=ledger.assets[id].health
	var location:=Vector2.INF;var records: Array=[]
	if lethal:
		records=payload(id)
		# Preflight with the soon-to-disappear footprint removed; no partial inventory mutation.
		var old: bool=station.get("no_collision",false);station.no_collision=true
		location=arena.drops.safe_position(station.foot.get_center(),"home",station.floor)
		station.no_collision=old
		if not records.is_empty() and not location.is_finite():issue="损毁物资暂无法放置，保留设施与库存";return {}
	var result: Dictionary=ledger.damage(id,amount)
	station.health=ledger.assets[id].health
	if not result.destroyed:return result
	if arena.maintenance!=null:arena.maintenance.release(id)
	station.destroyed=true;station.enabled=false;station.no_collision=true
	if arena.logistics!=null:arena.logistics.destroyed(id)
	if id=="garage" and arena.garage!=null:arena.garage.destroyed()
	# Always close page/drag before invalidating its source, including a mouse-carried split.
	if arena.ui.menu_open or arena.ui.has_open_workbench():
		if get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
		arena.ui.menu_open=false
		for panel in arena.homestead.all_panels():panel.active=false;panel.frame.hide()
		arena.ui.clear_selection();arena.ui.sync_pause()
	for i in range(records.size()):
		var item: Dictionary=records[i]
		var spot: Vector2=arena.drops.safe_position(location+Vector2((i%4)*20,int(i/4)*20),"home",station.floor)
		if not spot.is_finite():spot=location
		var spawned: Array=arena.drops.spawn(item.id,item.quantity,spot,"home",station.floor,float(item.get("expires_at",-1)),"destroyed_facility",item);assert(not spawned.is_empty())
	if arena.hunting!=null:arena.hunting.traps.erase(id)
	if arena.armor_work!=null:arena.armor_work.jobs.erase(id)
	if id=="storage":arena.grid_for_store().entries.clear();arena.sync_store(-1)
	if station.has("grid"):station.grid.entries.clear()
	if station.has("filter"):station.filter={}
	for panel in arena.homestead.all_panels():
		if panel.station_id!=id:continue
		panel.left.entries.clear();panel.order=panel.create_order();panel.active=false;panel.frame.hide()
	arena.homestead.kitchens.erase(id);arena.homestead.facilities.erase(id)
	if arena.repairs!=null:arena.repairs.jobs.erase(id)
	for key in arena.homestead.jobs.keys():
		if arena.homestead.jobs[key].station==id:arena.homestead.jobs.erase(key)
	if station.has("plants"):
		for plant in station.plants:plant.clear()
	if station.has("preview"):station.preview.hide()
	station.sprite.hide();station.label.hide()
	for body in arena.home_site.bodies:
		if int(body.get_meta("floor"))==station.floor and body.position==station.foot.get_center():body.set_meta("destroyed",true);body.collision_layer=0
	arena.power.remove_station(id)
	if id==arena.sleep_station:arena.stop_sleep()
	if id==arena.leisure_station:arena.stop_leisure()
	if id=="workbench":arena.home_site.work_preview.hide()
	if arena.home_site.pending==id:arena.cancel_command()
	arena.survival.sanity=maxf(0,arena.survival.sanity-float(State.RULES.data.sanity_per_destroyed_facility))
	arena.home_site.refresh();arena.ui.rebuild();arena.message(station.name+"被摧毁，内部物品散落在原处")
	if result.defeated:terminal_health=arena.health;arena.end_run("内部设施全部被摧毁，本次生存结束")
	return result

func spill_gate_work() -> bool:
	var records:=payload("gate")
	if records.is_empty():return true
	var location: Vector2=arena.drops.safe_position(arena.home_site.stations.gate.position+Vector2(0,24),"home",0)
	if not location.is_finite():return false
	for entry in records:
		var spawned: Array=arena.drops.spawn(entry.id,entry.quantity,location,"home",0,float(entry.get("expires_at",-1)),"destroyed_facility");assert(not spawned.is_empty())
	if arena.repairs!=null:arena.repairs.jobs.erase("gate")
	if arena.gate_work!=null:arena.gate_work.job.clear()
	return true

func finish_battle(all_batches: bool,alive: int,elapsed: float) -> Dictionary:
	var result: Dictionary=ledger.resolve(arena.health>0,all_batches,alive,elapsed)
	if result.is_empty():return result
	last_report={"result":result.duplicate(true),"before":battle_start.duplicate(true),"after":report_snapshot(),"elapsed":elapsed,"survivors":alive}
	if terminal_health>=0:last_report.after.health=terminal_health
	if arena.raids!=null:last_report["raid_number"]=arena.raids.schedule.index+1
	if result.outcome=="defeated":arena.end_run("家园防御失败，本次生存结束")
	else:arena.message("来袭丧尸已清除 · 可继续工作" if result.outcome=="cleared" else "残余丧尸撤离 · 按实际损失结算，可继续工作")
	arena.publish_presentation()
	arena.ui.rebuild()
	return result
