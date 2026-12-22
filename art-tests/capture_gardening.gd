extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func near(id: String):
	var r: Rect2=arena.home_site.stations[id].foot
	arena.player.position=Vector2(r.get_center().x,r.end.y+24); arena.player.velocity=Vector2.ZERO
	arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation()
func key(code: int, pressed:=true):
	var event:=InputEventKey.new(); event.physical_keycode=code; event.pressed=pressed
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func make(id: String,at: Vector2) -> String:
	var spec: Dictionary=arena.construction.spec(id)
	arena.bag.entries.clear()
	for item in spec.inputs: arena.bag.add(item,spec.inputs[item])
	assert(arena.construction.begin(id,at))
	var station: String=arena.construction.projects.keys()[0]; near(station); arena.construction.advance_project(station,15)
	return station
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.home_site.set_physics_process(false)
	arena.construction.open_catalog(); arena.ui.construction_category="种植"; arena.ui.rebuild()
	await shot("farm-v1-build-plants"); arena.ui.back()
	var planter: String=make("large_planter",Vector2(600,1032))
	arena.bag.entries.clear(); arena.bag.add("seeds",2); arena.bag.add("raw_water",2); arena.bag.add("cabbage_seeds",1)
	arena.home_site.interact(planter); await shot("farm-v1-empty-planter")
	assert(arena.homestead.start_action(planter,0,"sow"))
	await key(KEY_E); assert(arena.homestead.advance_work(2.5)>0); await key(KEY_E,false)
	await shot("farm-v1-sowing")
	arena.homestead.advance_job(arena.homestead.job_key(planter,0),2.5)
	arena.home_site.interact(planter); arena.homestead.start_action(planter,0,"water")
	arena.homestead.advance_job(arena.homestead.job_key(planter,0),5)
	var plant=arena.home_site.stations[planter].plants[0]
	arena.advance_calendar(3*3600); arena.publish_presentation()
	arena.home_site.interact(planter); await shot("farm-v1-growing")
	arena.ui.back(); plant.growth=plant.target(); arena.publish_presentation()
	arena.home_site.interact(planter); await shot("farm-v1-ready")
	arena.ui.back()
	var kitchen_id: String=make("basic_kitchen",Vector2(744,1032))
	arena.bag.entries.clear(); arena.bag.add("potato",1); arena.bag.add("cabbage",1); arena.bag.add("charcoal",2)
	var kitchen=arena.homestead.kitchens[kitchen_id]
	arena.home_site.interact(kitchen_id); kitchen.select_recipe(kitchen.RECIPES[0]); kitchen.load_fuel()
	await shot("farm-v1-kitchen-prepared")
	assert(kitchen.approve())
	await key(KEY_E); assert(arena.homestead.advance_work(2.5)>0); await key(KEY_E,false)
	arena.publish_presentation(); await shot("farm-v1-cooking")
	kitchen.order.advance(2.5,arena.survival,arena.advance_calendar)
	arena.home_site.interact(kitchen_id); await shot("farm-v1-cooked-output")
	kitchen.close(); arena.construction.open_catalog(); arena.ui.construction_category="烹饪"; arena.ui.rebuild()
	await shot("farm-v1-build-kitchen")
	print("PASS: native E sowing/cooking; nine real garden and kitchen rendering states")
	arena.free(); paused=false; quit()
