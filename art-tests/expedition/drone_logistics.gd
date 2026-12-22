extends Node
const Bag=preload("res://expedition/bag.gd")
const State=preload("res://expedition/drone_state.gd")
const CONFIG=preload("res://expedition/data/black_market.json")
var arena
var platforms: Dictionary={}
var selected:=""
var market
func _ready():
	market=load("res://expedition/black_market.gd").new();market.arena=arena;market.logistics=self;add_child(market)
func register(id: String):
	if arena.home_site.stations[id].kind=="drone_platform":platforms[id]={"machine":{},"cargo":Bag.new(2,2),"order":{},"charging":false}
	else:market.sync(arena.world_time)
func live(id: String) -> bool:
	var station: Dictionary=arena.home_site.stations.get(id,{})
	return not station.is_empty() and not station.get("destroyed",false) and not station.get("maintenance",false)
func accessible(id: String) -> bool:return live(id) and arena.phase=="home" and arena.home_site.accessible(id)
func open(id: String):
	if not accessible(id):return
	selected=id;arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.ui.page="drone";arena.ui.menu_open=true;arena.ui.rebuild()
func entry(id: String) -> Dictionary:return platforms[id].machine
func busy(id: String) -> bool:return platforms.has(id) and not platforms[id].order.is_empty()
func work_busy(id: String) -> bool:
	return arena.homestead.facilities.has(id) and arena.homestead.facilities[id].order.state in ["ready","working"]
func resize(id: String):
	var s=State.state(entry(id));platforms[id].cargo.rows=2+s.modules.count("cargo_module")
func dock(id: String,index: int) -> bool:
	if not accessible(id) or not platforms[id].machine.is_empty() or index<0 or index>=arena.bag.entries.size():return false
	var e: Dictionary=arena.bag.entries[index]
	if e.id!="drone" or not State.valid(e):return false
	platforms[id].machine=e.duplicate(true);platforms[id].machine.drone=State.state(e);arena.bag.remove(index,1);resize(id);return true
func undock(id: String) -> bool:
	if not accessible(id) or busy(id) or entry(id).is_empty() or not platforms[id].cargo.entries.is_empty():return false
	var machine: Dictionary=entry(id)
	if arena.bag.add("drone",1,-1,machine)>0:arena.message("背包装不下无人机，请先腾出空间");return false
	platforms[id].machine={};platforms[id].charging=false;return true
func install(id: String,index: int) -> bool:
	if not accessible(id) or busy(id) or entry(id).is_empty() or not platforms[id].cargo.entries.is_empty() or index<0 or index>=arena.bag.entries.size():return false
	var module: String=arena.bag.entries[index].id;var s: Dictionary=entry(id).drone
	if module not in State.MODULES or s.modules.size()>=3:return false
	if module=="communication_module" and module in s.modules:arena.message("通讯模块只能安装一个");return false
	s.modules.append(module);arena.bag.remove(index,1);resize(id);return true
func uninstall(id: String,index: int) -> bool:
	if not accessible(id) or busy(id) or entry(id).is_empty() or not platforms[id].cargo.entries.is_empty():return false
	var modules: Array=entry(id).drone.modules
	if index<0 or index>=modules.size():return false
	if arena.bag.add(modules[index],1)>0:arena.message("背包已满，模块保留原位");return false
	modules.remove_at(index);resize(id);return true
func charge(id: String) -> bool:
	if not accessible(id) or busy(id) or work_busy(id) or entry(id).is_empty() or not platforms[id].cargo.entries.is_empty():return false
	if not arena.power.powered(id):arena.message("平台缺电或已关闭，补电后再启动充电");return false
	platforms[id].charging=true;return true
func ready_issue(id: String) -> String:
	if not platforms.has(id) or not live(id):return "平台不可用"
	if entry(id).is_empty():return "平台没有无人机"
	if busy(id) or not platforms[id].cargo.entries.is_empty():return "无人机尚在配送或有货未取"
	if work_busy(id):return "请先完成平台制作"
	if not arena.power.powered(id):return "平台缺电或已关闭"
	var s: Dictionary=entry(id).drone
	if "communication_module" not in s.modules:return "需要通讯模块"
	if float(s.charge_seconds)<3600-0.000001:return "无人机尚未充满"
	return ""
func advance(start: float,finish: float):
	for id in platforms:
		var p: Dictionary=platforms[id]
		if p.charging and live(id) and not work_busy(id) and not busy(id) and not p.machine.is_empty() and arena.power.powered(id):
			p.machine.drone.charge_seconds=minf(3600,float(p.machine.drone.charge_seconds)+finish-start)
			if p.machine.drone.charge_seconds>=3600:p.charging=false
		if not p.order.is_empty() and float(p.order.arrival)<=finish+0.000001:
			p.cargo.entries=p.order.cargo.duplicate(true);p.order.clear()
		p.cargo.expire(finish)
		if not live(id) and arena.home_site.stations.get(id,{}).get("destroyed",false) and not busy(id):spill_return(id)
	market.sync(finish)
func collect(id: String,index: int,amount: int=-1) -> bool:
	if not accessible(id) or busy(id):return false
	var grid=platforms[id].cargo
	if index<0 or index>=grid.entries.size():return false
	var e: Dictionary=grid.entries[index];var take:=int(e.quantity) if amount<0 else mini(amount,int(e.quantity))
	if take<=0:return false
	var rest: int=arena.bag.add(e.id,take,float(e.get("expires_at",-1)),e)
	if rest>0:arena.message("背包空间不足，剩余货物留在无人机上")
	grid.remove(index,take-rest);return rest<take
func records(id: String) -> Array:
	if not platforms.has(id) or busy(id):return []
	var result: Array=[];var p: Dictionary=platforms[id]
	if not p.machine.is_empty():result.append(p.machine.duplicate(true))
	result.append_array(p.cargo.entries.duplicate(true));return result
func destroyed(id: String):
	if not platforms.has(id):return
	if not busy(id):platforms[id].machine={};platforms[id].cargo.entries.clear();platforms[id].charging=false
func spill_return(id: String):
	var records_to_drop:=records(id)
	if records_to_drop.is_empty():return
	var station: Dictionary=arena.home_site.stations[id]
	var spot: Vector2=arena.drops.safe_position(station.position,"home",station.floor)
	if not spot.is_finite():return
	for e in records_to_drop:assert(not arena.drops.spawn(e.id,int(e.quantity),spot,"home",station.floor,float(e.get("expires_at",-1)),"drone_return",e).is_empty())
	destroyed(id)
