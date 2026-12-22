extends RefCounted
## One real inventory per generation; lifecycle uses the shared world calendar.
const RULES=preload("res://expedition/data/school_loot_rules.json")
const Bag=preload("res://expedition/bag.gd")
const Items=preload("res://expedition/items.gd")
var arena
var rules: Dictionary=RULES.data.duplicate(true)
var rng:=RandomNumberGenerator.new()
var on_map:=false
func _init():rng.randomize()
func occupied(entry: Dictionary) -> bool:
	return on_map and (not arena.has_method("same_field_map") or arena.same_field_map(int(entry.floor),arena.current_floor))
func weighted(entries: Array) -> int:
	var total:=0
	for item in entries:total+=int(item.weight)
	if total<=0:return -1
	var ticket:=rng.randi_range(1,total)
	for i in range(entries.size()):
		ticket-=int(entries[i].weight)
		if ticket<=0:return i
	return -1
func roll(pool_id: String,grade: String) -> Dictionary:
	if not rules.pools.has(pool_id) or not rules.rare_rates.has(grade):return {}
	var pool: Dictionary=rules.pools[pool_id]
	if not rules.counts.has(pool.count):return {}
	var choices: Array=[]
	for key in rules.counts[pool.count]:choices.append({"weight":rules.counts[pool.count][key],"count":int(key)})
	var pick:=weighted(choices)
	if pick<0:return {}
	var count: int=choices[pick].count;var selected: Array=[]
	var normal: Array=pool.normal.duplicate(true);var rare: Array=pool.rare
	var rate: float=rules.rare_rates[grade]
	if not rare.is_empty() and (rate>=1 or rng.randf()<rate):
		var rare_pick:=weighted(rare)
		if rare_pick<0:return {}
		selected.append(rare[rare_pick]);count-=1
	if count>normal.size():return {}
	for unused in range(count):
		var item_pick:=weighted(normal)
		if item_pick<0:return {}
		selected.append(normal[item_pick]);normal.remove_at(item_pick)
	var totals: Dictionary={}
	for item in selected:
		if Items.info(str(item.id)).is_empty() or totals.has(item.id):return {}
		var low: int=item.quantity[0];var high: int=item.quantity[1]
		if low<1 or high<low:return {}
		totals[item.id]=rng.randi_range(low,high)
	return totals
func signature(totals: Dictionary) -> String:
	var ids: Array=totals.keys();ids.sort();var sorted: Array=[]
	for id in ids:
		if int(totals[id])>0:sorted.append([id,int(totals[id])])
	return JSON.stringify(sorted)
func packed(totals: Dictionary,size: Array,now: float):
	if totals.is_empty() or size.size()!=2 or int(size[0])<=0 or int(size[1])<=0:return null
	var grid=Bag.new(int(size[0]),int(size[1]));var ids: Array=totals.keys()
	ids.sort_custom(func(a,b):
		var sa: Vector2i=Items.info(a).size;var sb: Vector2i=Items.info(b).size
		return sa.x*sa.y>sb.x*sb.y if sa.x*sa.y!=sb.x*sb.y else str(a)<str(b))
	for id in ids:
		var info: Dictionary=Items.info(str(id))
		if info.is_empty():return null
		var expiry: float=now+float(info.shelf_days)*86400 if info.has("shelf_days") else -1.0
		if grid.add(str(id),int(totals[id]),expiry)>0:return null
	return grid
func generate(index: int) -> bool:
	if index<0 or index>=arena.containers.size() or arena.phase=="ended" or arena.get_tree().paused:return false
	if occupied(arena.containers[index]):return false
	var entry: Dictionary=arena.containers[index];var totals: Dictionary={};var stamp: String="";var attempts:=0
	if entry.get("generated",false):
		for quantity in entry.loot.values():
			if int(quantity)>0:return false
		if not entry.get("empty_state",false):return false
	for attempt in range(int(rules.max_candidates)):
		attempts+=1;totals=roll(str(entry.loot_pool),str(entry.loot_grade))
		if totals.is_empty():entry.loot_issue="invalid pool configuration";return false
		stamp=signature(totals)
		if stamp!=str(entry.get("natural_signature","")):break
	var grid=packed(totals,entry.capacity,arena.world_time)
	if grid==null:entry.loot_issue="inventory does not fit";return false
	# Commit only the complete new generation. Nothing above mutates the old grid or stock.
	arena.storage_grids[index]=grid;entry.loot=grid.totals()
	entry.loot_entries=grid.entries.duplicate(true)
	entry.natural_snapshot=totals.duplicate(true);entry.natural_signature=stamp
	entry.generation=int(entry.get("generation",0))+1;entry.generated=true
	entry.empty_state=false;entry.refresh_at=-1.0;entry.progress=0.0
	entry.roll_candidates=attempts;entry.erase("loot_issue")
	if entry.has("required_tool"):entry.unlocked=false;entry.tool_progress=0.0
	return true
func changed(index: int):
	if index<0 or index>=arena.containers.size():return
	var entry: Dictionary=arena.containers[index]
	if not entry.get("generated",false):return
	var empty:=true
	for quantity in entry.loot.values():
		if int(quantity)>0:empty=false;break
	if not empty:entry.refresh_at=-1.0
	elif not bool(entry.get("empty_state",false)):
		entry.refresh_at=arena.world_time+float(rules.cooldown_hours)*3600
	entry.empty_state=empty
func settle():
	if arena.phase=="ended" or arena.get_tree().paused:return
	var refreshed:=false
	for index in range(arena.containers.size()):
		var entry: Dictionary=arena.containers[index]
		if occupied(entry):continue
		if not entry.get("generated",false):continue
		if entry.get("empty_state",false) and float(entry.get("refresh_at",-1))>=0 and arena.world_time>=float(entry.refresh_at):refreshed=generate(index) or refreshed
	if refreshed:arena.update_props()
func next_boundary() -> float:
	var boundary:=INF
	for entry in arena.containers:
		if occupied(entry):continue
		var due: float=entry.get("refresh_at",-1.0)
		if entry.get("empty_state",false) and due>arena.world_time:boundary=minf(boundary,due)
	return boundary
func enter():
	settle()
	for index in range(arena.containers.size()):
		if arena.has_method("same_field_map") and not arena.same_field_map(int(arena.containers[index].floor),arena.current_floor):continue
		if not arena.containers[index].get("generated",false):generate(index)
	on_map=true
	arena.update_props()
func leave():
	on_map=false;settle()
