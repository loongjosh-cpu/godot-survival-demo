extends "res://combat/zombie.gd"
var raid_floor:=0
var memory_floor:=0
var controller
var target_id:=""
var facility_goal: Dictionary={}
var reserved_approach:=Vector2.INF
var attack_goal: Dictionary={}
func _physics_process(_delta: float):pass
func simulate(delta: float):
	if health<=0:return
	idle_clock+=delta;flash=maxf(0,flash-delta)
	var target: Dictionary=controller.target_for(self,delta)
	reserved_approach=target.get("approach",Vector2.INF)
	if target.is_empty():return
	if int(target.floor)!=raid_floor:
		state="chase";controller.travel_floor(self,int(target.floor),delta);render_step(false);return
	var point: Vector2=target.point;var distance: float=position.distance_to(point)
	if str(target.id).begins_with("lure:"):
		target_id=str(target.id);state="chase";var old:=position
		if distance>8:controller.move_actor(self,point,delta)
		var moved: float=old.distance_to(position)
		if moved>.001:facing=arena.cardinal(position-old);animation_time+=moved/75.0
		render_step(moved>.001);return
	if target_id!=str(target.id):target_id=str(target.id);state="chase";timer=0;hit_player=false
	if state=="attack":
		var before:=timer;timer+=delta
		if timer>=float(stats.wind) and before<float(stats.wind)+float(stats.active) and not hit_player:
			hit_player=true
			if distance<=float(stats.reach)+7 and controller.line_clear(position,point,raid_floor,target.id):
				if target.id=="player":
					if controller.player_here(raid_floor) and arena.in_sector(position,arena.player.position,attack_direction,float(stats.reach),70,7):arena.receive_zombie_hit(float(stats.damage),kind)
				else:controller.hit_facility(str(target.id),float(stats.damage))
		if timer>=float(stats.wind)+float(stats.active)+float(stats.recover):state="chase"
		render_step(false);return
	if distance<=float(stats.start)+2 and controller.line_clear(position,point,raid_floor,target.id):
		attack_goal=target.duplicate(true)
		state="attack";timer=0;hit_player=false;attack_direction=position.direction_to(point);facing=arena.cardinal(attack_direction);render_step(false);return
	state="chase";var old:=position
	controller.move_actor(self,target.get("approach",point),delta)
	var moved:=old.distance_to(position)
	if moved>0.001:facing=arena.cardinal(position-old);animation_time+=moved/75.0
	render_step(moved>0.001)
func render_step(moving: bool):
	_update_visual(moving);visual.modulate=Color("ffcccc") if flash>0 else Color.WHITE;z_index=int(position.y);queue_redraw()
