extends RefCounted
## Original population slots, not a new wave or a reset of surviving actors.
const RULES=preload("res://expedition/data/school_enemy_rules.json")
var arena
var slots: Array=[]
var on_map:=false
func configure(owner_arena):
	arena=owner_arena
	for i in range(arena.zombies.size()):
		var actor=arena.zombies[i];var route=actor.patrol_route
		slots.append({"zone":arena.enemy_floors[i],"kind":actor.kind,"route":route.points.duplicate(),"wait":route.endpoint_wait,"arrival":route.arrival_distance,"looped":route.looped,"pauses":route.point_waits.duplicate(),"facing":actor.facing,"dead_at":-1.0,"respawn_at":-1.0,"replacements":0,"blocked":""})
func occupied(zone: int) -> bool:
	return on_map and (not arena.has_method("same_field_map") or arena.same_field_map(zone,arena.current_floor))
func died(actor):
	var index: int=arena.zombies.find(actor)
	if index<0 or index>=slots.size() or actor.health>0:return
	var slot: Dictionary=slots[index]
	if float(slot.dead_at)>=0:return
	slot.dead_at=arena.world_time;slot.respawn_at=arena.world_time+float(RULES.data.cooldown_hours)*3600
	clear_operations(actor)
func clear_operations(actor):
	if arena.field_pursuit!=null:arena.field_pursuit.discard(actor.get_instance_id())
	for entry in arena.doors.entries:
		if entry.actor==actor:entry.actor=null;entry.elapsed=0.0;entry.art.queue_redraw()
		if entry.close_after==actor:entry.close_after=null
func placement_issue(index: int) -> String:
	var slot: Dictionary=slots[index]
	if slot.route.size()<2:return "missing original patrol"
	var point: Vector2=slot.route[0];var zone: int=slot.zone
	if not Rect2(Vector2.ZERO,Vector2(arena.floor_sizes[zone])).grow(-7).has_point(point):return "outside map"
	for shape in arena.floor_walls[zone]:
		if shape.grow(7).has_point(point):return "wall or furniture"
	for entry in arena.doors.entries:
		if entry.floor==zone and not entry.open and entry.rect.grow(7).has_point(point):return "closed door"
	for i in range(arena.zombies.size()):
		if i!=index and arena.enemy_floors[i]==zone and arena.zombies[i].health>0 and arena.zombies[i].position.distance_to(point)<14:return "living actor"
	return ""
func replace_actor(index: int):
	var slot: Dictionary=slots[index];var actor=arena.zombies[index]
	clear_operations(actor)
	actor.configure(slot.kind);arena.enemy_floors[index]=slot.zone
	actor.position=slot.route[0];actor.home=actor.position;actor.velocity=Vector2.ZERO
	actor.patrol_route.configure(slot.route,slot.wait,slot.arrival)
	if slot.get("looped",false):actor.patrol_route.configure_loop(slot.route,slot.pauses)
	actor.state="idle";actor.last_seen=actor.position;actor.search_time=0.0
	actor.facing=slot.facing;actor.attack_direction=slot.facing;actor.timer=0.0
	actor.hit_player=false;actor.flash=0.0;actor.animation_time=0.0
	actor.idle_clock=0.0;actor.patrol_time=0.0;actor.moving_grace=0.0
	actor.visual.modulate=Color.WHITE;actor._update_visual(false);actor.z_index=int(actor.position.y);actor.queue_redraw()
	slot.dead_at=-1.0;slot.respawn_at=-1.0;slot.blocked="";slot.replacements+=1
func settle(retry_blocked:=false):
	if arena.phase=="ended" or arena.get_tree().paused:return
	var changed:=false
	for i in range(slots.size()):
		var slot: Dictionary=slots[i]
		if occupied(int(slot.zone)):continue
		if arena.zombies[i].health>0 or float(slot.respawn_at)<0 or arena.world_time<float(slot.respawn_at):continue
		if slot.blocked!="" and not retry_blocked:continue
		slot.blocked=placement_issue(i)
		if slot.blocked!="":continue
		replace_actor(i);changed=true
	if changed:arena.apply_floor()
func next_boundary() -> float:
	var boundary:=INF
	for slot in slots:
		if occupied(int(slot.zone)):continue
		if float(slot.respawn_at)>arena.world_time:boundary=minf(boundary,float(slot.respawn_at))
	return boundary
func enter():
	settle(true);on_map=true
func leave():
	on_map=false;settle(true)
