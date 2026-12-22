extends SceneTree
const Bag = preload("res://expedition/bag.gd")
const Left = preload("res://expedition/work_input.gd")
const Work = preload("res://systems/work_order.gd")
const Survival = preload("res://systems/survival.gd")
const Catalog = preload("res://expedition/recipe_catalog.gd")
var checks:=0
var actor
var arena
func _initialize(): call_deferred("verify")
func check(value: bool, message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func clock(seconds: float,_field: bool,rate: float,_accelerated: bool) -> float:
	actor.advance(seconds,false,rate); return seconds
func key(code: int,pressed: bool):
	var event:=InputEventKey.new(); event.physical_keycode=code; event.keycode=code; event.pressed=pressed
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	var recipes: Array=Catalog.all(); var plank: Dictionary=recipes[0]
	check(recipes.size()==11 and int(plank.inputs.wood)==3 and plank.minutes==20,"sole rule table exported eleven correctly scoped recipes")
	var left=Left.new(6,6); var right=Bag.new(6,6); actor=Survival.new(); actor.sanity=50
	left.add("wood",6); var order=Work.new(); order.configure(plank,2,left,right)
	check(order.unit_seconds==7.5,"two 20 minute batches freeze total wait at 15 real seconds")
	check(order.begin_unit() and left.count("wood")==3 and left.entries[0].quantity==6,"lock is a reservation, not duplicated or prematurely consumed input")
	check(not left.move_entry(0,2,2),"locked footprint cannot be moved")
	check(left.drag_entry(0,2,2,1) and left.count("wood")==3,"free remainder can split without stealing locked quantity")
	order.advance(3,actor,clock); var spent: float=actor.energy; order.cancel()
	check(left.count("wood")==6 and right.count("plank")==0 and actor.energy==spent,"cancel unlocks exact materials but never refunds elapsed energy")
	left=Left.new(6,6); left.add("wood",6); right=Bag.new(6,6); order=Work.new(); order.configure(plank,2,left,right)
	order.advance(15,actor,clock)
	check(order.state=="done" and left.count("wood")==0 and right.count("plank")==2,"whole queue completes within its fifteen second mapping with no lost frame remainder")
	left=Left.new(6,6); left.add("wood",3); right=Bag.new(1,1); right.add("iron",10)
	order=Work.new(); order.configure(plank,1,left,right)
	check(not order.begin_unit() and left.count("wood")==3,"full output rejects before reserving or consuming input")
	right.entries.clear(); right.add("plank",9); check(order.begin_unit(),"output stacking capacity reserved before work")
	right.remove(0,9); order.advance(10,actor,clock)
	check(right.count("plank")==1,"withdrawing old output while working does not resurrect withdrawn items")
	left=Left.new(6,6); left.add("wood",3); right=Bag.new(1,1); order=Work.new()
	var multi: Dictionary=plank.duplicate(true); multi.outputs={"plank":1,"wire":1}; order.configure(multi,1,left,right)
	check(not order.begin_unit() and right.entries.is_empty() and left.count("wood")==3,"multi output precheck is all or nothing")
	left=Left.new(6,6); left.add("wood",3); right=Bag.new(6,6); order=Work.new(); order.configure(plank,1,left,right); order.begin_unit(); actor.energy=0
	check(order.advance(10,actor,clock)==0 and order.progress==0 and left.count("wood")==0,"zero energy pauses and retains locked project")
	actor.energy=20; order.advance(10,actor,clock); check(order.state=="done","recovery resumes remaining project without another input deduction")
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	check(arena.bag.columns*arena.bag.rows==20 and not arena.persistence_enabled,"normal entry uses twenty grid cells and no gameplay save")
	var icons_ready := true
	for id in arena.Items.DATA.data:
		icons_ready=icons_ready and arena.ui.icon(id)!=null
	check(icons_ready,"all thirty-four enabled item definitions have imported runtime icons")
	var panel=arena.ui.workbench
	arena.player.position=Vector2(1056,564); arena.ui.menu_open=false; arena.ui.rebuild(); panel.open()
	check(paused and panel.active and panel.left.columns*panel.left.rows==36 and panel.right.columns*panel.right.rows==36,"workstation has two real 36-cell stores and pauses entire world")
	arena.stash={"wood":1}; arena.storage_grids.clear(); arena.bag.entries.clear(); arena.bag.add("wood",2)
	check(panel.prepare_materials(true),"authorized recipe preparation moves aggregate shared and backpack materials without extra confirmation")
	check(panel.left.count("wood")==3 and arena.bag.count("wood")==0 and arena.grid_for_store().count("wood")==0,"shared first and backpack second preparation conserves total input")
	check(panel.approve() and panel.order.state=="working" and arena.bag.count("plank")==0,"prepare button locks current recipe without generating instant product")
	check(not paused and not panel.active,"successful craft confirmation closes interface automatically")
	panel.open(); var now: float=arena.world_time
	for i in range(5): await physics_frame
	check(arena.world_time==now and panel.order.progress==0,"paused workstation view cannot advance project or game calendar")
	panel.close(); arena.set_physics_process(true); await key(KEY_E,true)
	for i in range(5): await physics_frame
	check(not paused and panel.order.progress>0,"E really advances work only after closing panel")
	await key(KEY_E,false); var progress: float=panel.order.progress
	for i in range(5): await physics_frame
	check(panel.order.progress==progress,"releasing E preserves project progress")
	await key(KEY_B,true); await key(KEY_B,false); check(paused and arena.ui.menu_open,"B during queued work globally pauses")
	await key(KEY_ESCAPE,true); await key(KEY_ESCAPE,false); check(not paused and not arena.ui.menu_open,"Escape returns from backpack without opening settings")
	arena.set_physics_process(false)
	panel.order.advance(10,arena.survival,arena.advance_calendar)
	check(panel.right.count("plank")==1 and arena.bag.count("plank")==0,"playable scene commits manufactured item to right tray only")
	panel.open(); panel.collect(); check(arena.bag.count("plank")==1 and panel.right.count("plank")==0,"claiming tray output transfers once to real backpack")
	panel.left.add("wood",5); var drag: Dictionary=panel.drag_data("left","wood",0,true,true)
	check(drag.quantity==3,"odd half split rounds upward in workstation")
	var one: Dictionary=panel.drag_data("left","wood",0,true,false); check(one.quantity==1,"Ctrl split is one item")
	check(not panel.can_drop("right",Vector2.ZERO,one),"right tray cannot be used as arbitrary manual storage")
	panel.left.entries.clear(); panel.left.add("iron",360); arena.stash={"wood":3}; arena.storage_grids.clear()
	var stock: Array=panel.left.entries.duplicate(true)
	check(not panel.prepare_materials(false) and panel.left.entries==stock and arena.grid_for_store().count("wood")==3,"full input tray refuses preparation atomically without touching shared stock")
	panel.left.entries.clear(); arena.stash={"wood":1}; arena.storage_grids.clear(); arena.bag.entries.clear()
	check(not panel.prepare_materials(false) and panel.left.entries.is_empty() and arena.grid_for_store().count("wood")==1,"missing aggregate materials never perform partial shared preparation")
	panel.left.add("wood",3); panel.order=Work.new(); arena.health=20
	check(not panel.approve() and panel.left.count("wood")==3,"critical health blocks active work before locking input")
	arena.health=100
	panel.close(); arena.player.position=arena.home_site.ARRIVAL; arena.survival.energy=1; var original: Dictionary=arena.survival.snapshot(); now=arena.world_time; arena.deploy()
	check(arena.phase=="home" and arena.world_time==now and arena.survival.snapshot()==original,"insufficient outbound energy rejects full dispatch without partial payment")
	arena.survival=Survival.new(); now=arena.world_time; arena.deploy(); arena.set_physics_process(false)
	check(arena.phase=="field" and arena.world_time==now+10800 and absf(arena.survival.energy-76)<0.001,"outbound button deducts one food/SAN-aware energy cost and enters map directly")
	arena.survival.energy=0; arena.survival.water=50; arena.survival.hunger=50; now=arena.world_time; arena.extract()
	check(arena.phase=="home" and arena.world_time==now+10800 and arena.survival.energy==0 and arena.completed_trips==1,"zero-energy return still completes, costs no energy, has no travel phase")
	arena.free(); paused=false; await process_frame
	print("MATERIAL LOOP CHECKS PASSED: ",checks); quit()
