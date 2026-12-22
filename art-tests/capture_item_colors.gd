extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/item-colors-v1-"+name+".png")
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.bag.entries.clear(); arena.bag.add("bandage",2); arena.bag.add("medicine",1); arena.bag.add("electronics",2)
	arena.ui.toggle_character(); arena.ui.show_item("bag","medicine",1); await shot("inventory")
	var overlay:=Control.new(); overlay.z_index=4095; arena.ui.add_child(overlay)
	for i in range(3):
		var id: String=["wood","bandage","medicine"][i]
		var tooltip=load("res://expedition/item_tooltip.gd").build(arena.ui,id)
		tooltip.scale=Vector2.ONE*0.9; tooltip.position=Vector2(4+i*159,60); overlay.add_child(tooltip)
	await shot("tooltip-samples"); overlay.queue_free(); arena.ui.back()
	arena.player.position=Vector2(1056,564); var work=arena.ui.workbench
	work.open(); work.select_recipe(work.RECIPES[9]); await shot("crafting"); work.close()
	arena.construction.open_catalog(); arena.ui.construction_selection="iron_cabinet"; arena.ui.rebuild(); await shot("building")
	print("PASS: four actual UI renders including deliberate tooltip component samples")
	arena.free(); paused=false; quit()
