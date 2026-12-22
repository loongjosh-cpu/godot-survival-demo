extends Node2D
const State=preload("res://expedition/armor_state.gd")
const SALVAGE=preload("res://expedition/data/armor_salvage.json")
var arena
var jobs: Dictionary={}
var selected_station:=""
var selected_index:=-1
var patch_id:="basic_armor_patch"
var patch_count:=1
func records(id: String) -> Array:
	if not jobs.has(id):return []
	var result: Array=[jobs[id].armor.duplicate(true)]
	for item in jobs[id].materials:result.append(item.duplicate(true))
	return result
func open(id: String) -> void:
	if not arena.home_site.accessible(id):return
	selected_station=id;arena.ui.page="armor_work";arena.ui.menu_open=true;arena.ui.rebuild()
func reject(text: String) -> bool:arena.ui.notice(text);return false
func valid(id: String) -> bool:
	return arena.phase=="home" and arena.labor_allowed() and arena.home_site.accessible(id) and arena.home_site.stations[id].get("kind","")=="sewing" and not arena.home_site.stations[id].get("maintenance",false) and not arena.home_site.stations[id].get("destroyed",false)
func start(id: String,index: int,kind: String,patch: String="basic_armor_patch",count:=1) -> bool:
	if not valid(id):return reject("请在和平时靠近可用缝纫台")
	if jobs.has(id):return reject("先完成或取消现有护甲工作")
	var panel=arena.homestead.facilities[id]
	if panel.order.state in ["ready","working"]:return reject("先完成或取消缝纫台制作")
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():return reject("请先休息、治疗或补给")
	if index<0 or index>=arena.bag.entries.size():return false
	var original: Dictionary=arena.bag.entries[index]
	if not State.is_armor(original.id):return false
	State.ensure(original)
	var materials: Array=[];var outputs: Dictionary={};var minutes:=10.0;var energy:=5.0
	if kind=="repair":
		if original.armor.maximum<=30 or original.armor.current>=original.armor.maximum:return reject("该护甲不可修补或无需修补")
		if patch not in ["basic_armor_patch","advanced_armor_patch"] or count<1:return false
		if patch=="basic_armor_patch" and original.id in ["plate_armor","composite_armor","military_armor"]:return reject("此护甲需要高级修补料")
		var amount: float=100 if patch=="advanced_armor_patch" else 50
		if count>ceili((original.armor.maximum-original.armor.current)/amount):return reject("所选数量超过所需修补份数")
		var plan: Dictionary=arena.construction.plan({"inputs":{patch:count}})
		if not plan.missing.is_empty():return reject("缺少："+"、".join(plan.missing))
		for line in plan.lines:materials.append({"id":line.id,"quantity":line.quantity})
		# Remove the selected instance before consuming other bags' material stacks.
		var held: Dictionary=original.duplicate(true);arena.bag.remove(index)
		for line in plan.lines:panel.consume(line.grid,line.id,line.quantity)
		original=held;minutes=10.0*count;energy=2.0*count
	elif kind=="salvage":
		outputs=SALVAGE.data[original.id].outputs.duplicate(true)
		original=original.duplicate(true);arena.bag.remove(index)
	else:return false
	jobs[id]={"kind":kind,"armor":original.duplicate(true),"materials":materials,"outputs":outputs,"patch":patch,"count":count,"minutes":minutes,"energy":energy,"progress":0.0}
	arena.sync_store(-1);arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.ui.menu_open=false;arena.ui.clear_selection();arena.ui.rebuild();panel.close();return true
func confirm_salvage(id: String,index: int) -> void:
	if index<0 or index>=arena.bag.entries.size():return
	var entry: Dictionary=arena.bag.entries[index];var identity=entry
	var words: Array[String]=[]
	for item in SALVAGE.data[entry.id].outputs:words.append(arena.Items.info(item).name+"×"+str(int(SALVAGE.data[entry.id].outputs[item])))
	arena.ui.ask("拆解"+arena.Items.info(entry.id).name+"\n回收："+"、".join(words)+"\n10游戏分钟，基础精力5。",func():
		var current: int=arena.bag.entries.find(identity)
		if current>=0:start(id,current,"salvage"),"拆解")
func cancel(id: String) -> bool:
	if not jobs.has(id) or not valid(id):return false
	var station: Dictionary=arena.home_site.stations[id]
	if not arena.drops.deliver_records(records(id),station.position+Vector2(0,20),"home",station.floor):return reject("附近没有安全落点，物品保留在任务中")
	jobs.erase(id);arena.ui.rebuild();return true
func advance(delta: float) -> float:
	if arena.get_tree().paused or arena.ui.menu_open or arena.sleeping or not Input.is_physical_key_pressed(KEY_E) or arena.player.velocity.length()>0.1:return 0
	for id in jobs:
		if valid(id):return step(id,delta)
	return 0
func step(id: String,delta: float) -> float:
	if not jobs.has(id) or not valid(id) or arena.get_tree().paused:return 0
	var job: Dictionary=jobs[id];var duration: float=minf(job.minutes/2,15)
	var actual: float=arena.advance_calendar(minf(maxf(0,delta),duration*(1-job.progress))/duration*job.minutes*60,false,job.energy/(job.minutes/60),true)
	if not jobs.has(id):return actual
	job.progress+=actual/(job.minutes*60)
	if job.progress>=0.999999:finish(id)
	return actual
func finish(id: String) -> bool:
	if not jobs.has(id) or jobs[id].progress<0.999999 or not valid(id):return false
	var job: Dictionary=jobs[id];var station: Dictionary=arena.home_site.stations[id]
	var output: Array=[]
	if job.kind=="repair":
		var item: Dictionary=job.armor.duplicate(true)
		item.armor.current=minf(item.armor.maximum,item.armor.current+(100 if job.patch=="advanced_armor_patch" else 50)*job.count)
		output.append(item)
	else:
		for item in job.outputs:output.append({"id":item,"quantity":job.outputs[item]})
	if not arena.drops.deliver_records(output,station.position+Vector2(0,20),"home",station.floor):return false
	jobs.erase(id);return true
func _process(_delta: float) -> void:queue_redraw()
func _draw() -> void:
	if arena.phase!="home":return
	for id in jobs:
		var station: Dictionary=arena.home_site.stations[id]
		if station.floor!=arena.home_site.level:return
		var point: Vector2=station.position+Vector2(-24,24)
		draw_rect(Rect2(point,Vector2(48,4)),Color("172520"));draw_rect(Rect2(point,Vector2(48*jobs[id].progress,4)),Color("a59664"))
