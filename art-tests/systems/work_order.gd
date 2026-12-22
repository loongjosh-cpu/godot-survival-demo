extends RefCounted
const Bag = preload("res://expedition/bag.gd")
var recipe: Dictionary = {}
var quantity := 0
var completed := 0
var progress := 0.0
var unit_seconds := 0.0
var state := "idle"
var input_grid
var output_grid
var output_reservation: Array = []
var issue := ""
var deliver: Callable
var groups: Array=[]

func configure(spec: Dictionary, count: int, left, right) -> bool:
	if state not in ["idle","done","cancelled"] or count<1 or float(spec.get("minutes",0))<10: return false
	recipe=spec.duplicate(true); quantity=count; completed=0; progress=0
	input_grid=left; output_grid=right
	unit_seconds=minf(float(recipe.minutes)*count/2.0,15.0)/count
	groups=[{"until":count,"seconds":unit_seconds}]
	state="ready"; issue=""
	return true

func append_group(spec: Dictionary,count: int) -> bool:
	if state not in ["ready","working"] or count<1 or spec!=recipe:return false
	quantity+=count;groups.append({"until":quantity,"seconds":minf(float(recipe.minutes)*count/2.0,15.0)/count});return true
func next_group():
	while not groups.is_empty() and completed>=int(groups[0].until):groups.pop_front()
	if not groups.is_empty():unit_seconds=float(groups[0].seconds)

func begin_unit() -> bool:
	if state != "ready": return false
	for id in recipe.inputs:
		if input_grid.count(id)<int(recipe.inputs[id]): issue="左侧原料不足"; return false
	if deliver.is_valid():
		if not input_grid.lock_materials(recipe.inputs): return false
		state="working"; issue=""; return true
	var probe = Bag.new(output_grid.columns,output_grid.rows)
	probe.entries=output_grid.entries.duplicate(true)
	for id in recipe.outputs:
		if probe.add(id,int(recipe.outputs[id]))>0: issue="右侧成品格放不下整批产物"; return false
	# Reserve additions by footprint, not a snapshot that could resurrect withdrawn output.
	output_reservation.clear()
	for entry in probe.entries:
		var before := 0
		for old in output_grid.entries:
			if old.id==entry.id and old.x==entry.x and old.y==entry.y: before=int(old.quantity); break
		var added := int(entry.quantity)-before
		if added>0: output_reservation.append({"id":entry.id,"quantity":added,"x":entry.x,"y":entry.y})
	if not input_grid.lock_materials(recipe.inputs): return false
	state="working"; issue=""
	return true

func finish_unit() -> void:
	if deliver.is_valid():
		if not deliver.call(recipe.outputs): issue="附近无法放置溢出物品，保留原料与进度"; return
		input_grid.release_locked(true); completed+=1; progress=0; issue=""; state="done" if completed==quantity else "ready"; next_group(); return
	var probe = Bag.new(output_grid.columns,output_grid.rows)
	probe.entries=output_grid.entries.duplicate(true)
	for entry in output_reservation:
		if probe.add_at(entry.id,int(entry.quantity),int(entry.x),int(entry.y))>0:
			issue="成品预留位置发生变化，保留材料与进度"; return
	input_grid.release_locked(true)
	output_grid.entries=probe.entries
	output_reservation.clear(); completed+=1; progress=0
	state="done" if completed==quantity else "ready"
	next_group()

func advance(delta: float, survival, clock: Callable) -> float:
	var remaining := delta
	var total := 0.0
	while remaining>0.000001 and state in ["ready","working"]:
		var previous_seconds:=unit_seconds
		var actual := advance_unit(remaining,survival,clock)
		if actual<=0: break
		total+=actual
		remaining-=actual/(float(recipe.minutes)*60)*previous_seconds
	return total

func advance_unit(delta: float, survival, clock: Callable) -> float:
	if state=="ready" and not begin_unit(): return 0
	if state!="working" or survival.energy<=0 or not survival.can_accelerate(): return 0
	var seconds := minf(delta,(1.0-progress)*unit_seconds)
	var game_seconds := seconds/unit_seconds*float(recipe.minutes)*60
	var rate := float(recipe.get("energy",0))/(float(recipe.minutes)/60.0)
	if survival.food_left>0: game_seconds=minf(game_seconds,survival.food_left)
	if rate>0: game_seconds=minf(game_seconds,survival.energy/(rate*survival.energy_cost_scale())*3600)
	game_seconds=minf(game_seconds,survival.time_to_zero())
	for entry in input_grid.entries:
		if int(entry.get("locked",0))>0 and entry.has("expires_at"):
			game_seconds=minf(game_seconds,maxf(0,float(entry.expires_at)-Bag.calendar))
	var actual: float=clock.call(game_seconds,false,rate,true)
	if state!="working": return actual
	progress+=actual/(float(recipe.minutes)*60)
	if progress>=0.999999: finish_unit()
	return actual

func cancel() -> void:
	if input_grid!=null: input_grid.release_locked(false)
	output_reservation.clear(); progress=0; quantity=completed; state="cancelled"; issue=""
	groups.clear()
