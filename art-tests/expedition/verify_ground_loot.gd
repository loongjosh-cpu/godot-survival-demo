extends SceneTree
const Items=preload("res://expedition/items.gd")
var arena
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: failed=true; printerr("FAIL: ",message)
	else: checks+=1; print("PASS: ",message)
func fill():
	arena.bag.entries.clear()
	for y in range(arena.bag.rows):
		for x in range(arena.bag.columns): assert(arena.bag.add_at("paper",Items.info("paper").stack,x,y)==0)
func count(id: String,scope: String="home") -> int:
	var result:=0
	for entry in arena.drops.entries.values():
		if entry.id==id and entry.scope==scope: result+=int(entry.quantity)
	return result
func restore_body():
	arena.health=100; arena.survival.energy=100; arena.survival.hunger=100; arena.survival.water=100; arena.survival.sanity=50; arena.survival.food_left=0
func click_world(point: Vector2):
	var screen: Vector2=arena.get_global_transform_with_canvas()*point
	var motion:=InputEventMouseMotion.new(); motion.position=root.get_final_transform()*screen; motion.global_position=motion.position; Input.parse_input_event(motion); Input.flush_buffered_events()
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.position=root.get_final_transform()*screen; event.global_position=event.position; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	check(arena.drops.seeded.size()==18 and count("wood","field")==3,"school exposes eighteen finite one-run loose-loot spawn points through same drop system")
	arena.bag.entries.clear(); arena.player.position=Vector2(1056,564); var work=arena.ui.workbench; work.open(); work.select_recipe(work.RECIPES[0]); await process_frame
	check(not work.surfaces.has("right") and work.surfaces.has("left") and work.recipe_scroll.size.x==156,"manufacturing removes output grid and uses right space for wider recipe catalogue")
	arena.bag.add("wood",3); work.select_recipe(work.RECIPES[0]); check(work.approve(),"normal craft starts with original materials and hands-on duration")
	work.order.advance(10,arena.survival,arena.advance_calendar)
	check(arena.bag.count("plank")==1 and count("plank")==0 and work.left.count("wood")==0,"craft result automatically enters backpack and consumes input once")
	work.order.advance(50,arena.survival,arena.advance_calendar)
	check(arena.bag.count("plank")==1,"completed craft cannot deliver output twice")
	restore_body(); work.left.entries.clear(); work.left.add("wood",3); fill(); work.open(); check(work.approve(),"full backpack does not block crafting")
	work.order.advance(10,arena.survival,arena.advance_calendar)
	check(count("plank")==1 and arena.bag.count("plank")==0,"full backpack craft drops excess next to station instead of a hidden output inventory")
	var uid: int=-1
	for entry in arena.drops.entries.values():
		if entry.scope=="home" and entry.id=="plank": uid=entry.uid
	var point: Vector2=arena.drops.entries[uid].position
	check(arena.home_site.point_target(point)=="" and not arena.walls.any(func(rect): return rect.grow(3).has_point(point)),"overflow drop lies on usable floor rather than inside station collision")
	arena.player.position=point+Vector2(0,20)
	check(arena.drops.pick(uid)==0 and arena.drops.entries[uid].quantity==1,"full-pack pickup leaves the item on ground")
	arena.bag.entries.clear(); arena.player.position=point+Vector2(-90,48); arena.camera.reset_smoothing(); arena._update_sprite(); await process_frame
	await click_world(point-Vector2(0,8))
	check(arena.intent=="pickup" and arena.drops.pending==uid,"real left-click selects loose item and starts movement rather than instant remote pickup")
	arena.set_physics_process(true)
	for i in range(300):
		await physics_frame
		if not arena.drops.entries.has(uid): break
	arena.set_physics_process(false)
	check(not arena.drops.entries.has(uid) and arena.bag.count("plank")==1,"character physically walks into reach and collects clicked ground item")
	check(arena.drops.pick(uid)==0 and arena.bag.count("plank")==1,"repeated pickup request cannot duplicate removed item")
	var partial=arena.drops.spawn("wood",5,arena.player.position+Vector2(0,12),"home",0)
	fill(); arena.bag.entries[0].id="wood"; arena.bag.entries[0].quantity=2
	var wood_uid: int=partial[0]; arena.player.position=arena.drops.entries[wood_uid].position+Vector2(0,18)
	check(arena.drops.pick(wood_uid)==1 and arena.bag.count("wood")==3 and arena.drops.entries[wood_uid].quantity==2,"pickup merges only available stack space and leaves exact remainder")
	arena.ui.toggle_character(); var before: int=arena.drops.entries[wood_uid].quantity
	check(arena.drops.pick(wood_uid)==0 and arena.drops.entries[wood_uid].quantity==before,"paused inventory cannot run world pickup transactions")
	arena.bag.entries.clear(); arena.bag.add("potato",3,arena.world_time+60)
	check(arena.drops.discard(0,1) and arena.bag.count("potato")==2,"inventory discard can place a single real item while menu is paused")
	var potato_uid: int=-1
	for entry in arena.drops.entries.values():
		if entry.id=="potato" and entry.scope=="home": potato_uid=entry.uid
	check(is_equal_approx(arena.drops.entries[potato_uid].expires_at,arena.bag.entries[0].expires_at),"discard preserves original food freshness deadline")
	arena.ui.back(); arena.advance_calendar(61)
	check(arena.drops.entries[potato_uid].id=="spoiled_food" and arena.drops.entries[potato_uid].quantity==1,"ground food expires on unified game calendar without quantity loss")
	var total: int=count("wood","field"); arena.drops.populate(load("res://expedition/data/school_ground_loot.json").data,"school-run")
	check(count("wood","field")==total and arena.drops.seeded.size()==18,"reapplying map population never duplicates one-run loose resources")
	arena.set_phase("field"); arena.current_floor=1; arena.apply_floor(); arena.player.position=Vector2(768,384); arena.refresh_information()
	var hidden=arena.drops.spawn("medicine",1,Vector2(840,240),"field",1)
	var hidden_uid: int=hidden[0]
	check(not arena.drops.observable(arena.drops.entries[hidden_uid]) and not arena.drops.command(hidden_uid) and arena.drops.pick(hidden_uid)==0,"closed room hides loose items and blocks click/pickup without leaking resources")
	var home_count: int=count("wood"); arena.current_floor=2; arena.apply_floor()
	check(count("wood")==home_count and not arena.drops.active(arena.drops.entries[wood_uid]),"floor/scene switching preserves drops but hides inactive home items")
	arena.set_phase("home"); arena.player.position=point+Vector2(0,18)
	fill(); arena.bag.entries[0].id="wood"; arena.bag.entries[0].quantity=2
	var previous: int=count("wood")
	check(arena.drops.deliver({"wood":4,"plank":2},point,"home",0) and arena.bag.count("wood")==3 and count("wood")==previous+3 and count("plank")==2,"multi-output delivery fills existing stack and drops exact remainder of every product")
	arena.bag.entries.clear(); var food=arena.drops.spawn("potato",2,point,"home",0,arena.world_time+300)
	var deadline: float=arena.drops.entries[food[0]].expires_at
	check(arena.drops.pick(food[0])==2 and is_equal_approx(arena.bag.entries[0].expires_at,deadline),"picking up fresh ground food preserves its original expiry")
	arena.set_phase("field"); arena.current_floor=0; arena.apply_floor(); arena.player.position=Vector2(264,428); arena.bag.entries.clear(); arena.refresh_information()
	var key:=InputEventKey.new(); key.physical_keycode=KEY_E; key.pressed=true; Input.parse_input_event(key); Input.flush_buffered_events(); await process_frame
	key=InputEventKey.new(); key.physical_keycode=KEY_E; key.pressed=false; Input.parse_input_event(key); Input.flush_buffered_events(); await process_frame
	check(arena.bag.count("wood")==3 and count("wood","field")==0,"actual nearby E input picks up school loose loot without searching a container")
	arena.drops.populate(load("res://expedition/data/school_ground_loot.json").data,"school-run")
	check(count("wood","field")==0,"collected map loot stays collected when population is requested again")
	check(not arena.persistence_enabled,"ground pickup implementation does not enable gameplay saving")
	arena.free(); paused=false; print("GROUND LOOT CHECKS PASSED: ",checks); quit(1 if failed else 0)


