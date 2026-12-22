extends Node2D
const Schedule=preload("res://systems/raid_schedule.gd")
const Actor=preload("res://expedition/raid_enemy.gd")
const Sight=preload("res://expedition/school_visibility.gd")
var arena
var enabled:=not OS.get_cmdline_user_args().has("no-auto-raids")
var schedule=Schedule.new()
var actors: Array=[]
var types: Array=[]
var emitted:=0
var blocked_work:=false
var last_event:=""
var last_result: Dictionary={}
var nav_cache: Dictionary={}
var gate_open:=false
var gate_action:=-1.0
var gate_start:=Vector2.ZERO
var turrets: Dictionary={}
func weapon_spec(id: String) -> Dictionary:
	return arena.home_durability.State.RULES.data.weapons[home().stations[id].kind]
func register_turret(id: String):
	turrets[id]={"target":null,"cooldown":0.0,"flash":0.0,"end":Vector2.ZERO}
	var sprite: Sprite2D=home().stations[id].sprite
	var visual=load("res://expedition/"+("railgun_visual.gd" if home().stations[id].kind=="railgun" else "turret_visual.gd")).new();sprite.add_child(visual)
	sprite.self_modulate=Color(1,1,1,0);turrets[id].visual=visual;turrets[id].recoil=0.0
	arena.power.register_load(id,float(weapon_spec(id).idle_watts))
func turret_target(id: String):
	var station: Dictionary=home().stations[id];var origin: Vector2=station.foot.get_center()
	var reach: float=float(weapon_spec(id).range_cells)*24
	var current=turrets[id].target
	if is_instance_valid(current) and current.health>0 and current.raid_floor==station.floor and origin.distance_to(current.position)<=reach and line_clear(origin,current.position,station.floor,id):return current
	var best=null;var distance: float=reach+1
	for actor in actors:
		if actor.health<=0 or actor.raid_floor!=station.floor:continue
		var d: float=origin.distance_to(actor.position)
		if d<distance and d<=reach and line_clear(origin,actor.position,station.floor,id):best=actor;distance=d
	return best
func prepare_turrets():
	for id in turrets:
		if home().stations[id].get("destroyed",false):continue
		turrets[id].target=turret_target(id) if schedule.stage=="battle" else null
		var key: String="load_"+id
		if arena.power.loads.has(key):arena.power.loads[key].watts=float(weapon_spec(id).firing_watts) if turrets[id].target!=null else float(weapon_spec(id).idle_watts)
		if schedule.stage!="battle":update_turret_visual(id,0)
func advance_turrets(dt: float):
	for id in turrets:
		var state: Dictionary=turrets[id]
		state.flash=maxf(0,state.flash-dt);state.cooldown=maxf(0,state.cooldown-dt)
		state.recoil=maxf(0,float(state.recoil)-dt/0.18)
		if home().stations[id].get("destroyed",false) or not arena.power.powered(id):update_turret_visual(id,dt);continue
		var target=turret_target(id);state.target=target
		if target==null or state.cooldown>0.0000001:update_turret_visual(id,dt);continue
		state.cooldown=1.0/float(weapon_spec(id).shots_per_second);state.flash=0.09;state.end=target.position
		state.recoil=1.0;update_turret_visual(id,dt,true)
		target.receive_hit(float(weapon_spec(id).damage),home().stations[id].position.direction_to(target.position),0)
func update_turret_visual(id: String,dt: float,shot:=false):
	var state: Dictionary=turrets[id];var visual=state.visual
	visual.powered=arena.power.powered(id)
	if visual.powered and is_instance_valid(state.target) and state.target.health>0:
		var local: Vector2=visual.to_local(state.target.position-Vector2(0,15))-visual.PIVOT
		visual.aim=local.angle() if shot else lerp_angle(visual.aim,local.angle(),minf(1,dt*14))
	visual.recoil=state.recoil;visual.flash=state.flash
	visual.has_tracer=state.flash>0
	visual.endpoint=visual.to_local(state.end-Vector2(0,15));visual.queue_redraw()
func home():return arena.home_site
func _ready():
	arena.home_durability.ledger.register("gate","wood_gate",true,-1,true)
	home().stations.gate.health=250.0;home().stations.gate.max_health=250.0
func next_boundary(now: float,limit: float) -> float:
	if not enabled or not schedule.configured():return limit
	if schedule.stage=="battle":return minf(limit,now+minf(1.0/30.0,360-schedule.elapsed)*36.0)
	return minf(limit,schedule.next_event())
func sync(now: float):
	if not enabled:return
	if not schedule.configured():return
	if not schedule.due(now):return
	last_event=schedule.cross_event();blocked_work=true
	arena.stop_sleep();arena.cancel_command()
	if last_event=="battle":start_battle();return
	arena.message("尸群预警 · 第%d日18:00来袭 · 规模%s" % [int((Schedule.FIRST+schedule.index*Schedule.INTERVAL)/86400)+1,schedule.size_label()] if last_event=="warning" else "尸群封锁 · 禁止新外出，仍可在家准备和休息")
func sound_count() -> int:
	var count:=0
	for station in home().stations.values():
		if station.get("kind","")=="soundwall" and not station.get("build_site",false) and not station.get("maintenance",false) and not station.get("destroyed",false):count+=1
	return mini(4,count)
func departure_blocked() -> bool:return schedule.blocked_departure()
func start_battle():
	schedule.start(sound_count());types=schedule.mixed_enemy_types(schedule.plan.reduce(func(a,b):return a+b,0));emitted=0;last_result={}
	arena.home_durability.begin_battle();nav_cache.clear();spawn_batch(schedule.tick(0));refresh()
func spawn_batch(count: int):
	for i in range(count):
		var actor=Actor.new();actor.arena=arena;actor.controller=self;actor.kind=types[emitted];actor.raid_floor=0
		actor.position=home().RAID_ORIGIN+Vector2((emitted%4)*24,int(emitted/4)%2*24);actor.home=actor.position;actor.search_time=0
		add_child(actor);actor.set_physics_process(false);actor.z_as_relative=false;actors.append(actor);arena.zombies.append(actor)
		if arena.get("enemy_floors")!=null:arena.enemy_floors.append(-99)
		emitted+=1
func advance(seconds: float):
	if not enabled or schedule.stage!="battle" or get_tree().paused:return
	var remaining:=maxf(0,seconds/36.0)
	while remaining>0.0000001 and schedule.stage=="battle" and arena.phase!="ended":
		var dt:=minf(remaining,1.0/30.0);remaining-=dt
		advance_turrets(dt)
		if arena.fire_defense!=null:arena.fire_defense.advance(dt,true)
		for actor in actors:
			actor.simulate(dt)
			if arena.phase=="ended":break
		spawn_batch(schedule.tick(dt));advance_gate(dt)
		var alive:=0
		for actor in actors:
			if actor.health>0:alive+=1
		if arena.phase=="ended" or schedule.may_finish(alive):
			last_result=arena.home_durability.finish_battle(schedule.entered==schedule.plan.size(),alive,schedule.elapsed)
			cleanup();schedule.finish();break
	refresh();queue_redraw()
func cleanup():
	if arena.fire_defense!=null:arena.fire_defense.end_battle()
	for actor in actors:
		var index: int=arena.zombies.find(actor)
		if index>=0:
			arena.zombies.remove_at(index)
			if arena.get("enemy_floors")!=null:arena.enemy_floors.remove_at(index)
		arena.hit_targets.erase(actor)
		if arena.target_enemy==actor:arena.target_enemy=null;arena.intent=""
		actor.collision_layer=0;actor.hide();actor.queue_free()
	actors.clear();gate_action=-1
	for id in turrets:
		var state: Dictionary=turrets[id];state.target=null;state.flash=0;state.cooldown=0;state.recoil=0;update_turret_visual(id,0)
	prepare_turrets()
func refresh():
	for actor in actors:
		var showing: bool=player_here(actor.raid_floor) and actor.health>0 and arena.phase!="ended"
		actor.visible=showing;actor.collision_layer=4 if showing else 0;actor.collision_mask=0;actor.set_physics_process(false)
func player_here(floor_index: int) -> bool:return arena.phase=="home" and home().level==floor_index
func obstacles(floor_index: int,ignore: String="") -> Array:
	var result: Array=home().structure(floor_index)
	for station in home().stations.values():
		if station.id==ignore or station.floor!=floor_index or not station.get("enabled",true) or station.get("no_collision",false):continue
		result.append(station.foot)
	return result
func line_clear(a: Vector2,b: Vector2,floor_index: int,ignore: String="") -> bool:
	for rect in obstacles(floor_index,ignore):
		if Sight.intersects(rect,a,b):return false
	return true
func target_for(actor,delta: float) -> Dictionary:
	var detects: bool=player_here(actor.raid_floor) and arena.health>0 and actor.position.distance_to(arena.player.position)<=arena.aggro_radius() and line_clear(actor.position,arena.player.position,actor.raid_floor)
	if detects:actor.last_seen=arena.player.position;actor.memory_floor=actor.raid_floor;actor.search_time=8
	else:actor.search_time=maxf(0,actor.search_time-delta)
	if not detects and arena.traps!=null:
		var lure: Dictionary=arena.traps.lure_target(actor.position,"home",actor.raid_floor)
		if not lure.is_empty():
			if actor.state=="attack" and not actor.attack_goal.is_empty():return actor.attack_goal.duplicate()
			return lure
	if actor.search_time>0 and actor.memory_floor==actor.raid_floor and player_here(actor.raid_floor) and line_clear(actor.position,arena.player.position,actor.raid_floor):actor.last_seen=arena.player.position
	# Keep eight-second memory, but do not attack an empty remembered location.
	# Fresh detection always preempts the facility objective immediately.
	var confirmed: bool=player_here(actor.memory_floor) and actor.memory_floor==actor.raid_floor and line_clear(actor.position,arena.player.position,actor.raid_floor)
	if not detects:
		var objective: Vector2=actor.last_seen if actor.search_time>0 else home().stations.gate.foot.get_center() if not home().inside_home(actor.position) else home().stations.workbench.position
		var blocker: Dictionary={};var nearest:=INF
		for id in home().stations:
			var station: Dictionary=home().stations[id]
			if not arena.home_durability.ledger.assets.has(id) or station.get("no_collision",false) or station.get("destroyed",false) or station.get("build_site",false) or not station.get("enabled",true) or station.floor!=actor.raid_floor:continue
			var edge: Vector2=actor.position.clamp(station.foot.position,station.foot.end)
			var distance: float=actor.position.distance_to(edge)
			if distance<nearest and distance<=float(actor.stats.start)+2 and Sight.intersects(station.foot.grow(7),actor.position,objective) and line_clear(actor.position,edge,actor.raid_floor,id):
				nearest=distance;blocker={"id":id,"floor":station.floor,"point":edge}
		if not blocker.is_empty():return blocker
	if actor.search_time>0 and (confirmed or actor.memory_floor!=actor.raid_floor or actor.position.distance_to(actor.last_seen)>float(actor.stats.start)+2):
		return {"id":"player","floor":actor.memory_floor,"point":actor.last_seen}
	var gate: Dictionary=home().stations.gate
	if actor.raid_floor==0 and not home().inside_home(actor.position) and not gate_open and gate.health>0:
		var gate_goal:=facility_target(actor,"gate")
		return gate_goal if not gate_goal.is_empty() else reachable_blocker(actor,gate.foot.get_center())
	if not actor.facility_goal.is_empty():
		var id: String=actor.facility_goal.id
		if home().stations.has(id) and not home().stations[id].get("destroyed",false) and home().stations[id].get("enabled",true) and not goal_taken(actor,actor.facility_goal.get("approach",Vector2.INF)) and approach_reachable(actor,actor.facility_goal.get("approach",Vector2.INF)):
			var cached: Dictionary=actor.facility_goal.duplicate();var foot: Rect2=home().stations[id].foot
			cached.point=actor.position.clamp(foot.position,foot.end)
			return cached
		actor.facility_goal.clear()
	var best: Dictionary={};var distance:=INF
	for id in arena.home_durability.ledger.assets:
		var asset: Dictionary=arena.home_durability.ledger.assets[id]
		if asset.health<=0 or not asset.completed or asset.category not in arena.home_durability.State.RULES.data.internal_categories:continue
		if not home().stations.has(id):continue
		var station: Dictionary=home().stations[id];var point: Vector2=actor.position.clamp(station.foot.position,station.foot.end)
		var score: float=actor.position.distance_to(point)+(1200 if station.floor!=actor.raid_floor else 0)
		if score<distance:
			var candidate: Dictionary=facility_target(actor,id)
			if candidate.is_empty():continue
			distance=score;best=candidate
	if best.is_empty():best=reachable_blocker(actor,home().stations.workbench.position)
	actor.facility_goal=best.duplicate()
	return best
func approach_reachable(actor,point: Vector2) -> bool:
	if not point.is_finite():return false
	if movement_clear(actor.position,point,actor.raid_floor):return true
	var nav=navigation_for(actor.raid_floor);var cell:=Vector2i(point/24);var start:=free_cell(nav,actor.position,true)
	return start.x>=0 and nav.is_in_boundsv(cell) and not nav.is_point_solid(cell) and not nav.get_id_path(start,cell,false).is_empty()
func reachable_blocker(actor,objective: Vector2) -> Dictionary:
	var best: Dictionary={};var score:=INF
	for id in arena.home_durability.ledger.assets:
		var asset: Dictionary=arena.home_durability.ledger.assets[id]
		if asset.health<=0 or not asset.completed or not home().stations.has(id):continue
		var station: Dictionary=home().stations[id]
		if station.floor!=actor.raid_floor or not station.get("enabled",true) or station.get("no_collision",false) or station.get("build_site",false):continue
		var cost: float=actor.position.distance_to(station.foot.get_center())+station.foot.get_center().distance_to(objective)
		if cost>=score:continue
		var candidate:=facility_target(actor,id)
		if not candidate.is_empty():best=candidate;score=cost
	return best
func movement_clear(a: Vector2,b: Vector2,floor_index: int) -> bool:
	for rect in obstacles(floor_index):
		if Sight.intersects(rect.grow(7),a,b):return false
	return true
func navigation_for(floor_index: int):
	if nav_cache.has(floor_index):return nav_cache[floor_index]
	var nav:=AStarGrid2D.new();nav.region=Rect2i(Vector2i.ZERO,home().SIZE/24);nav.cell_size=Vector2(24,24);nav.offset=Vector2(12,12);nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;nav.update()
	for rect in obstacles(floor_index):
		var grown: Rect2=rect.grow(7)
		for x in range(maxi(0,floori(grown.position.x/24)),mini(nav.region.size.x,ceili(grown.end.x/24))):
			for y in range(maxi(0,floori(grown.position.y/24)),mini(nav.region.size.y,ceili(grown.end.y/24))):
				if grown.has_point(Vector2(x*24+12,y*24+12)):nav.set_point_solid(Vector2i(x,y))
	nav.set_meta("floor",floor_index);nav_cache[floor_index]=nav;return nav
func free_cell(nav,point: Vector2,require_clear:=false) -> Vector2i:
	var origin:=Vector2i(point/24);var best:=Vector2i(-1,-1);var distance:=INF
	for x in range(origin.x-3,origin.x+4):
		for y in range(origin.y-3,origin.y+4):
			var cell:=Vector2i(x,y)
			if nav.is_in_boundsv(cell) and not nav.is_point_solid(cell):
				var d: float=point.distance_squared_to(Vector2(cell)*24+Vector2(12,12))
				if d<distance and (not require_clear or movement_clear(point,Vector2(cell)*24+Vector2(12,12),int(nav.get_meta("floor",0)))):distance=d;best=cell
	return best
func movement_factor(actor) -> float:
	for station in home().stations.values():
		if station.get("kind","")=="barbed_wire" and station.floor==actor.raid_floor and station.get("enabled",true) and not station.get("destroyed",false) and not station.get("build_site",false) and station.foot.has_point(actor.position):return 0.5
	return 1.0
func move_actor(actor,goal: Vector2,delta: float):
	var waypoint:=goal
	if not movement_clear(actor.position,goal,actor.raid_floor):
		var nav=navigation_for(actor.raid_floor);var start:=free_cell(nav,actor.position,true);var finish:=free_cell(nav,goal)
		if start.x<0 or finish.x<0:return
		var path: Array=nav.get_id_path(start,finish,true)
		if path.is_empty():return
		waypoint=Vector2(path[0])*24+Vector2(12,12)
		if path.size()>1 and movement_clear(actor.position,Vector2(path[1])*24+Vector2(12,12),actor.raid_floor):waypoint=Vector2(path[1])*24+Vector2(12,12)
	var direction: Vector2=actor.position.direction_to(waypoint)
	var step: float=minf(float(actor.stats.speed)*movement_factor(actor)*delta,actor.position.distance_to(waypoint))
	for heading in [direction,direction.rotated(PI/3),direction.rotated(-PI/3)]:
		var next: Vector2=actor.position+heading*step;var blocked:=false
		for rect in obstacles(actor.raid_floor):
			if rect.grow(7).has_point(next):blocked=true;break
		if not blocked:
			for other in actors:
				if other!=actor and other.health>0 and other.raid_floor==actor.raid_floor and next.distance_to(other.position)<14 and next.distance_to(other.position)<actor.position.distance_to(other.position):blocked=true;break
		if not blocked and player_here(actor.raid_floor) and next.distance_to(arena.player.position)<14:blocked=true
		if not blocked:
			var previous: Vector2=actor.position;actor.position=next
			if arena.traps!=null:arena.traps.scan_actor(actor,"home",actor.raid_floor,previous,next)
			return
func travel_floor(actor,target_floor: int,delta: float):
	var station: Dictionary
	if actor.raid_floor==0:station=home().stations.stairs_up if target_floor==1 else home().stations.stairs_down
	else:station=home().stations["return_"+str(actor.raid_floor)]
	var point: Vector2=actor.position.clamp(station.foot.position,station.foot.end)
	if actor.position.distance_to(point)<=24:actor.raid_floor=station.to;actor.position=station.arrival;actor.target_id="";actor.facility_goal.clear();return
	move_actor(actor,point,delta)
func hit_facility(id: String,damage: float):
	if id=="gate":
		if arena.home_durability.ledger.live and home().stations.gate.health>0 and damage>=home().stations.gate.health and not arena.home_durability.spill_gate_work():return
		var result: Dictionary=arena.home_durability.ledger.damage(id,damage)
		home().stations.gate.health=arena.home_durability.ledger.assets.gate.health
		if result.destroyed:
			arena.survival.sanity=maxf(0,arena.survival.sanity-3);gate_open=true;apply_gate();arena.message("院门被突破 · 保护内部设施")
	else:
		var result: Dictionary=arena.home_durability.hit(id,damage)
		if result.get("destroyed",false):nav_cache.clear()
func begin_gate():
	if home().stations.gate.health<=0:arena.message("院门已被摧毁，需要重建");return
	arena.cancel_command();gate_action=0;gate_start=arena.player.position;arena.message("正在"+("关门" if gate_open else "开门")+" · 1.5秒")
func advance_gate(delta: float):
	if gate_action<0:return
	if not player_here(0) or not home().accessible("gate") or arena.player.position.distance_to(gate_start)>1 or arena.hit_stun>0 or arena.attack_time>=0:gate_action=-1;return
	gate_action+=delta
	if gate_action>=1.5-0.0000001:
		if gate_open and not push_gate_units():
			gate_action=-1;arena.message("门口没有安全落点，暂时保持开启");return
		gate_open=not gate_open;gate_action=-1;apply_gate()
func apply_gate():
	var opened: bool=gate_open or home().stations.gate.health<=0;home().stations.gate.no_collision=opened
	if home().gate_visual!=null:home().gate_visual.visible=not opened
	for body in home().bodies:
		if body.position==home().stations.gate.foot.get_center() and int(body.get_meta("floor"))==0:
			body.set_meta("destroyed",opened);body.collision_layer=1 if not opened and player_here(0) else 0
	nav_cache.clear();home().refresh()
func _draw():
	if not player_here(0) or schedule.stage!="battle":return
	var hp: float=home().stations.gate.health
	if hp>0:
		var point: Vector2=home().GATE_POINT+Vector2(-48,-44)
		draw_rect(Rect2(point,Vector2(96,4)),Color("172520"));draw_rect(Rect2(point,Vector2(96*hp/home().stations.gate.max_health,4)),Color("c69562"))

func push_gate_units() -> bool:
	var gate: Rect2=home().stations.gate.foot;var units: Array=[arena.player]
	for actor in actors:
		if actor.raid_floor==0 and actor.health>0:units.append(actor)
	var moving: Array=[]
	for unit in units:
		if gate.grow(8).has_point(unit.position):moving.append(unit)
	var plan: Array=[]
	for unit in moving:
		var side: float=-1 if unit.position.y<gate.get_center().y else 1
		var found:=false
		for offset in [0,-16,16,-32,32,-48,48,-64,64]:
			var point:=Vector2(clampf(unit.position.x+offset,gate.position.x+9,gate.end.x-9),gate.position.y-9 if side<0 else gate.end.y+9)
			var free:=true
			for rect in obstacles(0,"gate"):
				if rect.grow(7).has_point(point) or Sight.intersects(rect.grow(7),unit.position,point):free=false;break
			if free:
				for other in units:
					if other!=unit and not moving.has(other) and point.distance_to(other.position)<14:free=false;break
			if free:
				for entry in plan:
					if point.distance_to(entry.point)<14:free=false;break
			if free:plan.append({"unit":unit,"point":point});found=true;break
		if not found:return false
	for entry in plan:entry.unit.position=entry.point
	return true


func facility_target(actor,id: String) -> Dictionary:
	var station: Dictionary=home().stations[id];var rect: Rect2=station.foot
	var result: Dictionary={"id":id,"floor":station.floor,"point":actor.position.clamp(rect.position,rect.end)}
	if station.floor!=actor.raid_floor:return result
	var nav=navigation_for(actor.raid_floor);var start:=free_cell(nav,actor.position,true)
	if start.x<0:return {}
	var options: Array=[]
	for x in range(floori(rect.position.x/24)-1,ceili(rect.end.x/24)+2):
		for y in range(floori(rect.position.y/24)-1,ceili(rect.end.y/24)+2):
			var cell:=Vector2i(x,y)
			if not nav.is_in_boundsv(cell) or nav.is_point_solid(cell):continue
			var point:=Vector2(cell)*24+Vector2(12,12)
			var edge: Vector2=point.clamp(rect.position,rect.end)
			if point.distance_to(edge)>float(actor.stats.start)+2 or not line_clear(point,edge,actor.raid_floor,id):continue
			options.append({"cell":cell,"point":point,"distance":actor.position.distance_squared_to(point)})
	options.sort_custom(func(a,b):return a.distance<b.distance)
	for option in options:
		if goal_taken(actor,option.point):continue
		if not nav.get_id_path(start,option.cell,false).is_empty():
			result.approach=option.point;return result
	return {}

func goal_taken(actor,point: Vector2) -> bool:
	if not point.is_finite():return false
	for other in actors:
		if other==actor or other.health<=0 or other.raid_floor!=actor.raid_floor:continue
		if other.position.distance_to(point)<14:return true
		if point.distance_to(other.reserved_approach)<14:return true
		if not other.facility_goal.is_empty() and other.target_id==str(other.facility_goal.id) and point.distance_to(other.facility_goal.get("approach",Vector2.INF))<14:return true
	return false
