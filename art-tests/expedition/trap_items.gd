extends "res://expedition/fire_items.gd"
const TRAPS=preload("res://expedition/data/trap_items.json")
const LURE_ICON=preload("res://expedition/art/icons/lure.svg")
const MINE_ICON=preload("res://expedition/art/icons/mine.svg")
var lures: Dictionary={}
var mines: Dictionary={}
var serial:=0
var selected_mine:=-1
var clock:=0.0
var blasts: Array=[]
func snap(point: Vector2) -> Vector2:return (point/24.0).floor()*24+Vector2(12,12)
func observed(point: Vector2,at_scope: String,at_floor: int) -> bool:
	return arena.phase==at_scope and floor_now()==at_floor and (at_scope=="home" or arena.can_observe(point))
func visible_mine(uid: int) -> bool:
	return mines.has(uid) and observed(mines[uid].position,mines[uid].scope,mines[uid].floor)
func begin(index: int) -> bool:
	if arena.fire_items.stage=="recovery" or arena.phase not in ["home","field"] or index<0 or index>=arena.bag.entries.size() or arena.attack_time>=0 or arena.hit_stun>0:return false
	var e: Dictionary=arena.bag.entries[index]
	if not TRAPS.data.has(e.id):return false
	arena.fire_items.cancel();cancel();kind=e.id;item=e.duplicate(true);scope=arena.phase;floor_index=floor_now();stage="aim";cursor_canvas=get_viewport().get_mouse_position()
	arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.ui.menu_open=false;arena.ui.clear_selection();arena.ui.rebuild();arena.message("左键确认 · 右键/Esc取消 · B背包暂停");return true
func handle_input(event: InputEvent) -> bool:
	if arena.ui.menu_open or arena.ui.has_open_workbench() or arena.ui.settings.opened:return false
	if stage=="recover" and ((event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT)):cancel();return true
	if busy():return super.handle_input(event)
	if arena.fire_items.busy():return false
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var point: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		for uid in mines:
			if visible_mine(uid) and point.distance_to(mines[uid].position)<=12:
				selected_mine=uid;arena.cancel_command();arena.stop_sleep();arena.stop_leisure();arena.ui.page="mine";arena.ui.menu_open=true;arena.ui.rebuild();return true
	return false
func issue(point: Vector2,_require_fire:=true) -> String:
	if source_index()<0:return "原道具已变化，请重新选择"
	if arena.phase!=scope or floor_now()!=floor_index:return "目标不在当前层"
	if kind=="mine":point=snap(point)
	if not point.is_finite() or not arena.drops.area(scope,floor_index).has_point(point):return "目标超出场景"
	if arena.player.position.distance_to(point)>float(TRAPS.data[kind].range_cells)*24+.001:return "超出使用距离"
	if scope=="field" and not arena.can_observe(point):return "无法观察目标位置"
	if cast(arena.player.position,point,scope,floor_index).blocked:return "墙体或设施阻挡"
	if kind=="mine":
		var foot:=Rect2(point-Vector2(12,12),Vector2(24,24))
		for rect in geometry(scope,floor_index):
			if foot.intersects(rect):return "地雷格位与墙体或设施重叠"
		if scope=="home":
			for station in arena.home_site.stations.values():
				if station.floor==floor_index and (station.has("to") or station.id=="gate") and foot.intersects(station.foot):return "不能铺在楼梯或门槛处"
		else:
			for door in arena.doors.entries:
				if door.floor==floor_index and foot.intersects(door.rect):return "不能铺在门槛处"
			for portal in arena.portals:
				if int(portal.floor)==floor_index and portal.position.distance_to(portal.position.clamp(foot.position,foot.end))<=30:return "不能铺在楼梯处"
		for mine in mines.values():
			if mine.scope==scope and mine.floor==floor_index and mine.position==point:return "此格已经铺有地雷"
	return ""
func add_lure(point: Vector2,at_scope: String,at_floor: int) -> int:
	serial+=1;lures[serial]={"position":point,"scope":at_scope,"floor":at_floor,"left":float(TRAPS.data.lure.duration)};return serial
func add_mine(point: Vector2,at_scope: String,at_floor: int) -> int:
	serial+=1;mines[serial]={"position":snap(point),"scope":at_scope,"floor":at_floor,"arming":float(TRAPS.data.mine.arming)};return serial
func lure_target(point: Vector2,at_scope: String,at_floor: int) -> Dictionary:
	var result: Dictionary={};var nearest:=INF
	for uid in lures:
		var lure: Dictionary=lures[uid]
		if lure.scope!=at_scope or lure.floor!=at_floor or float(lure.left)<=0:continue
		var d:=point.distance_squared_to(lure.position)
		if d>pow(float(TRAPS.data.lure.radius_cells)*24,2) or d>=nearest or cast(point,lure.position,at_scope,at_floor).blocked:continue
		nearest=d;result={"id":"lure:"+str(uid),"point":lure.position,"floor":at_floor}
	return result
func actors() -> Array:
	var result: Array=[]
	for i in range(arena.zombies.size()):
		var actor=arena.zombies[i]
		if not is_instance_valid(actor) or actor.health<=0:continue
		var home_actor: bool=arena.raids.actors.has(actor)
		result.append({"actor":actor,"scope":"home" if home_actor else "field","floor":actor.raid_floor if home_actor else int(arena.enemy_floors[i])})
	return result
func scan_actor(actor,at_scope: String,at_floor: int,a: Vector2,b: Vector2):
	if get_tree().paused or arena.phase=="ended" or actor.health<=0:return
	for uid in mines.keys():
		if actor.health<=0:return
		var mine: Dictionary=mines[uid]
		if mine.scope!=at_scope or mine.floor!=at_floor or float(mine.arming)>.000001:continue
		var touch:=Geometry2D.get_closest_point_to_segment(mine.position,a,b)
		if touch.distance_to(mine.position)>float(TRAPS.data.mine.trigger_cells)*24 or cast(mine.position,touch,at_scope,at_floor).blocked:continue
		detonate(uid,actor,touch)
func detonate(uid: int,trigger_actor=null,touch:=Vector2.INF):
	if not mines.has(uid):return
	var mine: Dictionary=mines[uid];mines.erase(uid) # Commit before any hit callback or recovery can run.
	var radius: float=float(TRAPS.data.mine.blast_cells)*24
	blasts.append({"scope":mine.scope,"floor":mine.floor,"position":mine.position,"left":.3})
	for record in actors():
		if record.scope!=mine.scope or record.floor!=mine.floor:continue
		var actor=record.actor;var point: Vector2=touch if actor==trigger_actor and touch.is_finite() else actor.position
		if point.distance_to(mine.position)<=radius and not cast(mine.position,point,mine.scope,mine.floor).blocked:actor.receive_hit(float(TRAPS.data.mine.damage),Vector2.ZERO,0)
	if arena.phase==mine.scope and floor_now()==mine.floor and arena.player.position.distance_to(mine.position)<=radius and not cast(mine.position,arena.player.position,mine.scope,mine.floor).blocked:
		arena.receive_damage(arena.backpacks.armor_hit(float(TRAPS.data.mine.damage)))
	if selected_mine==uid and stage=="recover":cancel()
func start_recovery(uid: int) -> bool:
	if not visible_mine(uid) or arena.attack_time>=0 or arena.hit_stun>0 or arena.fire_items.stage=="recovery":return false
	var mine: Dictionary=mines[uid]
	if arena.player.position.distance_to(mine.position)>float(TRAPS.data.mine.range_cells)*24 or cast(arena.player.position,mine.position,mine.scope,mine.floor).blocked:arena.message("请靠近并保持无遮挡，再回收地雷");return false
	arena.fire_items.cancel();cancel();selected_mine=uid;scope=mine.scope;floor_index=mine.floor;stage="recover";kind="mine";start=arena.player.position
	arena.cancel_command();arena.ui.menu_open=false;arena.ui.rebuild();arena.message("长按E回收地雷 · 松手停止 · 移动/受击取消");return true
func advance(dt: float,_now: float=0.0) -> void:
	if get_tree().paused or arena.phase=="ended":return
	clock+=dt
	for uid in lures.keys():
		lures[uid].left-=dt
		if lures[uid].left<=.000001:lures.erase(uid)
	for blast in blasts.duplicate():
		blast.left-=dt
		if blast.left<=0:blasts.erase(blast)
	for mine in mines.values():
		mine.arming=maxf(0,float(mine.arming)-dt)
		if mine.arming<.000001:mine.arming=0.0
	if not mines.is_empty():
		for record in actors():scan_actor(record.actor,record.scope,record.floor,record.actor.position,record.actor.position)
	for flight in flights.duplicate():
		var old: Vector2=flight.position;flight.elapsed+=dt
		var next: Vector2=flight.start.lerp(flight.target,minf(1,float(flight.elapsed)/float(TRAPS.data.lure.flight)))
		var hit:=cast(old,next,flight.scope,flight.floor);flight.position=hit.point
		if hit.blocked or flight.elapsed+.000001>=float(TRAPS.data.lure.flight):add_lure(flight.position,flight.scope,flight.floor);flights.erase(flight)
	if stage=="recover":
		if not visible_mine(selected_mine) or moving() or arena.hit_stun>0 or arena.travelling:cancel()
		elif cast(arena.player.position,mines[selected_mine].position,scope,floor_index).blocked:cancel()
		elif not Input.is_physical_key_pressed(KEY_E):elapsed=0
		else:
			elapsed+=dt
			if elapsed+.000001>=float(TRAPS.data.mine.recover):
				if arena.bag.add("mine",1)>0:arena.message("背包装不下，地雷保留原地")
				else:mines.erase(selected_mine)
				cancel()
	elif stage in ["aim","windup"]:
		if arena.phase!=scope or floor_now()!=floor_index or arena.travelling or source_index()<0:cancel();queue_redraw();return
		if stage=="aim" and queued:
			queued=false
			if kind=="mine":target=snap(target)
			var reason:=issue(target)
			if reason!="":arena.message(reason);queue_redraw();return
			stage="windup";start=arena.player.position;elapsed=0;arena.cancel_command();arena.facing=arena.cardinal(target-start)
		if stage=="windup":
			if moving() or arena.hit_stun>0:cancel()
			else:
				elapsed+=dt
				if elapsed+.000001>=float(TRAPS.data[kind].windup):
					var reason:=issue(target)
					if reason!="":arena.message(reason);cancel()
					else:
						arena.bag.remove(source_index(),1)
						if kind=="mine":add_mine(target,scope,floor_index)
						else:flights.append({"scope":scope,"floor":floor_index,"start":arena.player.position,"target":target,"position":arena.player.position,"elapsed":0.0})
						cancel()
	queue_redraw()
func _draw():
	if arena.phase not in ["home","field"] or arena.ui.menu_open:return
	for lure in lures.values():
		if observed(lure.position,lure.scope,lure.floor):
			draw_texture_rect(LURE_ICON,Rect2(lure.position-Vector2(6,13),Vector2(12,16)),false)
			draw_circle(lure.position-Vector2(0,7),2,Color("c9d39e") if fmod(clock,.8)<.4 else Color("70836b"))
	for uid in mines:
		var mine: Dictionary=mines[uid]
		if not visible_mine(uid):continue
		draw_texture_rect(MINE_ICON,Rect2(mine.position-Vector2(10,10),Vector2(20,20)),false)
		draw_circle(mine.position-Vector2(0,4),2,Color("d69460") if mine.arming<=0 else Color("82b1a1"))
		if selected_mine==uid:draw_rect(Rect2(mine.position-Vector2(12,12),Vector2(24,24)),Color("c6be93"),false,1)
	for blast in blasts:
		if observed(blast.position,blast.scope,blast.floor):
			for i in range(12):
				var ray=Vector2.RIGHT.rotated(i*TAU/12);draw_line(blast.position+ray*8,blast.position+ray*48*(1-float(blast.left)/.4),Color(1,.7,.3,float(blast.left)/.3),3)
	if stage=="aim":
		var point: Vector2=get_global_transform_with_canvas().affine_inverse()*cursor_canvas
		if kind=="mine":point=snap(point)
		var color:=Color("bec88e") if issue(point)=="" else Color("d56c59")
		if kind=="mine":draw_rect(Rect2(point-Vector2(12,12),Vector2(24,24)),color,false,1)
		draw_arc(point,float(TRAPS.data.mine.blast_cells if kind=="mine" else TRAPS.data.lure.radius_cells)*24,0,TAU,64,Color(color,.4),1)
		draw_line(arena.player.position,point,color,1)
	if stage in ["windup","recover"]:
		var limit: float=float(TRAPS.data.mine.recover if stage=="recover" else TRAPS.data[kind].windup)
		draw_rect(Rect2(arena.player.position+Vector2(-16,-54),Vector2(32,3)),Color("25312a"));draw_rect(Rect2(arena.player.position+Vector2(-16,-54),Vector2(32*minf(1,elapsed/limit),3)),Color("c5c48b"))
	for flight in flights:
		if observed(flight.position,flight.scope,flight.floor):draw_texture_rect(LURE_ICON,Rect2(flight.position-Vector2(5,16+sin(float(flight.elapsed)/float(TRAPS.data.lure.flight)*PI)*16),Vector2(10,14)),false)
