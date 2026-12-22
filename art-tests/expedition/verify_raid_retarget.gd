extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();start_first();var raid=arena.raids;var actor=raid.actors[0]
	raid.hit_facility("gate",250);actor.position=Vector2(600,1000);actor.last_seen=actor.position;actor.search_time=7;actor.memory_floor=0;arena.player.position=Vector2(600,900)
	check(not raid.line_clear(actor.position,arena.player.position,0),"fixture puts player behind house wall")
	var target: Dictionary=raid.target_for(actor,0.1)
	check(not target.is_empty() and target.id!="player" and actor.search_time>0,"arriving at empty last-seen point falls back to facility while keeping memory")
	arena.player.position=Vector2(620,1000);target=raid.target_for(actor,0.1)
	check(target.id=="player" and actor.search_time==8,"fresh player detection immediately preempts facility and refreshes eight seconds")
	arena.set_phase("field")
	for unit in raid.actors:unit.position=Vector2(900,700);unit.search_time=0;unit.facility_goal.clear();unit.target_id=""
	var first: Dictionary=raid.target_for(raid.actors[0],0);raid.actors[0].target_id=str(first.id)
	var second: Dictionary=raid.target_for(raid.actors[1],0)
	check(first.has("approach") and second.has("approach") and first.approach.distance_to(second.approach)>=14,"facility attackers choose separate reachable attack positions")
	var nav=raid.navigation_for(0);var cell:=Vector2i(first.approach/24)
	check(not nav.is_point_solid(cell),"attack approach is a walkable cell rather than inside facility collision")
	for i in range(360):
		for unit in raid.actors:unit.simulate(1.0/30.0)
	var sum:=0.0
	for id in ["bed","workbench","storage"]:sum+=arena.home_site.stations[id].health
	check(sum<450,"without a player target enemies actively reach and damage facilities")
	arena.set_phase("home");arena.player.position=Vector2(900,700);arena.health=100
	var fx=arena.combat_feedback
	for weapon in arena.WEAPONS:
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			arena.attack_weapon=weapon.duplicate();arena.attack_direction=direction;arena.attack_time=float(weapon.wind)+0.02;arena._update_sprite();var idle=arena.sprite.texture;fx.tick(0)
			check(fx.pose_frame>=0 and arena.sprite.texture!=idle and fx.swish.visible,"home defense pose and trail visible "+str(weapon.name)+str(direction))
	arena.attack_time=-1;arena._update_sprite();fx.tick(0);check(fx.pose_frame==-1 and not fx.swish.visible,"home attack finishes back at idle")
	arena.free();paused=false;await process_frame;print("RAID RETARGET: ",checks," checks; failed=",failed);quit(1 if failed else 0)
