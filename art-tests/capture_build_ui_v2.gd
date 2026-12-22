extends SceneTree
var scene
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/build-ui-v2-"+name+".png")
func capture():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	scene.construction.open_catalog()
	await shot("wood")
	for item in scene.ui.panel.get_children():
		if item is Label: print("LABEL ",item.text.replace("\n"," / ")," ",item.position," ",item.size)
	var before: Array=scene.bag.entries.duplicate(true)
	scene.ui.panel.get_node("BuildCatalogue").get_child(0).get_node("BuildCard_shared_cabinet").pressed.emit()
	assert(scene.ui.menu_open and scene.construction.placing=="" and scene.bag.entries==before)
	await shot("shared-missing")
	scene.ui.construction_selection="advanced_cabinet"; scene.ui.rebuild()
	assert(scene.ui.panel.get_node("BeginPlacement").disabled)
	await shot("locked")
	scene.ui.construction_category="种植"; scene.ui.rebuild(); await shot("plants")
	scene.ui.construction_category="烹饪"; scene.ui.rebuild(); await shot("kitchen")
	scene.ui.construction_category="仓储"; scene.ui.construction_selection="wood_box"; scene.ui.rebuild()
	scene.ui.panel.get_node("BeginPlacement").pressed.emit()
	assert(not paused and scene.construction.placing=="wood_box" and scene.bag.entries==before)
	assert(scene.ui.back() and scene.construction.placing=="")
	print("PASS: catalogue selection, missing/locked details, categories and explicit placement preserve inventory")
	scene.free(); paused=false; quit()
