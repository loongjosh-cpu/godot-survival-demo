extends SceneTree
var scene
func _initialize(): call_deferred("start")
func capture(name: String):
	await process_frame; await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/workbench-v5-"+name+".png")
func start():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	scene.player.position=Vector2(1056,564); var panel=scene.ui.workbench; panel.open()
	await capture("empty")
	panel.select_recipe(panel.RECIPES[0]); await capture("ready")
	panel.change_batch(1); await capture("batch-missing")
	panel.select_recipe(panel.RECIPES[9]); await capture("advanced")
	panel.change_category(2); await capture("category")
	panel.close(); scene.construction.open_catalog()
	var card=scene.ui.panel.get_node("BuildCatalogue").get_child(0).get_node("BuildCard_wood_box")
	assert(card.get_child(0).material!=null)
	scene.bag.add("wood",3); scene.ui.rebuild()
	card=scene.ui.panel.get_node("BuildCatalogue").get_child(0).get_node("BuildCard_wood_box")
	assert(card.get_child(0).material==null)
	assert(scene.ui.panel.get_node("BuildCatalogue").get_child(0).get_node("BuildCard_iron_cabinet").get_child(0).material!=null)
	await process_frame; await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/build-ui-v3-grey.png")
	print("PASS: rendered manufacture states and grey building catalogue")
	scene.free(); quit()
