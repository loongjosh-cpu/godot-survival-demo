extends "res://expedition/verify_school_journeys.gd"
## Source-tracked integration. Real movement/menus/work; actors isolated, no loot grants.
var case_results: Array=[]
var taken: Dictionary={}
var source_index: int=-1
var source_after: Dictionary={}
var source_due: float=-1
var source_generation: int=0
var bench_id: String=""
var planter_id: String=""

func close_menu():
	arena.ui.menu_open=false;arena.ui.loot_container=-1;arena.ui.sync_pause()
func held_e(value: bool):
	var event:=InputEventKey.new();event.physical_keycode=KEY_E;event.pressed=value
	Input.parse_input_event(event);Input.flush_buffered_events()
func stock(id: String) -> int:
	var count: int=arena.bag.count(id)
	for source in arena.construction.shared_sources():count+=source.grid.count(id)
	return count
func find_container(id: String) -> int:
	for i in range(arena.containers.size()):
		if arena.containers[i].design_id==id:return i
	return -1
func home_walk(point: Vector2) -> bool:
	arena.cancel_command();arena.destination=point;arena.intent="move"
	var last: Vector2=arena.player.position;var still:=0
	for frame in range(12000):
		await physics_frame
		if arena.phase!="home":return false
		if arena.player.position.distance_to(point)<5:
			arena.cancel_command();arena.player.velocity=Vector2.ZERO;return true
		still=still+1 if arena.player.position.distance_squared_to(last)<.001 else 0
		last=arena.player.position
		if still>180:break
	printerr("HOME WALK STALL: ",point," actual=",arena.player.position)
	return false
func approach_home(id: String) -> bool:
	var foot: Rect2=arena.home_site.stations[id].foot
	return await home_walk(Vector2(foot.get_center().x,foot.end.y+24))
func open_container(id: String) -> bool:
	var index:=find_container(id)
	if not await walk(arena.container_position(index)+Vector2(0,18),"open "+id):return false
	arena.begin_search(index)
	for frame in range(600):
		await physics_frame
		if arena.phase!="field":return false
		if arena.ui.menu_open:break
	check(paused and arena.ui.loot_container==index,"real paused contents "+id)
	return paused and arena.ui.loot_container==index
func take_quantity(id: String,quantity: int) -> bool:
	var remaining:=quantity
	while remaining>0:
		var before: int=arena.bag.count(id)
		if not arena.transfer_from_store(id,Vector2i(-1,-1),remaining):return false
		var moved: int=arena.bag.count(id)-before
		if moved<=0:return false
		remaining-=moved;taken[id]=int(taken.get(id,0))+moved
	return true
func return_home(expected_trips: int) -> bool:
	if not await walk(arena.exits[0],"actual extraction"):return false
	var elapsed: float=arena.map_elapsed
	for frame in range(360):
		await physics_frame
		if arena.phase!="field":break
	check(arena.phase=="home" and arena.completed_trips==expected_trips,"five-second extraction and return #"+str(expected_trips))
	check(elapsed<arena.SEARCH_LIMIT,"route reached extraction before search cutoff")
	return arena.phase=="home" and arena.completed_trips==expected_trips
func construct(id: String,point: Vector2) -> String:
	var entry: Dictionary=arena.construction.spec(id)
	if entry.is_empty():check(false,"unknown build ID "+id);return ""
	var before: Dictionary={}
	for item in entry.inputs:before[item]=stock(item)
	if not arena.construction.begin(id,point):
		check(false,"construction start "+id+": "+arena.construction.issue);return ""
	var key: String=arena.construction.projects.keys()[0]
	var charged:=true
	for item in entry.inputs:charged=charged and stock(item)==int(before[item])-int(entry.inputs[item])
	check(charged,"reserves only recovered materials "+id)
	if not await approach_home(key):return ""
	held_e(true)
	for frame in range(1200):
		await physics_frame
		if not arena.construction.projects.has(key) or arena.phase!="home":break
	held_e(false)
	check(not arena.construction.projects.has(key) and arena.home_site.stations[key].get("player_built",false),"real held-E construction finishes "+id)
	return key if not arena.construction.projects.has(key) else ""
func run_case(empty_source: bool) -> bool:
	await setup("empty source" if empty_source else "partial source")
	taken.clear()
	# Remove prototype shared supplies and the original three starter wood units.
	# Food/water/initial weapons are the ordinary demo start, never replenished here.
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
	var excluded_wood: int=arena.bag.count("wood")
	for i in range(arena.bag.entries.size()-1,-1,-1):
		if arena.bag.entries[i].id=="wood":arena.bag.remove(i,int(arena.bag.entries[i].quantity))
	check(stock("wood")==0 and stock("iron")==0,"no initial construction materials or prototype racks fund loop")
	if not await portal(1,1):return false
	if not await open_container("C04"):return false
	source_index=find_container("C04")
	var before: Dictionary=arena.containers[source_index].loot.duplicate(true)
	var targets: Dictionary=before if empty_source else {"wood":6,"iron":6}
	for item in targets:
		if int(targets[item])>0 and not await take_quantity(item,int(targets[item])):return false
	check(arena.bag.count("wood")>=6 and arena.bag.count("iron")>=6,"actual school stock funds bench, planter and crowbar")
	source_after=arena.containers[source_index].loot.duplicate(true)
	source_generation=arena.containers[source_index].generation
	source_due=arena.containers[source_index].refresh_at
	check(arena.containers[source_index].empty_state==empty_source,"only complete pickup starts cooldown")
	check(is_equal_approx(source_due,arena.world_time+72*3600) if empty_source else source_due<0,"correct empty/partial 72-hour timer")
	close_menu()
	if not await portal(0):return false
	if not await return_home(1):return false
	for item in taken:check(stock(item)==int(taken[item]),"return conserves recovered stock "+item)
	bench_id=await construct("manufacturing_table",Vector2(600,1080))
	if bench_id=="":return false
	if not await approach_home(bench_id):return false
	var panel=arena.homestead.facilities[bench_id]
	panel.open()
	for recipe in panel.RECIPES:
		if recipe.id=="GEAR-018":panel.select_recipe(recipe);break
	var iron_before: int=stock("iron")+panel.left.count("iron")
	check(panel.approve(),"recovered iron starts original crowbar recipe on new workbench")
	held_e(true)
	for frame in range(1200):
		await physics_frame
		if panel.order.state=="done" or arena.phase!="home":break
	held_e(false)
	check(panel.order.state=="done" and arena.bag.count("crowbar")==1,"held-E manufacturing outputs physical crowbar")
	check(stock("iron")==iron_before-4 and panel.left.count("iron")==0,"craft consumes exactly four recovered iron")
	planter_id=await construct("small_planter",Vector2(720,1080))
	if planter_id=="":return false
	check(stock("wood")==int(taken.wood)-6 and stock("iron")==int(taken.iron)-6,"construction plus craft have exact aggregate costs")
	check(arena.home_site.stations[planter_id].plants.size()==1,"recovered materials produce usable planting facility")
	var return_stock: Dictionary={"wood":stock("wood"),"iron":stock("iron"),"crowbar":stock("crowbar")}
	if not await home_walk(arena.home_site.ARRIVAL):return false
	arena.deploy();isolate_actors();await physics_frame
	check(arena.phase=="field" and arena.bag.count("crowbar")==1,"second departure keeps manufactured tool")
	check(arena.map_elapsed<1 and arena.world_time<source_due if empty_source else arena.phase=="field","new trip clock with no premature refresh")
	check(arena.containers[source_index].generation==source_generation and arena.containers[source_index].loot==source_after,"second trip preserves empty/partial inventory generation")
	check(is_equal_approx(arena.containers[source_index].refresh_at,source_due),"departure does not restart cooldown")
	if not await portal(1,1):return false
	if not await open_container("C04"):return false
	check(arena.containers[source_index].loot==source_after,"reopening source does not regenerate stock")
	close_menu()
	for zone in [2,3,4]:
		if not await portal(zone):return false
	var safe:=find_container("C14")
	check(arena.container_gates.locked(safe),"second trip reward retains original stable-ID lock")
	if not await open_container("C14"):return false
	check(not arena.container_gates.locked(safe) and is_equal_approx(arena.containers[safe].tool_progress,6) and arena.bag.count("crowbar")==1,"crafted tool opens actual six-second lock without consumption")
	if not await take_quantity("gold",1):return false
	close_menu()
	for zone in [3,2,1,0]:
		if not await portal(zone):return false
	if not await return_home(2):return false
	check(stock("gold")==1 and stock("crowbar")==1,"second reward and crafted tool survive second return")
	check(stock("wood")==int(return_stock.wood) and stock("iron")==int(return_stock.iron),"second trip cannot duplicate or consume home construction leftovers")
	check(JSON.stringify(arena.Layout.DATA.data)==geometry and arena.zombies.size()==71 and not arena.persistence_enabled,"source geometry, actor population and disabled saves preserved")
	case_results.append({"empty_source":empty_source,"excluded_starter_wood":excluded_wood,"taken":taken.duplicate(true),"source_generation":source_generation,"source_refresh_at":source_due,"final_world_time":arena.world_time,"health":arena.health,"energy":arena.survival.energy,"trips":arena.completed_trips,"final_recovered_materials":{"wood":stock("wood"),"iron":stock("iron")},"built_workbench":bench_id,"built_planter":planter_id,"source_traces":trip.trace.duplicate(true)})
	arena.free();paused=false;await process_frame
	return true
func verify():
	for empty in [false,true]:
		if not await run_case(empty):return fail_end()
	save_result();print("SCHOOL HOME LOOP: ",checks," checks; failed=",failures);quit(1 if failures else 0)
func save_result():
	var file:=FileAccess.open("res://evidence/school-home-loop.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failures,"cases":case_results,"loot_seed":11102026,"actor_isolation":true,"combat_pressure_validated":false,"supplies_granted":false,"limits":"Ordinary demo food/weapons and existing home shell remain; prototype material racks and starter wood excluded. Not a formal starting-loadout or balance test."},"  "))
func fail_end():
	held_e(false);check(false,"source-tracked home loop aborted")
	save_result()
	if is_instance_valid(arena):arena.free()
	paused=false;quit(1)
