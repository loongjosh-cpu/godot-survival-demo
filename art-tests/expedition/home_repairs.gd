extends Node2D
var arena
var jobs: Dictionary={}
func issue(id: String) -> String:
	if arena.phase!="home" or arena.defending():return "仅和平时可维修"
	if not arena.home_durability.ledger.assets.has(id):return "该对象不能维修"
	var station: Dictionary=arena.home_site.stations[id];var asset: Dictionary=arena.home_durability.ledger.assets[id]
	if station.get("destroyed",false) or asset.health<=0:return "已摧毁，需重建"
	if asset.health>=asset.maximum:return "耐久已满"
	if not arena.home_site.accessible(id):return "请靠近设施"
	if id=="gate" and arena.gate_work!=null and not arena.gate_work.job.is_empty():return "先完成或取消院门工程"
	if id=="garage" and arena.garage!=null and not arena.garage.job.is_empty():return "先完成或取消车库作业"
	if arena.bag.count("repair_kit")<1 and not jobs.has(id):return "背包缺少维修包"
	return ""
func open():
	if arena.phase!="home":arena.message("维修包仅在家园和平时使用");return
	if not arena.labor_allowed(true):return
	arena.stop_sleep();arena.ui.page="repairs";arena.ui.menu_open=true;arena.ui.rebuild()
func begin(id: String) -> bool:
	var reason:=issue(id)
	if reason!="":arena.message(reason);return false
	if jobs.has(id):arena.ui.back();return true
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():arena.message("身体状态不允许维修，先休息或补给");return false
	arena.ui.workbench.consume(arena.bag,"repair_kit",1)
	jobs[id]={"progress":0.0};arena.ui.back();arena.cancel_command();arena.message("近旁静止长按E维修 · 松手暂停，左键设施管理")
	return true
func advance(dt: float) -> float:
	if arena.phase!="home" or get_tree().paused or arena.ui.menu_open or arena.ui.has_open_workbench() or arena.sleeping or arena.player.velocity.length()>0.1 or not Input.is_physical_key_pressed(KEY_E):return 0
	return advance_job(arena.home_site.nearest(),dt)
func advance_job(id: String,dt: float) -> float:
	if not jobs.has(id) or not arena.labor_allowed() or get_tree().paused or not arena.home_site.accessible(id):return 0
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():return 0
	var seconds:=minf(maxf(dt,0),(1-float(jobs[id].progress))*5)/5*600
	if arena.survival.food_left>0:seconds=minf(seconds,arena.survival.food_left)
	seconds=minf(seconds,arena.survival.energy/(6*arena.survival.energy_cost_scale())*3600)
	var actual: float=arena.advance_calendar(seconds,false,6,true);jobs[id].progress+=actual/600
	if jobs[id].progress>=0.999999:
		var asset: Dictionary=arena.home_durability.ledger.assets[id]
		asset.health=minf(asset.maximum,asset.health+100);arena.home_site.stations[id].health=asset.health;jobs.erase(id)
		arena.message("维修完成 · "+arena.home_site.stations[id].name)
	queue_redraw();return actual
func cancel(id: String) -> bool:
	if not jobs.has(id):return false
	var station: Dictionary=arena.home_site.stations[id]
	if not arena.drops.deliver({"repair_kit":1},station.position+Vector2(0,20),"home",station.floor):return false
	jobs.erase(id);queue_redraw();arena.ui.rebuild();return true
func handle_input(event: InputEvent) -> bool:
	if arena.defending() or arena.phase!="home" or arena.ui.menu_open or arena.ui.has_open_workbench():return false
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and jobs.has(arena.home_site.nearest())
func _draw():
	if arena.phase!="home":return
	for id in jobs:
		var station: Dictionary=arena.home_site.stations[id]
		if station.floor!=arena.home_site.level:continue
		var point: Vector2=station.position+Vector2(-24,12)
		if id=="gate":point.y=station.position.y-38
		draw_rect(Rect2(point,Vector2(48,4)),Color("172520"));draw_rect(Rect2(point,Vector2(48*jobs[id].progress,4)),Color("c2bb77"))
func _process(_dt):queue_redraw()
