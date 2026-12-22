extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/water-fuel-v1-"+name+".png")
func near(id: String):
	var rect: Rect2=arena.home_site.stations[id].foot
	arena.player.position=Vector2(rect.get_center().x,rect.end.y+24); arena.player.velocity=Vector2.ZERO; arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation()
func make(id: String,point: Vector2) -> String:
	arena.bag.entries.clear(); arena.survival.energy=100
	for item in arena.construction.spec(id).inputs: arena.bag.add(item,arena.construction.spec(id).inputs[item])
	assert(arena.construction.begin(id,point)); var key: String=arena.construction.projects.keys()[0]; near(key); arena.construction.advance_project(key,15); return key
func key(pressed: bool):
	var event:=InputEventKey.new(); event.physical_keycode=KEY_E; event.pressed=pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var well_id:=make("well",Vector2(600,1032)); var furnace_id:=make("furnace",Vector2(720,1032)); var kitchen_id:=make("basic_kitchen",Vector2(840,1032))
	arena.player.position=Vector2(744,1140); arena.camera.reset_smoothing(); arena._update_sprite(); arena.feedback_time=0; arena.publish_presentation(); await shot("world")
	arena.construction.open_catalog(); arena.ui.construction_category="水源"; arena.ui.rebuild(); await shot("catalogue"); arena.ui.back()
	var well=arena.homestead.facilities[well_id]; near(well_id); arena.bag.entries.clear(); well.open(); await shot("well")
	assert(well.approve()); await key(true); assert(arena.homestead.advance_work(7.5)>0); await key(false); await shot("drawing")
	well.order.advance(7.5,arena.survival,arena.advance_calendar); well.open(); await shot("well-produced"); well.close()
	var furnace=arena.homestead.facilities[furnace_id]; near(furnace_id); arena.bag.entries.clear(); arena.bag.add("wood",3); furnace.open(); furnace.select_recipe(furnace.RECIPES[0]); await shot("furnace-prepared")
	assert(furnace.approve()); await key(true); assert(arena.homestead.advance_work(15)>0); await key(false)
	furnace.open(); await shot("charcoal"); furnace.close()
	var kitchen=arena.homestead.kitchens[kitchen_id]; near(kitchen_id); arena.bag.entries.clear(); arena.bag.add("raw_water",5); arena.bag.add("charcoal",1); kitchen.open(); kitchen.select_recipe(kitchen.RECIPES[-1]); kitchen.load_fuel(); await shot("boiling-prepared")
	assert(kitchen.approve()); await key(true); assert(arena.homestead.advance_work(5)>0); await key(false)
	kitchen.open(); await shot("boiled-water")
	print("PASS: native held E water/fuel/boiling; nine actual rendered states")
	arena.free(); paused=false; quit()
