extends SceneTree
var arena
var loot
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
func index_of(id: String) -> int:
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:return i
	return -1
func show(index: int):
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
	var entry: Dictionary=arena.containers[index]
	arena.current_floor=entry.floor;arena.player.position=arena.container_position(index)+Vector2(0,18);arena.apply_floor();freeze();arena.room_visibility.tick()
func menu(index: int):
	show(index);arena.containers[index].progress=arena.containers[index].duration
	arena.begin_search(index);arena.ui.sync_pause()
func close_menu():
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
func clear_store(index: int):
	arena.grid_for_store(index).entries.clear();arena.sync_store(index)
func clock(now: float):
	arena.world_time=now;arena.Bag.calendar=now
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena)
	arena.raids.enabled=false;loot=arena.school_loot;loot.rng.seed=11102026
	check(arena.containers.size()==22 and loot.rules.pools.size()==11,"only approved school points and eleven pools loaded")
	check(arena.containers.all(func(e):return not e.generated and e.loot.is_empty()),"inventory is not generated before first map entry")
	arena.deploy();freeze()
	check(arena.phase=="field" and loot.on_map,"real departure initializes the school map")
	var all_ready:=true;var locks:=0;var six:=0
	for entry in arena.containers:
		all_ready=all_ready and entry.generated and entry.generation==1 and not entry.loot.is_empty()
		if entry.has("required_tool"):locks+=1
		if str(entry.design_id).begins_with("S") and not entry.loot.is_empty():six+=1
	check(all_ready and six==6,"all twenty-two first generations include the six enabled points")
	check(locks==4,"four stable-ID tool gates retain original requirements")
	# Independent outcome constraints, across all pools and all grade branches.
	var multi_stack:=false
	for pool_id in loot.rules.pools:
		for grade in loot.rules.rare_rates:
			var valid:=true;var pool: Dictionary=loot.rules.pools[pool_id]
			for sample in range(200):
				var totals: Dictionary=loot.roll(pool_id,grade);var rare_ids: Array=[];var lookup: Dictionary={}
				for item in pool.normal:lookup[item.id]=item
				for item in pool.rare:lookup[item.id]=item;rare_ids.append(item.id)
				valid=valid and loot.rules.counts[pool.count].has(str(totals.size()))
				var rare_count:=0
				for id in totals:
					valid=valid and lookup.has(id) and int(totals[id])>=int(lookup[id].quantity[0]) and int(totals[id])<=int(lookup[id].quantity[1])
					if id in rare_ids:rare_count+=1
					if pool_id=="materials" and id in ["wood","iron"]:multi_stack=multi_stack or int(totals[id])>=9
				valid=valid and rare_count<=1
				if grade=="重点" and not rare_ids.is_empty():valid=valid and rare_count==1
				var capacity: Array=[4,3] if pool_id in ["school","office"] else [6,4]
				var packed=loot.packed(totals,capacity,arena.world_time)
				valid=valid and packed!=null and packed.totals()==totals
			check(valid,"200 rolls obey K/ID/quantity/rare and actual Bag packing: "+pool_id+"/"+grade)
	check(multi_stack,"approved 9-15 material quantities are emitted as legal stacks")
	var index:=index_of("C01");var entry: Dictionary=arena.containers[index]
	var first: Dictionary=entry.duplicate(true);var random_state: int=loot.rng.state
	menu(index)
	check(paused and arena.ui.loot_container==index,"searched real container opens paused session")
	close_menu();menu(index);close_menu()
	check(entry.natural_snapshot==first.natural_snapshot and loot.rng.state==random_state,"reopening menus does not reroll inventory or consume loot RNG")
	show(index_of("C10"));show(index)
	check(entry.generation==1 and entry.loot_entries==first.loot_entries,"floor changes preserve generation and real item layout")
	# Partial take and failed transfer use actual inventory transactions.
	menu(index);var id: String=arena.current_grid().entries[0].id
	var moved: bool=arena.transfer_from_store(id,Vector2i(-1,-1),1)
	check(moved and float(entry.refresh_at)<0,"partial nonempty loot has no refresh timer")
	var bag_before: Array=arena.bag.entries.duplicate(true)
	arena.bag.add("paper",9999)
	var stock_before: Dictionary=entry.loot.duplicate(true)
	if not arena.current_grid().entries.is_empty():
		var remaining_id: String=arena.current_grid().entries[0].id
		check(not arena.transfer_from_store(remaining_id,Vector2i(-1,-1),1) and entry.loot==stock_before,"full bag leaves original container stock intact")
	arena.bag.restore(bag_before);close_menu()
	# Empty transition, repeated empty checks, real player deposit and take-back.
	clear_store(index);var emptied_at: float=arena.world_time
	check(entry.empty_state and is_equal_approx(entry.refresh_at,emptied_at+72*3600),"nonempty-to-empty starts exactly seventy-two game hours")
	arena.sync_store(index);menu(index);close_menu()
	check(entry.refresh_at==emptied_at+72*3600,"empty recheck does not reset cooldown")
	clock(emptied_at+1800);menu(index)
	arena.bag.add("paper",1)
	var paper_index: int=-1
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="paper":paper_index=i;break
	var natural: Dictionary=entry.natural_snapshot.duplicate(true)
	check(arena.transfer_from_bag(paper_index,1) and entry.refresh_at<0 and not entry.empty_state,"player deposit cancels cooldown and preserves item")
	check(entry.natural_snapshot==natural,"player items never rewrite natural generation history")
	close_menu();clock(arena.world_time+1800);menu(index)
	check(arena.transfer_from_store("paper",Vector2i(-1,-1),1) and entry.refresh_at==arena.world_time+72*3600,"actual final take-back restarts full cooldown")
	close_menu();var due: float=entry.refresh_at;var generation: int=entry.generation
	clock(due-1);loot.settle()
	check(entry.generation==generation and entry.loot.values().all(func(q):return int(q)==0),"still empty one second before deadline")
	clock(due+1);menu(index);loot.settle()
	check(entry.generation==generation and entry.loot.values().all(func(q):return int(q)==0),"due stock never appears in the current map or open menu")
	close_menu();arena.set_phase("home")
	check(entry.generation==generation+1 and not entry.loot.is_empty() and entry.progress==0,"leaving map atomically commits next unsearched generation")
	var renewed: Dictionary=entry.duplicate(true);clock(arena.world_time+9*86400);loot.settle()
	check(entry.generation==renewed.generation and entry.loot_entries==renewed.loot_entries,"nonempty box does not accumulate missed cycles")
	check(not loot.generate(index) and entry.loot_entries==renewed.loot_entries,"generation API refuses to overwrite nonempty inventory")
	# Retain layout/expiry/state even if only the in-memory cache is rebuilt.
	var grid=arena.grid_for_store(index);grid.entries.clear();grid.add("filter_module",1,-1,{"filter_uses":4});grid.add("potato",1,arena.world_time+3600);arena.sync_store(index)
	var saved: Array=grid.entries.duplicate(true);arena.storage_grids.erase(index)
	check(arena.grid_for_store(index).entries==saved,"cache restore retains item state, expiry and coordinates")
	clock(arena.world_time+3601);arena.homestead.expire_inventory()
	check(arena.grid_for_store(index).count("spoiled_food")==1 and entry.natural_snapshot==renewed.natural_snapshot,"food ages normally without changing natural reward history")
	# Exact event integration: shared calendar splits at an off-map due boundary.
	clear_store(index);entry.refresh_at=arena.world_time+10
	# Short duration avoids conflating refresh logic with surviving three days without food.
	var advanced: float=arena.advance_calendar(15)
	check(advanced>14.99 and entry.generation==generation+2,"shared calendar settles an off-map refresh boundary during time advance")
	# Transactional failure cannot destroy the previous generation, unlock or timer.
	clear_store(index);var original_rules: Dictionary=loot.rules.duplicate(true)
	loot.rules.counts={"S":{"1":100}};loot.rules.pools[entry.loot_pool]={"count":"S","normal":[{"id":"wood","weight":100,"quantity":[15,15]}],"rare":[]}
	var old_capacity: Array=entry.capacity.duplicate();entry.capacity=[1,1]
	var old_generation: int=entry.generation;var old_snapshot: Dictionary=entry.natural_snapshot.duplicate(true);var old_due: float=entry.refresh_at
	check(not loot.generate(index) and entry.generation==old_generation and entry.natural_snapshot==old_snapshot and entry.refresh_at==old_due and arena.grid_for_store(index).entries.is_empty(),"failed packing preserves complete prior generation and eligibility")
	entry.capacity=old_capacity
	# Finite anti-repeat compares full ID+quantity, ignoring layouts and later spoilage.
	loot.rules.pools[entry.loot_pool]={"count":"S","normal":[{"id":"paper","weight":100,"quantity":[1,1]}],"rare":[]}
	entry.natural_signature=loot.signature({"paper":1})
	check(loot.generate(index) and entry.roll_candidates==9 and entry.loot=={"paper":1},"impossible-to-change pool terminates after nine candidates and accepts last")
	loot.rules=original_rules
	check(loot.signature({"paper":1,"cloth":2})==loot.signature({"cloth":2,"paper":1}) and loot.signature({"paper":1})!=loot.signature({"paper":2}),"repeat identity ignores ordering but includes quantity")
	# Stable-ID locks, preserved partial work, progressive payment, renewed lock.
	var locked_index:=index_of("C14");var locked: Dictionary=arena.containers[locked_index]
	loot.enter();arena.phase="field";show(locked_index);arena.survival.energy=100;arena.bag.add("crowbar",1)
	locked.name="改名仍是原锁柜"
	check(arena.container_gates.locked(locked_index) and arena.container_gates.begin(locked_index),"stable-ID gate survives display-name change")
	var energy: float=arena.survival.energy;var scale: float=arena.survival.energy_cost_scale()
	arena.container_gates.tick(3)
	check(is_equal_approx(locked.tool_progress,3) and is_equal_approx(energy-arena.survival.energy,scale),"half unlock pays half the approved two-energy base fee")
	arena.container_gates.cancel();arena.set_phase("home");arena.set_phase("field");show(locked_index)
	check(locked.tool_progress==3 and arena.container_gates.locked(locked_index),"return trip preserves same-generation partial tool work")
	check(arena.container_gates.begin(locked_index),"resume original tool work")
	arena.container_gates.tick(3);arena.ui.sync_pause()
	check(locked.unlocked and locked.progress==locked.duration and arena.ui.loot_container==locked_index and paused,"six-second tool completion directly opens contents without second search")
	close_menu();clear_store(locked_index);clock(locked.refresh_at+1);loot.settle()
	check(locked.unlocked,"overdue lock is not restored while player stays in school")
	arena.set_phase("home")
	check(not locked.unlocked and locked.tool_progress==0 and locked.progress==0 and locked.generation==2,"off-map refreshed generation restores original tool lock")
	check(arena.zombies.size()==71 and arena.containers.size()==22 and not arena.persistence_enabled,"loot integration preserves actors, points and disabled saves")
	arena.free();paused=false;await process_frame
	var file:=FileAccess.open("res://evidence/school-loot-validation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"sampled_rolls":6600,"physics_actors_isolated_for_lifecycle":true},"  "))
	print("SCHOOL LOOT: ",checks," checks; failed=",failures);quit(1 if failures else 0)
