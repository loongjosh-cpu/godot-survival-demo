extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/tool-pack-v2-"+name+".png")
func index_of(id: String) -> int:
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id: return i
	return -1
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.ui.toggle_character(); arena.ui.show_item("bag","cloth_bag",index_of("cloth_bag")); await shot("initial-twenty")
	assert(arena.backpacks.equip(index_of("cloth_bag"),3)); arena.ui.show_item("tool","cloth_bag",3); await shot("cloth-in-tool-slot")
	arena.bag.add("canvas_pack",1); assert(arena.backpacks.equip(index_of("canvas_pack"),1)); await shot("canvas-thirty")
	arena.bag.add_at("gold",1,5,4); arena.ui.rebuild(); arena.ui.show_item("tool","canvas_pack",1); await shot("unequip-blocked")
	arena.bag.entries.clear(); arena.bag.add("wood",3); assert(arena.backpacks.unequip()); arena.ui.show_item("bag","canvas_pack",index_of("canvas_pack")); await shot("returned-twenty")
	print("PASS: five actual rendered initial, common-tool-slot, expanded and unequipped states")
	arena.free(); paused=false; quit()
