extends Node2D
# Player-owned progress survives changing machines, pauses and midnight.
var arena
var station_id:=""
var progress:=0.0
var completed_day:=-1
var tired_until:=0.0
var generating:=false
var animating:=false
var animation_time:=0.0
func reason(id: String) -> String:
	if arena.phase!="home" or not arena.labor_allowed():return "只能在家园和平时训练"
	var station: Dictionary=arena.home_site.stations.get(id,{})
	if station.is_empty() or station.get("destroyed",false) or station.get("maintenance",false) or station.get("build_site",false):return "设施当前不可用"
	if not arena.home_site.accessible(id):return "请靠近跑步机"
	if completed_day==floori(arena.world_time/86400):return "今日训练已完成"
	if arena.world_time<tired_until:return "精疲力竭期间不能训练"
	if arena.survival.energy<=0:return "精力不足，请先休息"
	if arena.health<=20 or not arena.survival.can_accelerate():return "请先治疗或补充食物饮水"
	return ""
func open(id: String) -> void:
	var issue:=reason(id)
	if issue!="":arena.ui.notice(issue);return
	arena.ui.ask("训练进度 %.0f%%\n每小时基础精力15，发电1000W。\n完成后疲劳12小时，每日一次；上限累计最多+100。\n确认后静止长按E，松手保留进度。" % (progress/36),func():begin(id),"训练")
func begin(id: String) -> bool:
	var issue:=reason(id)
	if issue!="":arena.ui.notice(issue);return false
	arena.stop_sleep();arena.stop_leisure();arena.cancel_command()
	station_id=id;arena.player.velocity=Vector2.ZERO
	arena.ui.menu_open=false;arena.ui.rebuild();return true
func advance(delta: float) -> float:
	animating=false
	if station_id=="":return 0
	if reason(station_id)!="":station_id="";return 0
	if arena.player.velocity.length()>0.1:return 0
	if not Input.is_physical_key_pressed(KEY_E) or arena.ui.menu_open or arena.get_tree().paused:return 0
	return step(delta)
func step(delta: float) -> float:
	animating=false
	if station_id=="" or reason(station_id)!="" or arena.get_tree().paused or arena.ui.menu_open or arena.player.velocity.length()>0.1:return 0
	# Same approved long-work mapping: one game hour takes fifteen real seconds.
	generating=true
	var actual: float=arena.advance_calendar(minf(maxf(delta,0)*240,3600-progress),false,15,true)
	generating=false
	progress+=actual;animating=actual>0
	animation_time+=delta if animating else 0
	if progress>=3600-0.000001:
		completed_day=floori(arena.world_time/86400);tired_until=arena.world_time+43200
		arena.survival.energy_base_max=minf(200,arena.survival.energy_base_max+10)
		progress=0;station_id="";animating=false
	arena.power.dispatch(arena.world_time);queue_redraw();return actual
func watts() -> float:
	return 1000.0 if generating and station_id!="" else 0.0
func regen_scale() -> float:return 0.8 if arena.world_time<tired_until else 1.0
func statuses() -> Array:
	return [{"id":"training_fatigue","name":"精疲力竭","icon_id":"status_exhaustion","until":tired_until,"text":"体力恢复−20%；期间不能训练。"}] if arena.world_time<tired_until else []
func _process(_delta: float) -> void:queue_redraw()
func _draw() -> void:
	if arena.phase!="home" or station_id=="" or not arena.home_site.stations.has(station_id):return
	var station: Dictionary=arena.home_site.stations[station_id]
	if station.floor!=arena.home_site.level:return
	var point: Vector2=station.position+Vector2(-24,10)
	draw_rect(Rect2(point,Vector2(48,4)),Color("172520"))
	draw_rect(Rect2(point,Vector2(48*progress/3600,4)),Color("c5bb7b"))
