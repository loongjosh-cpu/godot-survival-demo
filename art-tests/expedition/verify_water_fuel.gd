extends SceneTree
const Items=preload("res://expedition/items.gd")
var arena
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: failed=true; printerr("FAIL: ",message)
	else: checks+=1; print("PASS: ",message)
func restore_body():
	arena.survival.energy=100; arena.survival.sanity=50; arena.survival.hunger=100; arena.survival.water=100; arena.survival.food_left=0; arena.health=100
func near(id: String):
	var foot: Rect2=arena.home_site.stations[id].foot; arena.player.position=Vector2(foot.get_center().x,foot.end.y+24); arena.player.velocity=Vector2.ZERO
func make(id: String,point: Vector2) -> String:
	restore_body(); arena.bag.entries.clear(); var entry=arena.construction.spec(id)
	for item in entry.inputs: arena.bag.add(item,entry.inputs[item])
	assert(arena.construction.begin(id,point))
	var key: String=arena.construction.projects.keys()[0]; near(key); arena.construction.advance_project(key,15); return key
func fill(grid):
	grid.entries.clear()
	for y in range(grid.rows):
		for x in range(grid.columns): assert(grid.add_at("paper",Items.info("paper").stack,x,y)==0)
func dropped(id: String) -> int:
	var total:=0
	for entry in arena.drops.entries.values():
		if entry.scope=="home" and entry.id==id: total+=int(entry.quantity)
	return total
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); arena.home_site.set_physics_process(false)
	await process_frame
	check(not arena.ui.home_hint.visible and arena.ui.status_hud.feedback_label.position.y<100,"bottom-left instructions are removed; event feedback is above the player area")
	var work=arena.ui.workbench; near("workbench"); arena.bag.entries.clear(); arena.bag.add("sheet",2); arena.bag.add("fasteners",3)
	work.open(); work.select_recipe(work.RECIPES.filter(func(recipe):return recipe.id=="GEAR-028")[0]); check(work.spec().id=="GEAR-028" and work.left.count("sheet")==2 and work.left.count("fasteners")==3,"well assembly uses existing two-sheet three-fastener recipe")
	check(work.approve(),"well assembly starts normal hands-on work")
	work.order.advance(10,arena.survival,arena.advance_calendar)
	check(work.right.count("well_kit")==1 and work.left.count("sheet")==0,"one assembly produced with materials consumed exactly once")
	check(arena.construction.placement_issue(arena.construction.spec("well"),Vector2(720,720)).contains("院子"),"well cannot be sunk inside house")
	var id=make("well",Vector2(600,1032)); var well=arena.homestead.facilities[id]
	check(well.station_title=="水井" and well.right==arena.bag,"built well delivers to backpack without a separate overflow inventory")
	restore_body(); arena.bag.entries.clear(); near(id); well.open()
	check(paused and arena.ui.current_workbench()==well,"well page is routed as active paused facility")
	check(well.approve() and not paused,"confirming draw-water closes UI without immediate production")
	var start: float=arena.world_time
	well.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(is_equal_approx(arena.world_time-start,1800) and is_equal_approx(arena.survival.energy,96) and arena.bag.count("raw_water")==0,"half well job spends half hour and four energy but gives no early water")
	arena.ui.toggle_character(); var progress: float=well.order.progress
	check(arena.homestead.advance_work(10)==0 and well.order.progress==progress,"inventory pause freezes draw-water work")
	arena.ui.back(); well.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("raw_water")==5 and dropped("raw_water")==0 and is_equal_approx(arena.world_time-start,3600),"one full hour yields five raw water into backpack")
	well.order.advance(30,arena.survival,arena.advance_calendar)
	check(arena.bag.count("raw_water")==5,"completed well job cannot repeat its reward")
	fill(arena.bag); restore_body(); near(id); well.open(); check(well.approve(),"full backpack can draw with physical ground overflow")
	well.order.advance(15,arena.survival,arena.advance_calendar)
	check(dropped("raw_water")==5 and arena.bag.count("raw_water")==0,"full backpack sends entire yield to physical ground beside well")
	restore_body(); well.open(); var before: float=arena.world_time
	check(well.approve() and arena.world_time==before,"existing ground yield never blocks a new draw or charges labor early")
	well.order.advance(7.5,arena.survival,arena.advance_calendar)
	well.order.advance(7.5,arena.survival,arena.advance_calendar)
	check(dropped("raw_water")==10 and well.order.state=="done","second full-pack draw commits once to stack-limited ground items")
	well.order.advance(1,arena.survival,arena.advance_calendar)
	check(dropped("raw_water")==10,"completed ground yield cannot duplicate on later updates")
	arena.bag.entries.clear(); restore_body(); well.open(); assert(well.approve()); well.order.advance(7.5,arena.survival,arena.advance_calendar)
	var energy: float=arena.survival.energy; well.cancel(); well.close()
	check(arena.bag.count("raw_water")==0 and arena.survival.energy==energy,"cancelled labor gives no water and refunds no spent energy")
	arena.survival.energy=0; well.open(); check(not well.approve(),"zero energy cannot begin drawing water"); well.close()
	var furnace_id=make("furnace",Vector2(720,1032)); var furnace=arena.homestead.facilities[furnace_id]
	restore_body(); arena.bag.entries.clear(); arena.bag.add("wood",3); near(furnace_id); furnace.open(); furnace.select_recipe(furnace.RECIPES[0])
	check(furnace.left.count("wood")==3 and furnace.approve(),"furnace accepts three wood without a second fuel fee")
	furnace.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("charcoal")==2 and furnace.left.count("wood")==0,"furnace produces two charcoal directly into backpack")
	furnace.collect(); check(arena.bag.count("charcoal")==2,"legacy collect request cannot duplicate already delivered charcoal")
	var kitchen_id=make("basic_kitchen",Vector2(840,1032)); var kitchen=arena.homestead.kitchens[kitchen_id]
	restore_body(); near(kitchen_id); arena.bag.entries.clear(); arena.bag.add("raw_water",5); arena.bag.add("charcoal",1); kitchen.open()
	for recipe in kitchen.RECIPES:
		if recipe.id=="WATER-001": kitchen.select_recipe(recipe)
	kitchen.load_fuel()
	check(kitchen.spec().id=="WATER-001" and kitchen.left.count("raw_water")==5 and kitchen.approve(),"kitchen prepares five raw water as one boiling batch")
	kitchen.order.advance(5,arena.survival,arena.advance_calendar)
	check(kitchen.right.count("water")==5 and kitchen.left.count("raw_water")==0 and is_equal_approx(kitchen.fuel_left,7),"five drinking waters cost three total heat rather than per-item heat")
	kitchen.collect(); arena.survival.water=40
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="water": arena.use_item(i); break
	check(is_equal_approx(arena.survival.water,80) and arena.bag.count("water")==4,"boiled output is actual usable drinking water")
	var second_id=make("well",Vector2(960,1032)); var other=arena.homestead.facilities[second_id]
	check(other.left!=well.left and other.order!=well.order and other.right==arena.bag,"separate wells own independent projects with the same live backpack destination")
	check(not arena.persistence_enabled,"new facilities do not enable gameplay saves")
	arena.free(); paused=false; print("WATER / FUEL CHECKS PASSED: ",checks); quit(1 if failed else 0)
