extends Node2D
const DATA=preload("res://expedition/data/gate_builds.json")
var arena
var job: Dictionary={}
func gate() -> Dictionary:return arena.home_site.stations.gate
func next_spec() -> Dictionary:
	var index:=0 if gate().health<=0 else int(gate().get("tier",0))+1
	return DATA.data[index] if index<DATA.data.size() else {}
func issue() -> String:
	if not arena.labor_allowed():return "袭击期间禁止施工"
	if not arena.home_site.accessible("gate"):return "请靠近院门"
	if arena.repairs.jobs.has("gate"):return "先完成或取消院门维修"
	if not job.is_empty():return "已有院门工程"
	var spec:=next_spec()
	if spec.is_empty():return "已达最高档"
	var missing: Array=arena.construction.plan(spec).missing
	if not missing.is_empty():return "缺少："+"、".join(missing)
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():return "先休息、治疗或补给"
	return ""
func open():
	if arena.phase!="home":return
	arena.stop_sleep();arena.ui.page="gate_work";arena.ui.menu_open=true;arena.ui.rebuild()
func begin() -> bool:
	var reason:=issue()
	if reason!="":arena.message(reason);return false
	var spec:=next_spec();var materials: Dictionary=arena.construction.plan(spec)
	for line in materials.lines:arena.ui.workbench.consume(line.grid,line.id,line.quantity)
	arena.sync_store(-1)
	job={"spec":spec.duplicate(true),"tier":0 if gate().health<=0 else int(gate().get("tier",0))+1,"progress":0.0,"sources":materials.lines,"rebuild":gate().health<=0}
	arena.ui.back();arena.cancel_command();arena.message("近旁静止长按E：院门"+("重建" if job.rebuild else "升级")+" · 松手暂停")
	return true
func advance(dt: float) -> float:
	if job.is_empty() or arena.phase!="home" or arena.ui.menu_open or arena.ui.has_open_workbench() or get_tree().paused or arena.sleeping or arena.player.velocity.length()>0.1 or not Input.is_physical_key_pressed(KEY_E) or arena.home_site.nearest()!="gate":return 0
	return advance_job(dt)
func advance_job(dt: float) -> float:
	if job.is_empty() or not arena.labor_allowed() or get_tree().paused or not arena.home_site.accessible("gate"):return 0
	if arena.survival.energy<=0 or arena.health<=20 or not arena.survival.can_accelerate():return 0
	var spec: Dictionary=job.spec;var duration:=minf(float(spec.minutes)/2,15)
	var seconds:=minf(maxf(dt,0),(1-float(job.progress))*duration)/duration*float(spec.minutes)*60
	var rate:=float(spec.energy)/(float(spec.minutes)/60)
	if arena.survival.food_left>0:seconds=minf(seconds,arena.survival.food_left)
	seconds=minf(seconds,arena.survival.energy/(rate*arena.survival.energy_cost_scale())*3600)
	var actual: float=arena.advance_calendar(seconds,false,rate,true)
	job.progress+=actual/(float(spec.minutes)*60)
	if job.progress>=0.999999:finish()
	queue_redraw();return actual
func finish():
	var spec: Dictionary=job.spec;var tier: int=job.tier
	var asset: Dictionary=arena.home_durability.ledger.assets.gate
	asset.category=spec.category;asset.maximum=float(arena.home_durability.State.RULES.data.durability[spec.category]);asset.health=asset.maximum
	gate().tier=tier;gate().health=asset.health;gate().max_health=asset.maximum;gate().name="院门 · "+spec.name
	job.clear();arena.raids.apply_gate();arena.home_site.gate_visual.queue_redraw();arena.message(spec.name+"已完成")
func cancel() -> bool:
	if job.is_empty() or not arena.labor_allowed():return false
	# Match recipe switching: preflight refunds, retaining the job if no room.
	var probes: Dictionary={}
	var refunds: Array=[]
	for line in job.sources:
		var destinations: Array=[line.grid,arena.bag] if arena.construction.source_available(line.grid) else [arena.bag]
		var remaining: int=line.quantity
		for grid in destinations:
			if remaining==0:break
			if not probes.has(grid):
				var copy=arena.Bag.new(grid.columns,grid.rows);copy.entries=grid.entries.duplicate(true);probes[grid]=copy
			var rest: int=probes[grid].add(line.id,remaining)
			if remaining>rest:refunds.append({"grid":grid,"id":line.id,"quantity":remaining-rest})
			remaining=rest
		if remaining>0:arena.message("原来源和背包空间不足，请先腾出空间再取消");return false
	for line in refunds:
		var remainder: int=line.grid.add(line.id,line.quantity);assert(remainder==0)
	job.clear();arena.sync_store(-1);arena.ui.rebuild();return true
func handle_input(event: InputEvent) -> bool:
	return not arena.defending() and not job.is_empty() and arena.phase=="home" and not arena.ui.menu_open and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and arena.home_site.nearest()=="gate"
func _draw():
	if job.is_empty() or arena.phase!="home" or arena.home_site.level!=0:return
	var point: Vector2=gate().position+Vector2(-24,-38)
	draw_rect(Rect2(point,Vector2(48,4)),Color("172520"));draw_rect(Rect2(point,Vector2(48*job.progress,4)),Color("c2bb77"))
func _process(_dt):queue_redraw()
