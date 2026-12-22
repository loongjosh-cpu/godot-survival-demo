extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/ground-loot-v1-"+name+".png")
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.player.position=Vector2(1056,564); arena.camera.reset_smoothing(); arena._update_sprite()
	var work=arena.ui.workbench; work.open(); work.select_recipe(work.RECIPES[0]); await shot("crafting"); work.close()
	work.left.entries.clear(); work.left.add("wood",3); arena.bag.entries.clear()
	for y in range(arena.bag.rows):
		for x in range(arena.bag.columns): arena.bag.add_at("paper",20,x,y)
	work.open(); assert(work.approve()); work.order.advance(10,arena.survival,arena.advance_calendar)
	var uid: int=-1
	for entry in arena.drops.entries.values():
		if entry.id=="plank" and entry.scope=="home": uid=entry.uid
	assert(uid>=0); arena.drops.pending=uid; arena.player.position=arena.drops.entries[uid].position+Vector2(-42,24); arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation(); await shot("overflow")
	arena.bag.entries.clear(); arena.player.position=arena.drops.entries[uid].position+Vector2(0,20); arena.drops.pick(uid); arena.ui.toggle_character(); arena.bag.add("wood",3)
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="wood": arena.ui.show_item("bag","wood",i); break
	await shot("discard"); arena.ui.back()
	arena.set_phase("field"); arena.current_floor=0; arena.apply_floor(); arena.player.position=Vector2(224,440); arena.camera.reset_smoothing(); arena._update_sprite(); arena.feedback_time=0; arena.publish_presentation(); await shot("school")
	print("PASS: four actual rendered crafting, ground overflow, discard and school loose-loot states")
	arena.free(); paused=false; quit()
