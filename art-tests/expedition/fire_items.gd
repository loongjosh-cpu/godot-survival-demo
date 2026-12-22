extends Node2D
const RULES=preload("res://expedition/data/fire_items.json")
const State=preload("res://expedition/fire_item_state.gd")
const Sight=preload("res://expedition/school_visibility.gd")
var arena
var stage:="idle"
var kind:=""
var item: Dictionary={}
var scope:="home"
var floor_index:=0
var target:=Vector2.ZERO
var start:=Vector2.ZERO
var elapsed:=0.0
var cursor_canvas:=Vector2.ZERO
var queued:=false
var flights: Array=[]
var spray: Dictionary={}
func floor_now() -> int:return arena.home_site.level if arena.phase=="home" else int(arena.get("current_floor")) if arena.get("current_floor")!=null else 0
func busy() -> bool:return stage!="idle"
func source_index() -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i]==item:return i
	return -1
func begin(index: int) -> bool:
	if stage=="recovery":return false
	if arena.phase not in ["home","field"] or index<0 or index>=arena.bag.entries.size() or arena.attack_time>=0 or arena.hit_stun>0:return false
	var entry: Dictionary=arena.bag.entries[index]
	if not RULES.data.has(entry.id) or (entry.id=="extinguisher" and State.uses(entry)<=0):return false
	if arena.traps!=null:arena.traps.cancel()
	cancel();kind=entry.id;item=entry.duplicate(true);scope=arena.phase;floor_index=floor_now();stage="aim";elapsed=0;queued=false;cursor_canvas=get_viewport().get_mouse_position()
	arena.stop_leisure();arena.stop_sleep();arena.cancel_command();arena.ui.menu_open=false;arena.ui.clear_selection();arena.ui.rebuild();arena.message("左键确认 · 右键/Esc取消 · B打开背包暂停")
	return true
func cancel() -> void:stage="idle";queued=false;elapsed=0;queue_redraw()
func handle_input(event: InputEvent) -> bool:
	if not busy() or arena.ui.menu_open or arena.ui.has_open_workbench() or arena.ui.settings.opened:return false
	if event is InputEventMouseMotion:
		cursor_canvas=event.position;queue_redraw();return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE:
			if stage in ["aim","windup"]:cancel()
			return true
		if event.physical_keycode in [KEY_J,KEY_E,KEY_F]:return true
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if stage in ["aim","windup"]:cancel()
			return true
		if event.button_index==MOUSE_BUTTON_LEFT:
			if stage=="aim":cursor_canvas=event.position;target=get_global_transform_with_canvas().affine_inverse()*event.position;queued=true
			return true
	return false
func geometry(at_scope: String,at_floor: int) -> Array:return arena.drops.geometry(at_scope,at_floor)
func cast(a: Vector2,b: Vector2,at_scope: String,at_floor: int) -> Dictionary:
	var best:=INF;var hit:=b
	for rect in geometry(at_scope,at_floor):
		if not Sight.intersects(rect,a,b):continue
		if rect.has_point(a):return {"blocked":true,"point":a}
		for edge in [[rect.position,Vector2(rect.end.x,rect.position.y)],[Vector2(rect.end.x,rect.position.y),rect.end],[rect.end,Vector2(rect.position.x,rect.end.y)],[Vector2(rect.position.x,rect.end.y),rect.position]]:
			var point=Geometry2D.segment_intersects_segment(a,b,edge[0],edge[1])
			if point!=null and a.distance_squared_to(point)<best:best=a.distance_squared_to(point);hit=point
	return {"blocked":is_finite(best),"point":hit-a.direction_to(b) if is_finite(best) else b}
func issue(point: Vector2,require_fire:=true) -> String:
	if source_index()<0:return "原道具已移动，请重新选择"
	if arena.phase!=scope or floor_now()!=floor_index:return "目标不在当前层"
	if not point.is_finite() or not arena.drops.area(scope,floor_index).has_point(point):return "目标超出场景"
	if arena.player.position.distance_to(point)>float(RULES.data[kind].range_cells)*24+.001:return "超出使用距离"
	if scope=="field" and not arena.can_observe(point):return "无法观察落点"
	if cast(arena.player.position,point,scope,floor_index).blocked:return "墙体或实体阻挡"
	if kind=="extinguisher" and require_fire and arena.fire_defense.clear_patches(point,scope,floor_index,false)==0:return "目标区域没有可清除的火焰"
	return ""
func moving() -> bool:
	if arena.player.velocity.length()>.1 or arena.player.position.distance_to(start)>.5:return true
	for key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		if Input.is_physical_key_pressed(key):return true
	return false
func advance(dt: float,now: float) -> void:
	if get_tree().paused or arena.phase=="ended":return
	for flight in flights.duplicate():
		var old: Vector2=flight.position;flight.elapsed+=dt
		var next: Vector2=flight.start.lerp(flight.target,minf(1,float(flight.elapsed)/float(RULES.data.molotov.flight)))
		var hit:=cast(old,next,flight.scope,flight.floor)
		flight.position=hit.point
		if hit.blocked or flight.elapsed+0.000001>=float(RULES.data.molotov.flight):
			arena.fire_defense.add_ground(flight.position,flight.scope,flight.floor,float(RULES.data.molotov.linger),now+dt);flights.erase(flight)
	if stage=="idle":queue_redraw();return
	if stage in ["aim","windup"] and (arena.phase!=scope or floor_now()!=floor_index or arena.travelling or source_index()<0):cancel();return
	if stage=="aim" and queued:
		queued=false;var reason:=issue(target)
		if reason!="":arena.message(reason);return
		stage="windup";start=arena.player.position;elapsed=0;arena.cancel_command();arena.facing=arena.cardinal(target-start)
	if stage=="windup":
		if moving() or arena.hit_stun>0:cancel();return
		elapsed+=dt
		if elapsed+.000001>=float(RULES.data[kind].windup):
			var reason:=issue(target)
			if reason!="":arena.message(reason);cancel();return
			var index:=source_index()
			if kind=="molotov":
				arena.bag.remove(index,1);flights.append({"scope":scope,"floor":floor_index,"start":arena.player.position,"target":target,"position":arena.player.position,"elapsed":0.0});cancel()
			else:
				if arena.fire_defense.clear_patches(target,scope,floor_index,true)==0:cancel();return
				var entry: Dictionary=arena.bag.entries[index];entry.extinguisher_uses=State.uses(entry)-1
				if entry.extinguisher_uses<=0:arena.bag.remove(index,1)
				spray={"scope":scope,"floor":floor_index,"from":arena.player.position,"to":target,"until":now+dt+float(RULES.data.extinguisher.action)-float(RULES.data.extinguisher.windup)};stage="recovery"
			arena.save_run()
	elif stage=="recovery":
		elapsed+=dt
		if elapsed+.000001>=float(RULES.data.extinguisher.action):cancel()
	queue_redraw()
func _draw() -> void:
	if arena.ui.menu_open or arena.phase not in ["home","field"]:return
	if stage=="aim" and arena.phase==scope and floor_now()==floor_index:
		var point: Vector2=get_global_transform_with_canvas().affine_inverse()*cursor_canvas;var valid:=issue(point)=="";var color:=Color("c2c78a") if valid else Color("d96a56")
		draw_rect(Rect2(point-Vector2(24,24),Vector2(48,48)),Color(color,.15));draw_rect(Rect2(point-Vector2(24,24),Vector2(48,48)),color,false,1)
		draw_line(arena.player.position,point,color,1)
	if stage=="windup":
		draw_rect(Rect2(arena.player.position+Vector2(-16,-54),Vector2(32,3)),Color("25312a"));draw_rect(Rect2(arena.player.position+Vector2(-16,-54),Vector2(32*minf(1,elapsed/float(RULES.data[kind].windup)),3)),Color("c5c48b"))
	for flight in flights:
		if flight.scope!=arena.phase or flight.floor!=floor_now():continue
		var lift:=sin(clampf(float(flight.elapsed)/float(RULES.data.molotov.flight),0,1)*PI)*16
		draw_texture_rect(arena.ui.icon("molotov"),Rect2(flight.position+Vector2(-5,-14-lift),Vector2(10,16)),false)
	if not spray.is_empty() and spray.scope==arena.phase and spray.floor==floor_now() and float(spray.until)>arena.fire_defense.clock:
		for offset in [-8,-4,0,4,8]:draw_line(spray.from+Vector2(0,-12),spray.to+Vector2(offset,offset*.4),Color(.8,.9,.88,.7),2)
