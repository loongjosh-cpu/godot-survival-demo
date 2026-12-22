extends SceneTree
## Complete school instance; only staged encounter starting positions differ from the map.
## Current-zone AI and alerted offscreen pursuit keep their normal physics processing.
var arena
var checks:=0
var failures:=0
var cases: Array=[]
var entry: Dictionary
var geometry: String
var stock: String
var identities: Array=[]
var tracked: Array=[]
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func snapshot(label: String):
	var actors: Array=[]
	for actor in tracked:
		var record: Dictionary=arena.field_pursuit.records.get(actor.get_instance_id(),{})
		actors.append({"instance":actor.get_instance_id(),"zone":arena.field_pursuit.zone_of(actor),"position":[actor.position.x,actor.position.y],"state":actor.state,"clue":record.get("clue",-1),"known_zone":record.get("zone",-1),"known_point":str(record.get("point",Vector2.INF))})
	entry.snapshots.append({"label":label,"map_elapsed":arena.map_elapsed,"player_zone":arena.current_floor,"player":[arena.player.position.x,arena.player.position.y],"health":arena.health,"extraction":arena.extraction_elapsed,"phase":arena.phase,"actors":actors})
func setup(label: String):
	seed(11102026)
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;arena.deploy()
	geometry=JSON.stringify(arena.Layout.DATA.data);stock=JSON.stringify(arena.containers);identities=[];tracked=[]
	for actor in arena.zombies:identities.append(actor.get_instance_id())
	entry={"label":label,"snapshots":[],"trace":[],"staging":"Existing entities/player are placed for a specific boundary; no production map edit or enemy removal."}
	await physics_frame
func stage_player(zone: int,point: Vector2):
	arena.cancel_command();arena.current_floor=zone;arena.player.position=point;arena.player.velocity=Vector2.ZERO;arena.apply_floor()
func stage_actor(actor,point: Vector2):
	actor.position=point;actor.velocity=Vector2.ZERO;actor.state="idle";actor.timer=0
func portal(from: int,to: int) -> int:
	for i in range(arena.portals.size()):
		if arena.portals[i].floor==from and arena.portals[i].to==to:return i
	return -1
func swift(zone: int) -> Array:
	var result: Array=[]
	for i in range(arena.zombies.size()):
		if arena.enemy_floors[i]==zone and arena.zombies[i].kind=="swift":result.append(arena.zombies[i])
	return result
func cross(index: int):
	var before: int=arena.current_floor
	var key:=InputEventKey.new();key.physical_keycode=KEY_E;key.pressed=true
	arena._unhandled_input(key)
	check(arena.current_floor==arena.portals[index].to and arena.current_floor!=before,"actual E transition "+str(index))
func frames(count: int):
	for i in range(count):
		await physics_frame
		if i%6==0:
			var sample: Dictionary={"time":arena.map_elapsed,"player_zone":arena.current_floor,"player":[arena.player.position.x,arena.player.position.y],"actors":[]}
			for actor in tracked:sample.actors.append({"zone":arena.field_pursuit.zone_of(actor),"point":[actor.position.x,actor.position.y]})
			entry.trace.append(sample)
func finish():
	var current: Array=[]
	for actor in arena.zombies:current.append(actor.get_instance_id())
	check(current==identities and arena.zombies.size()==71,"same 71 enemy instances "+entry.label)
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and JSON.stringify(arena.containers)==stock,"source geometry/patrols and full stock conserved "+entry.label)
	check(not arena.persistence_enabled,"prototype persistence remains off "+entry.label)
	cases.append(entry.duplicate(true));arena.free();paused=false;await process_frame
func witnessed_and_pause():
	await setup("two witnessed followers and inventory pause")
	var index:=portal(2,3);var p: Dictionary=arena.portals[index];var actors:=swift(2)
	stage_player(2,p.position);arena.mode="walk"
	stage_actor(actors[0],p.position+Vector2(44,0));stage_actor(actors[1],p.position+Vector2(64,0))
	tracked=[actors[0],actors[1]]
	await frames(2)
	check(actors[0].sees_player() and actors[1].sees_player(),"two existing swifts really perceive player before stairs")
	cross(index);snapshot("observed crossing")
	for actor in tracked:check(arena.field_pursuit.records[actor.get_instance_id()].clue==index,"private observed stair clue "+str(actor.get_instance_id()))
	arena.ui.menu_open=true;arena.ui.sync_pause()
	var now: float=arena.world_time;var elapsed: float=arena.map_elapsed;var points: Array=[]
	for actor in arena.zombies:points.append(actor.position)
	await frames(90)
	var frozen:=true
	for i in range(arena.zombies.size()):frozen=frozen and arena.zombies[i].position==points[i]
	check(paused and frozen and arena.world_time==now and arena.map_elapsed==elapsed,"inventory freezes all live/background movement and clocks")
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.mode="run";arena.destination=Vector2(360,336);arena.intent="move"
	await frames(120);snapshot("resumed followers")
	check(arena.field_pursuit.zone_of(actors[0])==3 and arena.field_pursuit.zone_of(actors[1])==3,"both original witnesses migrate under live physics")
	check(actors[0].position.distance_to(actors[1].position)>=13.8,"real followers remain separated after arrival")
	check(arena.field_pursuit.zone_of(actors[2])==2,"unobserving third swift does not share stair knowledge")
	await finish()
func unseen_crossing():
	await setup("unseen crossing retains old regional knowledge")
	var index:=portal(2,3);var p: Dictionary=arena.portals[index];var actor=swift(2)[0]
	stage_player(2,p.position);stage_actor(actor,p.position+Vector2(44,0));tracked=[actor]
	await frames(2)
	var record: Dictionary=arena.field_pursuit.records.get(actor.get_instance_id(),{})
	check(not record.is_empty(),"actual discovery creates knowledge before controlled LOS loss")
	var known: Vector2=record.get("point",Vector2.INF)
	# Controlled LOS-loss fixture: existing pursuer is moved to a valid distant corridor.
	stage_actor(actor,Vector2(1104,744))
	check(not actor.sees_player(),"staged pursuer cannot witness west staircase")
	cross(index);stage_player(3,Vector2(48,1008));snapshot("unseen player in different region")
	var hp: float=arena.health
	await frames(660);snapshot("persistent old-region search after eleven seconds")
	check(arena.field_pursuit.zone_of(actor)==2 and record.get("clue",-1)==-1,"unseen crossing never supplies a stair clue")
	check(record.get("zone",-1)==2 and record.get("point",Vector2.INF)==known,"unknown player position does not rewrite known region/point")
	check(arena.field_pursuit.records.has(actor.get_instance_id()) and actor.state=="search","alerted swift still searches beyond eight seconds")
	check(arena.health==hp,"background search cannot hit across floors")
	await finish()
func crowded_landing():
	await setup("occupied offscreen landing waits then releases")
	var index:=portal(2,3);var p: Dictionary=arena.portals[index];var actor=swift(2)[0]
	stage_player(2,p.position);stage_actor(actor,p.position+Vector2(44,0));tracked=[actor]
	await frames(2);cross(index)
	# Keep target landing offscreen so unalerted blockers stay paused by the actual zone rule.
	stage_player(4,Vector2(48,1008))
	var blockers: Array=[];var origins: Array=[]
	for offset in [Vector2.ZERO,Vector2(24,0),Vector2(-24,0),Vector2(0,24),Vector2(0,-24),Vector2(24,24),Vector2(-24,-24)]:
		var point: Vector2=p.arrival+offset
		if not arena.field_pursuit.point_clear(point,3) or not arena.field_pursuit.line_clear(p.arrival,point,3,true):continue
		for i in range(arena.zombies.size()):
			var candidate=arena.zombies[i]
			if arena.enemy_floors[i]!=3 or candidate in blockers or candidate.position.distance_to(p.arrival)<120:continue
			blockers.append(candidate);origins.append(candidate.position);stage_actor(candidate,point);break
	check(not blockers.is_empty() and arena.field_pursuit.landing_point(3,p.arrival,actor)==Vector2.INF,"all physically valid landing candidates occupied by existing actors")
	await frames(90);snapshot("waiting at occupied destination")
	var record: Dictionary=arena.field_pursuit.records.get(actor.get_instance_id(),{})
	check(arena.field_pursuit.zone_of(actor)==2 and record.get("clue",-1)==index,"crowded destination retains one original actor and pending clue")
	blockers[0].position=origins[0]
	await frames(90);snapshot("one landing slot released")
	check(arena.field_pursuit.zone_of(actor)==3,"releasing one slot allows original pursuer to cross")
	var separated:=true
	for other in blockers:separated=separated and actor.position.distance_to(other.position)>=15.8
	check(separated,"offscreen arrival does not stack on remaining occupants")
	await finish()
func attack_across_floor():
	await setup("attack windup cannot hit through a floor transition")
	var index:=portal(2,3);var p: Dictionary=arena.portals[index];var actor=swift(2)[0]
	stage_player(2,p.position);stage_actor(actor,p.position+Vector2(20,0));tracked=[actor]
	await frames(2)
	check(actor.state=="attack","real AI starts a close-range windup")
	var hp: float=arena.health;cross(index)
	arena.mode="run";arena.destination=Vector2(360,336);arena.intent="move"
	await frames(36);snapshot("complete windup and hit window while player has left floor")
	check(arena.health==hp and arena.field_pursuit.zone_of(actor)==2,"full original windup and hit window cannot deal cross-floor damage")
	await finish()
func normal_actor():
	for i in range(arena.zombies.size()):
		if arena.enemy_floors[i]==0 and arena.zombies[i].kind=="normal":return arena.zombies[i]
	return null
func extraction_hit():
	await setup("real hit resets extraction and surviving re-count completes")
	stage_player(0,arena.exits[0]);arena.mode="walk"
	await frames(132)
	check(arena.extraction_elapsed>2 and arena.phase=="field","real countdown runs before enemy contact")
	var actor=normal_actor();stage_actor(actor,arena.player.position+Vector2(16,0));tracked=[actor]
	var hp: float=arena.health;var hit:=false
	for i in range(90):
		await physics_frame
		if arena.health<hp-1:hit=true;break
	check(hit and arena.hit_stun>0 and arena.extraction_elapsed<=1.0/60+.001,"actual enemy hit clears accumulated extraction time")
	snapshot("first real hit reset")
	arena.ui.menu_open=true;arena.ui.sync_pause();var saved: float=arena.extraction_elapsed
	var enemy_point: Vector2=actor.position;await frames(60)
	check(arena.extraction_elapsed==saved and actor.position==enemy_point,"pause freezes countdown and attacking enemy")
	arena.ui.menu_open=false;arena.ui.sync_pause();arena.select_weapon(1)
	var last_hit: float=arena.map_elapsed;var last_health: float=arena.health
	for frame in range(900):
		await physics_frame
		if arena.health<last_health-1:last_hit=arena.map_elapsed
		last_health=arena.health
		if arena.phase!="field":break
		if actor.health>0 and arena.hit_stun<=0 and arena.attack_time<0 and arena.intent!="enemy":
			arena.cancel_command();arena.target_enemy=actor;arena.intent="enemy"
	snapshot("after real defense and resumed countdown")
	check(actor.health<=0,"existing club attacks resolve nearby threat without deleting actor")
	check(arena.phase=="home" and arena.completed_trips==1,"survivor completes real extraction after countdown restart")
	check(arena.map_elapsed-last_hit>=5-1.0/60-.001,"successful extraction requires five seconds since last significant hit")
	await finish()
func deadline_hit():
	await setup("hit after deadline consumes only qualified countdown")
	stage_player(0,arena.exits[0]);arena.map_elapsed=arena.MAP_LIMIT-.5
	await frames(45)
	check(arena.phase=="field" and arena.map_elapsed>arena.MAP_LIMIT and arena.extraction_eligible,"entry before deadline preserves the original ongoing countdown")
	var actor=normal_actor();stage_actor(actor,arena.player.position+Vector2(16,0));tracked=[actor]
	var hp: float=arena.health;var hit:=false
	for i in range(90):
		await physics_frame
		if arena.health<hp-1 and arena.hit_stun>0:hit=true;break
	check(hit,"real attack interrupts qualified overtime countdown")
	await frames(2);snapshot("deadline exception lost after real hit")
	check(arena.phase=="ended" and arena.completed_trips==0 and not arena.extraction_eligible,"post-deadline interrupted countdown cannot restart or award return")
	await finish()
func verify():
	await witnessed_and_pause();await unseen_crossing();await crowded_landing();await attack_across_floor()
	await extraction_hit();await deadline_hit()
	var file:=FileAccess.open("res://evidence/school-live-boundaries.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"cases":cases,"runtime":"Full 71-actor default school follows ordinary active-zone/offscreen-pursuit rules. Controlled encounter and occupancy staging is fixture-only, not map configuration or a natural playthrough.","source_changed":false},"  "))
	print("SCHOOL LIVE BOUNDARIES: ",checks," checks; failed=",failures);quit(1 if failures else 0)
