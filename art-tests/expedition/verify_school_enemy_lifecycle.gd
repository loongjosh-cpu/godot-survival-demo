extends SceneTree
var arena
var life
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func freeze():
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false)
	for actor in arena.zombies:actor.set_physics_process(false)
func clock(now: float):
	arena.world_time=now;arena.Bag.calendar=now
func clear_others(index: int):
	for i in range(arena.zombies.size()):
		if i!=index:arena.zombies[i].position=Vector2(10000+i*24,10000)
func kill(index: int):
	arena.zombies[index].receive_hit(10000,Vector2.ZERO,0)
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;life=arena.school_enemies;freeze()
	check(life.slots.size()==71 and arena.zombies.size()==71,"captures exactly original population slots")
	var source_geometry: String=JSON.stringify(arena.Layout.DATA.data)
	arena.deploy();freeze();clock(40000)
	var index:=0
	for i in range(life.slots.size()):
		if life.slots[i].kind=="swift":index=i;break
	clear_others(index)
	var enemy=arena.zombies[index];var slot: Dictionary=life.slots[index]
	var instance: int=enemy.get_instance_id();var zone: int=slot.zone;var start: Vector2=slot.route[0]
	check(life.placement_issue(index)=="","original patrol origin fits unchanged geometry")
	arena.enemy_floors[index]=(zone+1)%arena.floor_sizes.size();enemy.position=Vector2(200,200)
	arena.field_pursuit.remember(enemy,Vector2(120,120),arena.enemy_floors[index])
	var door: Dictionary=arena.doors.entries[0];door.actor=enemy;door.elapsed=.8;door.close_after=enemy
	var door_open: bool=door.open
	kill(index)
	check(enemy.health==0 and not enemy.visible and enemy.collision_layer==0,"real lethal hit disables actor")
	check(slot.dead_at==40000 and slot.respawn_at==40000+48*3600,"death establishes exact forty-eight game-hour deadline")
	check(not arena.field_pursuit.records.has(instance) and door.actor==null and door.close_after==null and door.open==door_open,"death releases stale pursuit and door ownership without changing door")
	var due: float=slot.respawn_at
	clock(41000);enemy.receive_hit(1,Vector2.ZERO,0)
	check(slot.respawn_at==due and slot.dead_at==40000,"repeated hits on dead actor cannot restart timer")
	arena.set_phase("home");freeze();clock(due-.001);life.settle()
	check(enemy.health==0,"off-map replacement never occurs before deadline")
	clock(due);paused=true;life.settle()
	check(enemy.health==0 and slot.replacements==0,"paused settlement cannot replace actors")
	paused=false;life.on_map=true;life.settle()
	check(enemy.health==0,"deadline while anywhere in school defers replacement")
	arena.current_floor=(zone+2)%arena.floor_sizes.size();arena.apply_floor();freeze();life.settle()
	check(enemy.health==0,"changing school floors cannot trigger replacement")
	life.on_map=false;life.settle()
	check(enemy.get_instance_id()==instance and enemy.health==enemy.max_health and slot.replacements==1,"reuses one original slot with full original health")
	check(arena.enemy_floors[index]==zone and enemy.position==start and enemy.kind==slot.kind,"migrated death returns to original zone, kind and patrol origin")
	check(enemy.patrol_route.points==slot.route and enemy.patrol_route.cursor==0 and enemy.state=="idle" and enemy.search_time==0,"replacement starts original patrol without pursuit")
	check(enemy.timer==0 and not enemy.hit_player and enemy.velocity==Vector2.ZERO and enemy.flash==0,"old attack, hit, motion and damage flash are reset")
	check(slot.dead_at<0 and slot.respawn_at<0 and not enemy.visible and enemy.collision_layer==0,"deadline consumed once; home has no active school body")
	life.settle();clock(due+10*86400);life.settle()
	check(slot.replacements==1 and arena.zombies.size()==71,"elapsed extra cycles never accumulate extra enemies")
	arena.set_phase("field");arena.current_floor=zone;arena.apply_floor();freeze()
	check(enemy.visible and enemy.collision_layer==4 and enemy.collision_mask==7,"return activates restored same-zone physical enemy")
	# Survivors keep their state; do not award free healing or relocation.
	var survivor=arena.zombies[(index+1)%71];survivor.health-=7
	var survivor_hp: float=survivor.health;var survivor_position: Vector2=survivor.position;var survivor_zone: int=arena.enemy_floors[(index+1)%71]
	arena.set_phase("home");freeze();life.settle(true)
	check(survivor.health==survivor_hp and survivor.position==survivor_position and arena.enemy_floors[(index+1)%71]==survivor_zone,"leaving never heals or relocates a living actor")
	# A new death gets a new clock; occupancy defers instead of displacing occupants.
	clock(2000000);kill(index);var second_due: float=slot.respawn_at
	check(second_due==2000000+48*3600 and second_due!=due,"replacement death starts a fresh independent deadline")
	var block_index: int=(index+1)%71
	arena.enemy_floors[block_index]=zone;survivor.position=start
	clock(second_due);life.settle()
	check(enemy.health==0 and slot.blocked=="living actor" and survivor.position==start,"occupied original point defers without pushing living enemy")
	survivor.position=Vector2(12000,12000);life.settle()
	check(enemy.health==0,"blocked slot waits for next map transition retry")
	life.enter();freeze()
	check(enemy.health==enemy.max_health and slot.replacements==2,"entry retries vacated point once before school is occupied")
	# Wall, furniture and closed doors reject unsafe replacement, independently of occupancy.
	life.leave();freeze();kill(index);clock(slot.respawn_at)
	var obstacle:=Rect2(start-Vector2(6,6),Vector2(12,12));arena.floor_walls[zone].append(obstacle)
	life.settle();check(enemy.health==0 and slot.blocked=="wall or furniture","static obstruction cannot receive a replacement")
	arena.floor_walls[zone].erase(obstacle)
	var saved_floor: int=door.floor;var saved_rect: Rect2=door.rect;var saved_open: bool=door.open
	door.floor=zone;door.rect=obstacle;door.open=false;life.settle(true)
	check(enemy.health==0 and slot.blocked=="closed door","closed door obstruction preserves pending replacement")
	door.floor=saved_floor;door.rect=saved_rect;door.open=saved_open
	life.leave();freeze();check(enemy.health>0 and slot.replacements==3,"leaving retries cleared geometry without duplicating slot")
	# Staggered deaths and the actual shared calendar boundary.
	clear_others(index);clock(3000000);kill(index)
	var other_index: int=(index+2)%71;var other=arena.zombies[other_index]
	clock(3000005);kill(other_index)
	var first_due: float=slot.respawn_at;var other_slot: Dictionary=life.slots[other_index]
	clock(first_due);life.settle()
	check(enemy.health>0 and other.health==0,"death times schedule each actor independently")
	clock(other_slot.respawn_at);life.settle()
	check(other.health>0,"later individual deadline settles separately")
	clear_others(index);clock(4000000);kill(index);clock(slot.respawn_at-10)
	var before: float=arena.world_time;var old_count: int=slot.replacements
	arena.health=100;arena.survival.hunger=100;arena.survival.water=100;arena.survival.energy=100
	var elapsed: float=arena.advance_calendar(15)
	freeze()
	check(is_equal_approx(elapsed,15) and is_equal_approx(arena.world_time,before+15) and slot.replacements==old_count+1,"actual calendar splits at enemy deadline and settles exactly once")
	# All registered kinds and original positions can be restored; no population inflation.
	clear_others(index);clock(5000000)
	for i in range(arena.zombies.size()):kill(i)
	var max_due: float=arena.world_time+48*3600
	clock(max_due);life.settle(true);freeze()
	var all_full:=true;var all_routes:=true
	for i in range(arena.zombies.size()):
		var actor=arena.zombies[i];var original: Dictionary=life.slots[i]
		all_full=all_full and actor.health==actor.max_health
		all_routes=all_routes and arena.enemy_floors[i]==original.zone and actor.position==original.route[0] and actor.patrol_route.points==original.route
	check(all_full and all_routes and arena.zombies.size()==71,"all seventy-one original typed patrol slots restore without overlaps or extra actors")
	var counts: Dictionary={}
	for actor in arena.zombies:counts[actor.kind]=int(counts.get(actor.kind,0))+1
	# Real shared-fire lethal path mutates health before receive_hit(0).
	clear_others(index);clock(5500000);arena.set_phase("field");freeze()
	enemy.health=5;arena.enemy_floors[index]=zone;enemy.position=start
	check(arena.fire_defense.add_ground(start,"field",zone,6)>=0,"real field fire can occupy the original walkable point")
	arena.fire_defense.advance(1,false)
	check(enemy.health==0 and slot.respawn_at==arena.world_time+48*3600,"lethal shared fire records death even after health was already reduced to zero")
	arena.fire_defense.zones.clear()
	# Enemy and container clocks coexist without coupling their cooldowns.
	var container: Dictionary=arena.containers[0]
	arena.grid_for_store(0).entries.clear();arena.sync_store(0)
	var loot_due: float=container.refresh_at;var natural: String=container.natural_signature
	check(loot_due==arena.world_time+72*3600 and is_equal_approx(loot_due-slot.respawn_at,24*3600),"container stays seventy-two hours while enemy stays forty-eight")
	clock(slot.respawn_at-10)
	arena.health=100;arena.survival.hunger=100;arena.survival.water=100;arena.survival.energy=100
	var depart: float=arena.world_time;var travel: float=arena.trip_travel
	var replacements: int=slot.replacements
	arena.extract();freeze()
	check(arena.phase=="home" and is_equal_approx(arena.world_time,depart+travel) and slot.replacements==replacements+1,"real extraction travel settles a death deadline crossed on return")
	check(container.refresh_at==loot_due and container.natural_signature==natural and container.empty_state,"enemy replacement never rerolls loot or restarts container cooldown")
	# Exercise restored actor through real physics, navigation and perception.
	arena.set_phase("field");arena.current_floor=zone;arena.apply_floor();freeze();clear_others(index)
	arena.player.position=Vector2(15000,15000);var patrol_start: Vector2=enemy.position
	enemy.set_physics_process(true)
	for frame in range(300):await physics_frame
	check(enemy.health>0 and enemy.position.distance_to(patrol_start)>8 and enemy.patrol_route.active(),"restored enemy actually walks original patrol through production physics")
	arena.player.position=enemy.position+Vector2(0,20)
	for frame in range(4):await physics_frame
	check(enemy.state in ["chase","attack"] and arena.field_pursuit.records.has(instance),"restored swift acquires a new target only through actual local perception")
	freeze()
	# Terminal state prevents any later replacement.
	clock(6000000);kill(index);clock(slot.respawn_at);arena.phase="ended";life.settle(true)
	check(enemy.health==0,"terminal game does not replace pending enemies")
	check(JSON.stringify(arena.Layout.DATA.data)==source_geometry and not arena.persistence_enabled,"unchanged map, patrol data and disabled formal saves")
	var file:=FileAccess.open("res://evidence/school-enemy-lifecycle.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"actor_counts":counts,"cooldown_hours":48,"actor_motion_isolated":true,"note":"Lifecycle tests use explicit clock jumps; short boundary test advances real calendar. Not a human pressure/balance test."},"  "))
	arena.free();paused=false;await process_frame
	print("SCHOOL ENEMY LIFECYCLE: ",checks," checks; failed=",failures);quit(1 if failures else 0)
