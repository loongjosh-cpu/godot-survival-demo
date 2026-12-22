extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func verify():
	arena=load("res://expedition/expedition_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;arena.ui.menu_open=false;arena.ui.sync_pause();arena.select_field_map("hospital");arena.deploy()
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false)
	var movement: Dictionary={}
	for zone in [9,10,11]:
		arena.current_floor=zone;arena.player.position=Vector2(-1000,-1000);arena.apply_floor()
		var starts: Dictionary={};var distance: Dictionary={};var last: Dictionary={}
		for i in range(71,143):
			if arena.enemy_floors[i]==zone:
				starts[i]=arena.zombies[i].position;last[i]=starts[i];distance[i]=0.0
		for frame in range(900):
			await physics_frame
			for i in starts:
				distance[i]+=last[i].distance_to(arena.zombies[i].position);last[i]=arena.zombies[i].position
		var immobile: Array=[]
		for i in distance:
			if distance[i]<24:
				immobile.append(i)
				var e=arena.zombies[i]
				printerr("STUCK "+str(i)+" pos="+str(e.position)+" cursor="+str(e.patrol_route.cursor)+" target="+str(e.patrol_route.points[e.patrol_route.cursor])+" door="+str(arena.doors.operation(e))+" velocity="+str(e.velocity))
		movement[str(zone)]={"actors":starts.size(),"immobile":immobile,"distance":distance}
		check(immobile.is_empty(),"all real patrol actors move on hospital zone "+str(zone)+" / stuck "+str(immobile))
	# Real LOS must create the runner's clue before any cross-floor movement.
	arena.doors.set_physics_process(false)
	for e in arena.zombies:e.health=0;e.set_physics_process(false)
	var enemy
	for i in range(71,143):
		if arena.zombies[i].kind=="swift":enemy=arena.zombies[i];break
	var index: int=arena.zombies.find(enemy);var portal_index:=-1
	for i in range(28,arena.portals.size()):
		if arena.portals[i].floor==9 and arena.portals[i].to==10 and arena.portals[i].name.begins_with("C"):portal_index=i;break
	var portal: Dictionary=arena.portals[portal_index]
	arena.current_floor=9;arena.enemy_floors[index]=9;enemy.configure("swift");enemy.state="idle"
	arena.player.position=portal.position;enemy.position=portal.position+Vector2(20,0);arena.mode="walk";arena.apply_floor()
	for e in arena.zombies:e.set_physics_process(false)
	check(enemy.sees_player(),"hospital runner acquires target through actual local LOS")
	arena.field_pursuit.update_memory(enemy,.016)
	check(arena.transition_portal(portal_index),"player uses real hospital stair with runner observing")
	for e in arena.zombies:e.set_physics_process(false)
	var record: Dictionary=arena.field_pursuit.records.get(enemy.get_instance_id(),{})
	check(not record.is_empty() and record.clue==portal_index,"observed hospital stair retained as finite clue")
	arena.player.position=Vector2(2160,552)
	for t in range(120):
		arena.field_pursuit._physics_process(.1)
		if arena.enemy_floors[index]==10:break
	check(arena.enemy_floors[index]==10,"same runner follows actual hospital stair to target floor")
	var seen: Vector2=record.point
	arena.player.position=Vector2(1000,1700);arena.field_pursuit.update_memory(enemy,20)
	check(record.point==seen and enemy.state=="search","unseen hospital movement does not become omniscient tracking")
	var result:={"checks":checks,"failed":failures,"patrol_15_second_samples":movement}
	var file:=FileAccess.open("res://evidence/hospital-motion.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"))
	print("HOSPITAL MOTION "+str(checks)+" checks / "+str(failures)+" failed");quit(1 if failures else 0)
