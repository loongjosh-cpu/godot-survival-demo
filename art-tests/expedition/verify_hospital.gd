extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(ok: bool,label: String):
	checks+=1
	if ok:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func freeze():
	arena.set_physics_process(false);arena.field_pursuit.set_physics_process(false);arena.doors.set_physics_process(false)
	for e in arena.zombies:e.set_physics_process(false)
func close_menu():
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
func restore_body():
	arena.health=100;arena.survival.hunger=100;arena.survival.water=100;arena.survival.energy=100
func index_of(id: String) -> int:
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:return i
	return -1
func show(index: int):
	close_menu();var entry: Dictionary=arena.containers[index]
	arena.current_floor=entry.floor
	var source=load("res://expedition/data/hospital_demo.json").data
	var p: Vector2=arena.container_position(index)
	var rect:=Rect2(entry.source_rect[0],entry.source_rect[1],entry.source_rect[2],entry.source_rect[3])
	var nearest:=p.clamp(rect.position,rect.end)
	arena.player.position=p+(p-nearest).normalized()*23;arena.player.velocity=Vector2.ZERO
	for d in arena.doors.entries:
		if d.floor>=9:d.open=true
	arena.apply_floor();freeze();arena.room_visibility.tick()
func verify():
	arena=load("res://expedition/expedition_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;freeze();close_menu()
	check(arena.floor_sizes.size()==12 and arena.zombies.size()==143 and arena.containers.size()==60,"school plus three hospital floors share a single home")
	check(arena.school_enemies.slots.size()==143,"all 71 school and 72 hospital original population slots tracked")
	arena.player.position=arena.home_site.ARRIVAL;arena.ui.page="departure";arena.ui.menu_open=true;arena.ui.rebuild()
	var picker=arena.ui.find_child("DepartureMap",true,false)
	check(picker!=null,"departure UI exposes destination selection")
	picker.item_selected.emit(1)
	check(arena.selected_field_map=="hospital","real destination callback selects hospital")
	close_menu();restore_body();arena.deploy();freeze()
	check(arena.phase=="field" and arena.current_floor==9 and arena.player.position==Vector2(1200,2592),"home departure arrives at hospital south entry")
	check(arena.exits.size()==2,"walking permits both hospital exits")
	var generated_h:=0;var generated_s:=0
	for c in arena.containers:
		if c.generated:
			if c.floor>=9:generated_h+=1
			else:generated_s+=1
	check(generated_h==38 and generated_s==0,"first hospital visit generates exactly its own 38 inventories")
	var kinds: Dictionary={}
	for i in range(71,143):kinds[arena.zombies[i].kind]=kinds.get(arena.zombies[i].kind,0)+1
	check(kinds=={"normal":56,"swift":10,"brute":6},"approved hospital enemy composition")
	check(arena.room_visibility.blockers.size()<=128,"merged actual wall/door geometry fits visibility shader")
	var door_index:=-1
	for i in range(arena.doors.entries.size()):
		var d: Dictionary=arena.doors.entries[i]
		if d.floor==9 and d.rect.get_center()==Vector2(912,1056):door_index=i;break
	check(door_index>=0,"clinic real door exists")
	arena.player.position=Vector2(936,1056);arena.apply_floor()
	check(not arena.can_observe(Vector2(816,1056)),"closed clinic door conceals content")
	check(arena.doors.begin(door_index,arena.player),"hospital door uses existing timed operation")
	arena.doors._physics_process(1.5)
	check(arena.doors.entries[door_index].open and arena.can_observe(Vector2(816,1056)),"opening real door reveals through threshold")
	var valid_containers:=true
	for i in range(22,60):
		var e: Dictionary=arena.containers[i];var grid=arena.grid_for_store(i)
		valid_containers=valid_containers and e.generation==1 and not grid.entries.is_empty() and grid.totals()==e.loot
	check(valid_containers,"38 generated inventories fit actual Bag and retain items")
	var h:=index_of("H01");show(h);arena.containers[h].progress=arena.containers[h].duration;arena.begin_search(h)
	check(arena.ui.menu_open and paused and arena.ui.loot_container==h,"hospital container opens actual paused inventory")
	var paused_clock: float=arena.world_time;var paused_field: float=arena.map_elapsed
	arena._physics_process(10)
	check(arena.world_time==paused_clock and arena.map_elapsed==paused_field,"hospital inventory freezes calendar and expedition countdown")
	var stock: Dictionary=arena.containers[h].loot.duplicate();var rngstate: int=arena.school_loot.rng.state
	close_menu();arena.begin_search(h)
	check(arena.containers[h].loot==stock and arena.school_loot.rng.state==rngstate,"reopen does not reroll hospital supplies")
	arena.bag.entries.clear();var iid: String=stock.keys()[0]
	check(arena.transfer_from_store(iid,Vector2i(-1,-1),1),"hospital search transfers real item into player bag")
	close_menu();var late:=index_of("H03");show(late);arena.map_elapsed=arena.SEARCH_LIMIT;arena.searching=-1;arena.begin_search(late)
	check(arena.searching==-1 and not arena.ui.menu_open,"last expedition hour refuses a new hospital search")
	show(h);arena.begin_search(h)
	check(arena.ui.menu_open,"already searched hospital inventory remains accessible in final hour")
	arena.map_elapsed=0
	close_menu();var locked:=index_of("H34");show(locked);restore_body();arena.bag.entries.clear()
	check(not arena.container_gates.begin(locked) and arena.container_gates.locked(locked),"locked medical reserve refuses without crowbar")
	arena.bag.add("crowbar",1);var energy: float=arena.survival.energy
	check(arena.container_gates.begin(locked),"crowbar starts approved hospital reserve lock")
	arena.container_gates.tick(6)
	check(not arena.container_gates.locked(locked) and arena.bag.count("crowbar")==1 and arena.survival.energy<energy and paused,"lock uses six seconds, spends energy, retains tool, opens paused inventory")
	close_menu()
	# Each real portal, current floor and full collision landing, without UI shortcuts.
	var portal_ok:=true
	for i in range(28,arena.portals.size()):
		var p: Dictionary=arena.portals[i];arena.current_floor=p.floor;arena.player.position=p.position;arena.apply_floor();freeze()
		portal_ok=arena.transition_portal(i) and arena.current_floor==p.to and arena.player.position==p.arrival and portal_ok
		freeze()
	check(portal_ok and arena.portals.size()==38,"ten real hospital stair transitions preserve approved landings")
	# No field refresh within this hospital; visiting school counts as leaving it.
	show(h);arena.grid_for_store(h).entries.clear();arena.sync_store(h)
	var gen: int=arena.containers[h].generation;var due: float=arena.containers[h].refresh_at
	check(due>arena.world_time,"empty hospital container starts its own 72h clock")
	var enemy=arena.zombies[71];enemy.receive_hit(10000,Vector2.ZERO,0)
	var enemy_due: float=arena.school_enemies.slots[71].respawn_at
	check(is_equal_approx(due-enemy_due,24*3600),"enemy 48h and container 72h eligibility remain separate")
	arena.world_time=due;arena.school_loot.settle();arena.school_enemies.settle(true)
	check(arena.containers[h].generation==gen and enemy.health==0,"same map, even another hospital floor, does not refill")
	arena.current_floor=0;arena.apply_floor();freeze();arena.school_loot.settle();arena.school_enemies.settle(true)
	check(arena.containers[h].generation==gen+1 and enemy.health>0,"hospital eligibility settles while physically on school map")
	check(enemy.patrol_route.looped,"48h replacement retains hospital loop semantics")
	# Vehicle access is bound to the actual trip; north cannot start extraction.
	arena.current_floor=9;arena.garage.trip_vehicle="gas_car";arena.player.position=Vector2(288,144);arena.apply_floor();freeze()
	arena.map_elapsed=0;arena.extraction_zone=-1;arena.extraction_elapsed=0;arena.update_extraction(5)
	check(arena.phase=="field" and arena.exits.size()==1 and arena.extraction_elapsed==0,"vehicle trip cannot extract through north walking exit")
	arena.garage.trip_vehicle="walk";arena.apply_floor();freeze();restore_body();arena.map_elapsed=arena.MAP_LIMIT-.1;arena.extraction_zone=-1;arena.update_extraction(4.9)
	check(arena.phase=="field" and arena.extraction_eligible,"north walking extraction entered before deadline remains eligible")
	arena.map_elapsed=arena.MAP_LIMIT+.1;arena.update_extraction(.1)
	check(arena.phase=="home","walking north exit completes actual five-second return home")
	arena.player.position=arena.home_site.ARRIVAL;arena.select_field_map("school");restore_body();arena.deploy();freeze()
	check(arena.phase=="field" and arena.current_floor==0 and arena.player.position==Vector2(2520,3024),"same home can subsequently deploy to original school")
	check(arena.containers[index_of("C01")].generated,"school generates on its own first entry")
	var result:={"checks":checks,"failed":failures}
	var file:=FileAccess.open("res://evidence/hospital-integration.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"))
	print("HOSPITAL "+JSON.stringify(result));quit(1 if failures else 0)
