extends SceneTree
const Items=preload("res://expedition/items.gd")
var arena
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(ok: bool,title: String):
	if ok: checks+=1; print("PASS: ",title)
	else: failed=true; printerr("FAIL: ",title)
func restore_body():
	arena.health=100; arena.survival.energy=100; arena.survival.sanity=50; arena.survival.hunger=100; arena.survival.water=100; arena.survival.food_left=0
func near(id: String):
	var foot: Rect2=arena.home_site.stations[id].foot; arena.player.position=Vector2(foot.get_center().x,foot.end.y+24); arena.player.velocity=Vector2.ZERO
func index_of(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id: return i
	return -1
func key(pressed: bool):
	var event:=InputEventKey.new(); event.physical_keycode=KEY_E; event.pressed=pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func mouse(point: Vector2,pressed: bool):
	var event:=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0; event.position=root.get_final_transform()*point; event.global_position=event.position; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func motion(point: Vector2):
	var event:=InputEventMouseMotion.new(); event.position=root.get_final_transform()*point; event.global_position=event.position; event.relative=Vector2(45,24); event.button_mask=MOUSE_BUTTON_MASK_LEFT; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	check(arena.bag.columns==4 and arena.backpacks.equipped=="" and arena.bag.count("cloth_bag")==1,"normal entry has twenty base cells, empty tool slots and one unequipped cloth bag")
	var entry: Dictionary=arena.construction.spec("sewing_table")
	check(int(entry.inputs.get("wood",0))==3 and int(entry.inputs.get("thread",0))==2 and int(entry.footprint[0])==2 and int(entry.footprint[1])==1 and int(entry.minutes)==15,"sewing build exports existing cost, footprint and work duration")
	arena.bag.entries.clear(); arena.bag.add("wood",3); arena.bag.add("thread",2); restore_body()
	check(arena.construction.begin("sewing_table",Vector2(720,720)),"sewing table enters ordinary selectable construction")
	var id: String=arena.construction.projects.keys()[0]; near(id); arena.construction.advance_project(id,15)
	check(arena.homestead.facilities.has(id) and arena.home_site.stations[id].kind=="sewing","completed table installs an independent functional sewing panel")
	var sewing=arena.homestead.facilities[id]; arena.home_site.interact(id)
	check(paused and sewing.active and sewing.RECIPES.size()==5 and not sewing.surfaces.has("right"),"nearby table interaction opens paused five-recipe page with no output storage")
	sewing.select_recipe(sewing.RECIPES[1]); var before: Array=arena.bag.entries.duplicate(true)
	check(not sewing.approve() and arena.bag.entries==before and sewing.left.entries.is_empty(),"missing backpack materials fail without a partial transfer")
	arena.bag.add("cloth",8); arena.bag.add("thread",4); sewing.select_recipe(sewing.RECIPES[1]); restore_body()
	check(sewing.left.count("cloth")==8 and sewing.left.count("thread")==4 and sewing.approve(),"cloth bag uses approved eight cloth and four thread, closes page on start")
	var start: float=arena.world_time
	await key(true); var elapsed: float=arena.homestead.advance_work(7.5); await key(false)
	check(elapsed>0 and arena.bag.count("cloth_bag")==0 and is_equal_approx(arena.world_time-start,1200),"held E advances half a forty-minute bag job without early output")
	check(arena.homestead.advance_work(7.5)==0,"released E pauses actual sewing work")
	arena.ui.toggle_character(); var progress: float=sewing.order.progress
	check(arena.homestead.advance_work(10)==0 and sewing.order.progress==progress,"inventory pauses sewing and game time")
	arena.ui.back(); await key(true); arena.homestead.advance_work(7.5); await key(false)
	check(arena.bag.count("cloth_bag")==1 and sewing.left.count("cloth")==0 and is_equal_approx(arena.survival.energy,94),"completed bag automatically enters backpack and charges six energy once")
	arena.ui.toggle_character(); await process_frame
	var point: Vector2=arena.ui.board.get_global_rect().position+Vector2(8,8)
	var target: Vector2=arena.ui.panel.get_node("ToolSlot0").get_global_rect().get_center()
	await mouse(point,true); await motion(target); await motion(target+Vector2.ONE); await mouse(target,false); await process_frame
	check(arena.backpacks.equipped=="cloth_bag" and arena.bag.columns==5 and arena.backpacks.pack_slot()==0 and arena.bag.count("cloth_bag")==0,"native mouse drag equips twenty-five-cell bag and does not create a phantom initial pack")
	check(arena.ui.board.get_global_rect().end.x<arena.ui.details.get_global_rect().position.x and arena.ui.panel.get_global_rect().encloses(arena.ui.board.get_global_rect()),"expanded character bag stays fully visible and separate from action panel")
	arena.ui.back(); restore_body(); arena.bag.entries.clear(); arena.bag.add("cloth",12); arena.bag.add("fasteners",4); arena.bag.add("adhesive",2); near(id); sewing.open(); sewing.select_recipe(sewing.RECIPES[2])
	check(sewing.approve(),"canvas pack uses twelve cloth, four fasteners and two adhesive")
	sewing.order.advance(15,arena.survival,arena.advance_calendar)
	check(arena.bag.count("canvas_pack")==1 and sewing.order.completed==1,"canvas recipe delivers one completed pack")
	var bag_identity=arena.bag; arena.bag.add("potato",2,arena.world_time+600); var potato: Dictionary=arena.bag.entries[index_of("potato")].duplicate(true)
	check(arena.backpacks.equip(index_of("canvas_pack")) and arena.bag==bag_identity and arena.bag.columns==6 and arena.bag.count("cloth_bag")==1,"thirty-cell upgrade preserves live inventory identity and returns previous pack")
	check(arena.bag.entries[index_of("potato")]==potato,"upgrade preserves cargo coordinates, quantities and original freshness")
	arena.ui.toggle_character(); await process_frame
	check(arena.ui.board.get_global_rect().end.x<arena.ui.details.get_global_rect().position.x and not arena.ui.board.get_parent() is ScrollContainer,"thirty-cell character backpack is fully displayed without a scrollbar or overlapping actions")
	arena.ui.back()
	arena.bag.add_at("gold",1,5,4); var snapshot: Array=arena.bag.entries.duplicate(true)
	check(not arena.backpacks.equip(index_of("cloth_bag")) and arena.bag.entries==snapshot and arena.bag.columns==6 and arena.backpacks.equipped=="canvas_pack","smaller bag rejects out-of-bounds cargo without moving or dropping anything")
	arena.bag.entries.clear(); arena.bag.add_at("cloth_bag",1,4,0)
	for y in range(5):
		for x in range(4): arena.bag.add_at("paper",20,x,y)
	for y in range(2,5): arena.bag.add_at("paper",20,4,y)
	snapshot=arena.bag.entries.duplicate(true)
	check(not arena.backpacks.equip(index_of("cloth_bag")) and arena.bag.entries==snapshot and arena.backpacks.issue.contains("换下"),"downgrade also rejects lack of room for returned old bag with atomic rollback")
	arena.bag.entries.clear(); arena.bag.add("cloth_bag",1)
	check(arena.backpacks.equip(0) and arena.bag.columns==5 and arena.bag.count("canvas_pack")==1,"safe downgrade succeeds and returns larger pack instead of destroying it")
	sewing.open(); await process_frame
	check(sewing.surfaces.bag.get_global_rect().end.x<sewing.frame.global_position.x+120,"wider workbench backpack does not crowd center recipe controls")
	sewing.close(); sewing.left.entries.clear(); sewing.left.add("thread",3); restore_body(); sewing.open(); sewing.select_recipe(sewing.RECIPES[0]); check(sewing.approve(),"rope is processed on sewing table instead of manufacturing workbench")
	sewing.order.advance(5,arena.survival,arena.advance_calendar)
	check(arena.bag.count("rope")==1 and sewing.left.count("thread")==0,"three thread makes one rope with conserved real input")
	check(arena.backpacks.equip(index_of("canvas_pack")),"stored larger pack can be equipped again without recreation")
	near("storage"); arena.grid_for_store().entries.clear(); arena.sync_store(-1); arena.bag.entries.clear(); arena.bag.add_at("wood",3,5,0); arena.home_site.interact("storage"); await process_frame
	check(arena.ui.board.get_global_rect().end.x<arena.ui.details.get_global_rect().position.x,"expanded container-page backpack fits beside item operations")
	point=arena.ui.board.get_global_transform()*Vector2(5*19+8,8); target=arena.ui.store_board.get_global_transform()*Vector2(8,8)
	await mouse(point,true); await motion(target); await motion(target+Vector2.ONE); await mouse(target,false); await process_frame
	check(arena.bag.count("wood")==0 and arena.grid_for_store().count("wood")==3,"native drag from scaled sixth backpack column transfers correctly to storage")
	arena.ui.back(); near(id); restore_body(); sewing.left.add("thread",3)
	for y in range(arena.bag.rows):
		for x in range(arena.bag.columns): arena.bag.add_at("paper",20,x,y)
	sewing.open(); sewing.select_recipe(sewing.RECIPES[0]); assert(sewing.approve()); sewing.order.advance(5,arena.survival,arena.advance_calendar)
	var dropped:=0
	for drop in arena.drops.entries.values():
		if drop.scope=="home" and drop.id=="rope": dropped+=int(drop.quantity)
	check(arena.bag.count("rope")==0 and dropped==1 and sewing.order.state=="done","full expanded bag sends sewing output to real ground exactly once")
	check(not arena.persistence_enabled,"equipment progression does not enable gameplay saves")
	arena.free(); paused=false; print("SEWING / BACKPACK CHECKS PASSED: ",checks); quit(1 if failed else 0)

