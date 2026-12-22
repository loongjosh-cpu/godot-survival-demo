extends SceneTree
var arena
var brain
var enemy
var ordinary
var checks:=0
var failures:=0
var snapshots: Array=[]
func _initialize():call_deferred("verify")
func check(value: bool,title: String):
	checks+=1
	if not value:failures+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)
func freeze():
	for actor in arena.zombies:actor.set_physics_process(false)
func set_zone(zone: int):
	arena.current_floor=zone;arena.apply_floor();freeze()
func reset_actor(zone: int,point: Vector2):
	brain.clear();arena.traps.lures.clear();enemy.health=40;enemy.position=point;enemy.state="idle";enemy.timer=0.0;enemy.velocity=Vector2.ZERO
	arena.enemy_floors[arena.zombies.find(enemy)]=zone
	set_zone(zone)
	for door in arena.doors.entries:door.open=true;door.actor=null;door.close_after=null
	arena.apply_geometry()
func record() -> Dictionary:return brain.records.get(enemy.get_instance_id(),{})
func snapshot(title: String):
	var evidence: Dictionary=record();var points: Array=[]
	for point in evidence.points:points.append([point.x,point.y])
	snapshots.append({"title":title,"enemy_zone":brain.zone_of(enemy),"enemy":[enemy.position.x,enemy.position.y],"last_known_zone":evidence.zone,"last_known":[evidence.point.x,evidence.point.y],"search_points":points,"player_zone":arena.current_floor,"player":[arena.player.position.x,arena.player.position.y]})
func stair(from: int,to: int) -> int:
	for i in range(arena.portals.size()):
		if arena.portals[i].floor==from and arena.portals[i].to==to:return i
	return -1
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy()
	brain=arena.field_pursuit;brain.set_physics_process(false);freeze()
	for actor in arena.zombies:
		if actor.kind=="swift" and enemy==null:enemy=actor
		elif actor.kind=="normal" and ordinary==null:ordinary=actor
		actor.health=0
	arena.health=100;arena.mode="walk";ordinary.health=60
	reset_actor(1,Vector2(480,360));arena.player.position=Vector2(520,360)
	check(enemy.sees_player(),"same-zone real radius and LOS detect the player")
	enemy._physics_process(.016)
	check(not record().is_empty() and enemy.state=="chase","first real detection creates sticky instance knowledge")
	var seen: Vector2=record().point
	arena.player.position=Vector2(1400,940);enemy._physics_process(20.0)
	check(enemy.state=="search" and enemy.search_time>0,"20 seconds without sight does not return swift to patrol")
	check(record().point==seen and enemy.last_seen==seen,"hidden player movement does not update remembered point")
	enemy.position=seen;brain.update_memory(enemy,.016)
	check(record().points.size()>1 and enemy.state=="search","arriving at last point starts bounded regional search")
	var regional: Array=record().points.duplicate()
	arena.player.position=Vector2(1200,192);brain.update_memory(enemy,.016)
	check(record().point==seen and record().points==regional,"later unseen coordinates cannot reshape the search region")
	var cursor: int=record().cursor
	enemy.position=record().points[cursor];brain.update_memory(enemy,.016)
	check(record().cursor!=cursor,"region search advances to another room or corridor point")
	# Even a direct unoccluded line outside detection radius is not new information.
	reset_actor(1,Vector2(480,360));arena.player.position=Vector2(520,360);brain.update_memory(enemy,.01);seen=record().point
	arena.player.position=Vector2(800,360)
	check(arena.clear_line(enemy.position,arena.player.position) and not enemy.sees_player(),"fixture is visible geometry but outside real detection radius")
	brain.update_memory(enemy,.01)
	check(record().point==seen,"clear ray alone does not provide out-of-range precision tracking")
	arena.player.position=Vector2(500,360);brain.update_memory(enemy,.01)
	check(record().point==arena.player.position and enemy.state=="chase","actual rediscovery refreshes knowledge")
	# Existing lure changes movement priority, not the remembered evidence.
	arena.player.position=Vector2(1400,940);var evidence: Vector2=record().point
	var uid: int=arena.traps.add_lure(Vector2(540,360),"field",1)
	brain.update_memory(enemy,.1);enemy._physics_process(.016)
	check(record().point==evidence and enemy.velocity.x>0,"lure draws the real actor while evidence stays intact")
	arena.traps.lures.erase(uid);brain.update_memory(enemy,.1)
	check(not record().is_empty() and enemy.state=="search" and record().point==evidence,"expired lure resumes persistent search without clearing hate")
	# Ordinary enemy still has the old finite memory, never this registry.
	ordinary.position=Vector2(480,360);ordinary.state="search";ordinary.search_time=.1;ordinary.home=ordinary.position
	ordinary._physics_process(.2)
	check(not brain.records.has(ordinary.get_instance_id()) and ordinary.search_time==0,"ordinary enemies retain finite eight-second memory policy")
	# Crossing knowledge must be witnessed, even for an already alerted enemy.
	var portal_index:=stair(1,2);var portal: Dictionary=arena.portals[portal_index]
	reset_actor(1,portal.position+Vector2(50,0));arena.player.position=portal.position
	brain.update_memory(enemy,.01);var instance: int=enemy.get_instance_id();var count: int=arena.zombies.size()
	check(arena.transition_portal(portal_index),"player uses actual staircase")
	freeze();check(record().clue==portal_index and record().zone==1,"observer retains only the staircase it witnessed")
	arena.player.position=Vector2(1400,940)
	for i in range(120):brain._physics_process(1.0/60.0)
	await process_frame;freeze()
	check(brain.zone_of(enemy)==2 and enemy.get_instance_id()==instance and arena.zombies.size()==count,"same unique actor follows real staircase from offscreen")
	check(record().point==portal.arrival and record().point!=arena.player.position,"arrival knowledge is the witnessed landing, not current hidden player")
	check(enemy.position.distance_to(portal.arrival)<=120,"stair follower arrives locally instead of teleporting to player")
	check(enemy.collision_layer==4 and enemy.visible,"arrival activates actor only in its actual player zone")
	snapshot("witnessed stair arrival")
	# Unwitnessed second staircase must not become a supernatural breadcrumb.
	var next_index:=stair(2,3)
	arena.player.position=arena.portals[next_index].position
	enemy.position=Vector2(1300,900)
	check(not enemy.sees_player(),"second crossing is outside observed evidence")
	check(arena.transition_portal(next_index),"player crosses a second staircase unseen")
	freeze();check(record().clue==-1,"unseen crossing creates no staircase clue")
	for i in range(600):brain._physics_process(1.0/60.0)
	await process_frame;freeze()
	check(brain.zone_of(enemy)==2 and not enemy.visible and enemy.collision_layer==0,"lost follower keeps searching old zone without hidden-zone attacks")
	check(record().point==portal.arrival,"offscreen searching never reads new player coordinates")
	for i in range(1200):brain._physics_process(1.0/60.0)
	snapshot("unseen next crossing keeps old evidence")
	var bounded: Array=brain.search_points(2,Vector2(800,300));var scoped:=true
	for point in bounded:
		if not Rect2(384,-1,1153,410).has_point(point):scoped=false;printerr("OUTSIDE SEARCH: ",point)
	check(scoped and bounded.size()>4,"room search includes direct neighbor but not arbitrary distant classrooms")
	# Pause guards must cover explicit controller calls as well as inherited process mode.
	var position_before: Vector2=enemy.position;var snapshot: String=JSON.stringify(record().points);cursor=record().cursor
	arena.ui.menu_open=true;arena.ui.sync_pause();brain._physics_process(10);enemy._physics_process(10)
	check(enemy.position==position_before and record().cursor==cursor and JSON.stringify(record().points)==snapshot,"inventory freezes offscreen movement and search progress")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	# Offscreen doors still cost 1.5 real simulation seconds; no collision-context swap.
	reset_actor(1,Vector2(480,360));arena.player.position=Vector2(520,360);brain.update_memory(enemy,.01)
	var door_index: int=-1
	for i in range(arena.doors.entries.size()):
		if arena.doors.entries[i].floor==1:door_index=i;break
	var door: Dictionary=arena.doors.entries[door_index];door.open=false;enemy.position=door.rect.get_center()+Vector2(0,24)
	var remembered: Dictionary=record();remembered.door=door_index;remembered.door_time=0.0;brain.claims[door_index]=enemy.get_instance_id()
	set_zone(2);arena.player.position=Vector2(1400,940)
	brain._physics_process(1.0);check(not door.open,"offscreen opening cannot skip approved operation duration")
	brain._physics_process(.5);check(door.open and remembered.door==-1,"offscreen door commits once after 1.5 seconds")
	check(arena.current_floor==2,"background AI never swaps player geometry context")
	# Returning to this floor hands a partial operation back to the real door actor.
	door.open=false;enemy.position=door.rect.get_center()+Vector2(0,24)
	remembered.door=door_index;remembered.door_time=.75;remembered.closing=false;brain.claims[door_index]=enemy.get_instance_id()
	set_zone(1);arena.player.position=Vector2(1400,940);brain.update_memory(enemy,.01)
	check(door.actor==enemy and is_equal_approx(door.elapsed,.75) and remembered.door==-1,"partial background door operation resumes in visible real door")
	door.elapsed=.6;door.closing=false
	arena.player.position=arena.portals[portal_index].position
	check(arena.transition_portal(portal_index),"player may leave while unseen pursuer is operating a door")
	freeze()
	check(remembered.door==door_index and is_equal_approx(remembered.door_time,.6) and door.actor==null,"visible-to-background handoff preserves elapsed door work")
	brain._physics_process(.9)
	check(door.open and remembered.door==-1,"transferred door uses remaining duration rather than restarting")
	door.actor=null;door.open=true;remembered.close_after=-1
	set_zone(2)
	# An ongoing attack finishes harmlessly while its target is on another floor.
	enemy.state="attack";enemy.timer=0;var hp: float=arena.health
	brain._physics_process(.1)
	check(enemy.state=="attack" and arena.health==hp,"offscreen windup is not an invisible cross-zone hit")
	brain._physics_process(2.0)
	check(enemy.state=="search" and arena.health==hp,"offscreen attack recovery returns to search without damage")
	# A blocked landing waits with one actor instead of stacking or cloning.
	reset_actor(1,portal.position);arena.player.position=portal.position+Vector2(40,0);brain.update_memory(enemy,.01)
	brain.record_crossing(portal_index,[enemy]);set_zone(2);arena.player.position=Vector2(1400,940)
	var blockers: Array=[];var offsets: Array=[Vector2.ZERO,Vector2(24,0),Vector2(-24,0),Vector2(0,24),Vector2(0,-24),Vector2(24,24),Vector2(-24,-24)]
	for actor in arena.zombies:
		if actor==enemy:continue
		var offset: Vector2=offsets[blockers.size()];actor.health=60;actor.position=portal.arrival+offset;arena.enemy_floors[arena.zombies.find(actor)]=2;blockers.append(actor)
		if blockers.size()==offsets.size():break
	brain.after_step(enemy)
	check(brain.zone_of(enemy)==1 and record().clue==portal_index and arena.zombies.size()==count,"fully occupied landing retains pending clue without duplication")
	blockers[0].health=0;brain.after_step(enemy);await process_frame;freeze()
	check(brain.zone_of(enemy)==2 and enemy.get_instance_id()==instance,"freeing one landing permits the original actor to cross")
	for actor in blockers:actor.health=0
	# A second agent cannot steal an operation already owned by another instance.
	reset_actor(1,Vector2(480,360));arena.player.position=Vector2(520,360);brain.update_memory(enemy,.01)
	remembered=record();enemy.position=door.rect.get_center()+Vector2(0,24);door.open=false
	ordinary.health=60;ordinary.position=enemy.position+Vector2(24,0);arena.enemy_floors[arena.zombies.find(ordinary)]=1
	door.actor=ordinary;door.elapsed=.4
	remembered.door=door_index;remembered.door_time=1.2;brain.claims[door_index]=enemy.get_instance_id()
	brain.update_memory(enemy,.01)
	check(door.actor==ordinary and is_equal_approx(door.elapsed,.4) and not brain.claims.has(door_index),"visible handoff cannot overwrite another actor's door transaction")
	door.actor=null;ordinary.health=0;door.open=true;remembered.close_after=-1;set_zone(2)
	# Background closing remains timed and refuses to close on a unit.
	enemy.position=door.rect.get_center()+Vector2(0,24)
	remembered.door=door_index;remembered.door_time=0;remembered.closing=true;brain.claims[door_index]=enemy.get_instance_id()
	brain._physics_process(.75);check(door.open,"background close also retains the approved operation duration")
	brain._physics_process(.75);check(not door.open,"unoccupied background doorway closes after full duration")
	door.open=true;ordinary.health=60;ordinary.position=door.rect.get_center()
	remembered.door=door_index;remembered.door_time=1.4;remembered.closing=true;brain.claims[door_index]=enemy.get_instance_id()
	brain._physics_process(.2)
	check(door.open and remembered.door==-1,"automatic background close yields to doorway occupant")
	ordinary.health=0;remembered.close_after=-1
	# Offscreen movement uses the existing swept mine path.
	enemy.position=Vector2(480,360);remembered.point=Vector2(600,360);remembered.points=[];remembered.clue=-1
	var mine: int=arena.traps.add_mine(Vector2(528,360),"field",1);arena.traps.mines[mine].arming=0
	for i in range(90):brain._physics_process(1.0/60.0)
	check(enemy.health==0 and not arena.traps.mines.has(mine),"background search triggers real mine and kills same actor")
	brain._physics_process(.1);check(not brain.records.has(instance),"dead actor loses pursuit registry without respawning")
	# Two alerted actors do not share observed stair knowledge.
	reset_actor(1,portal.position+Vector2(40,0));arena.player.position=portal.position;brain.update_memory(enemy,.01)
	var second
	for actor in arena.zombies:
		if actor!=enemy and actor.kind=="swift":second=actor;break
	second.health=40;second.position=Vector2(1400,940);arena.enemy_floors[arena.zombies.find(second)]=1
	var separate: Dictionary=brain.remember(second,Vector2(1400,900),1)
	check(arena.transition_portal(portal_index),"one of two alerted actors witnesses actual staircase use")
	freeze()
	check(record().clue==portal_index and separate.clue==-1 and separate.point==Vector2(1400,900),"witnessed clues remain private to the observing enemy")
	reset_actor(1,portal.position+Vector2(40,0));arena.player.position=portal.position
	second.health=40;second.position=portal.position+Vector2(60,0);second.state="idle";arena.enemy_floors[arena.zombies.find(second)]=1
	brain.update_memory(enemy,.01);brain.update_memory(second,.01)
	var second_instance: int=second.get_instance_id()
	check(arena.transition_portal(portal_index) and brain.records[instance].clue==portal_index and brain.records[second_instance].clue==portal_index,"two actual observers independently retain the same witnessed crossing")
	freeze();arena.player.position=Vector2(1400,940)
	for i in range(120):brain._physics_process(1.0/60.0)
	await process_frame;freeze()
	check(brain.zone_of(enemy)==2 and brain.zone_of(second)==2 and enemy.position.distance_to(second.position)>=14 and arena.zombies.size()==count,"multiple pursuers share a stair without overlap or extra instances")
	# Leaving the whole map clears pursuit, not the enemies or loot.
	reset_actor(1,Vector2(480,360));arena.player.position=Vector2(520,360);brain.update_memory(enemy,.01)
	var loot: String=JSON.stringify(arena.containers)
	arena.set_phase("home")
	check(brain.records.is_empty() and brain.claims.is_empty(),"leaving school clears sticky knowledge and door claims")
	check(arena.zombies.size()==count and enemy.get_instance_id()==instance and JSON.stringify(arena.containers)==loot,"leaving neither duplicates enemies nor refreshes resources")
	check(enemy.home==enemy.position and enemy.state=="idle","cleared migrant keeps local patrol rather than old-floor coordinates")
	arena.set_phase("field");reset_actor(1,Vector2(480,360));arena.player.position=Vector2(520,360);brain.update_memory(enemy,.01)
	arena.health=0;brain._physics_process(.1)
	check(brain.records.is_empty() and brain.claims.is_empty(),"player death terminates persistent pursuit without more attacks")
	arena.free();paused=false;await process_frame
	var file:=FileAccess.open("res://evidence/pursuit-knowledge.json",FileAccess.WRITE);file.store_string(JSON.stringify(snapshots,"\t"));file.close()
	print("SCHOOL PURSUIT: ",checks," checks; failed=",failures);quit(1 if failures else 0)
