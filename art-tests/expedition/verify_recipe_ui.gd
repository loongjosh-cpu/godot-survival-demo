extends SceneTree
var scene
var checks:=0
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func verify():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	check(scene.bag.count("wood")==3,"normal test entry supplies exactly three wood")
	scene.player.position=Vector2(1056,564); var panel=scene.ui.workbench; panel.open()
	await process_frame; await process_frame
	check(paused and panel.active,"manufacturing screen keeps world paused")
	check(panel.recipe_buttons.size()==panel.RECIPES.size() and panel.frame.find_children("RecipeCategory","OptionButton",true,false).size()==1,"all current icon presets have a dedicated category selector")
	var icons:=true
	for card in panel.recipe_buttons: icons=icons and card.icon!=null and card.text==""
	check(icons,"every preset card presents an icon, with names available as tooltip")
	var bar=panel.recipe_scroll.get_v_scroll_bar()
	check(bar.visible and bar.max_value>bar.page,"rightmost recipe column has real overflow scrollbar")
	panel.recipe_scroll.scroll_vertical=1000; await process_frame
	var offset: int=panel.recipe_scroll.scroll_vertical
	check(offset>0,"recipe list scrolls to later presets")
	var before_left: Array=panel.left.entries.duplicate(true); var before_bag: Array=scene.bag.entries.duplicate(true)
	panel.recipe_buttons[9].pressed.emit(); await process_frame; await process_frame
	check(panel.choice==9 and panel.left.entries==before_left and scene.bag.entries==before_bag,"unavailable recipe reports missing materials without partial transfer")
	check(panel.recipe_scroll.scroll_vertical==offset,"recipe choice retains scrollbar position")
	var previews:=0; var bounded:=true
	for child in panel.frame.get_children():
		if child is TextureRect:
			previews+=1; bounded=bounded and child.size.x<=64 and child.size.y<=44
	check(previews==4 and bounded,"selected product and three ingredients use bounded image previews")
	check(panel.surfaces.left.size==Vector2(114,114) and not panel.surfaces.has("right"),"raw-material 6x6 remains fully visible with no output-storage grid")
	var inside:=true
	for source in ["left","bag"]:
		var board=panel.surfaces[source]; inside=inside and Rect2(Vector2.ZERO,panel.frame.size).encloses(Rect2(board.position,board.size*board.scale))
	check(inside,"real inventories fit inside manufacturing frame without clipping")
	var count=panel.frame.get_node("BatchCount"); var craft=panel.frame.get_node("CraftButton")
	check(count.position.y+count.size.y+6<=craft.position.y,"batch selector and craft button retain a clear six-pixel gap")
	var filter=panel.frame.get_node("RecipeCategory")
	check(filter.position.x+filter.size.x<=456 and filter.position.y+filter.size.y+6<=panel.recipe_scroll.position.y,"category control fits its sidebar and does not crowd scrolling cards")
	count.get_children()[2].pressed.emit()
	count=panel.frame.get_node("BatchCount")
	check(panel.batch_count==2 and count.get_node("Value").text=="2","new plus control updates actual recipe quantity")
	count.get_children()[0].pressed.emit()
	count=panel.frame.get_node("BatchCount")
	check(panel.batch_count==1 and count.get_node("Value").text=="1","new minus control restores one batch")
	check(panel.order.issue.contains("缺少") and panel.order.issue.contains("木板"),"missing preview identifies material names and quantities")
	panel.change_category(1); await process_frame; await process_frame
	check(panel.recipe_buttons.size()==5,"basic-material category narrows the icon list")
	panel.change_category(2); await process_frame; await process_frame
	check(panel.recipe_buttons.size()==6,"structural category includes existing components and three advanced materials")
	panel.change_category(0); await process_frame; await process_frame
	panel.left.entries.clear(); scene.bag.entries.clear(); scene.bag.add("wood",2); scene.stash={"wood":1}; scene.storage_grids.clear()
	panel.select_recipe(panel.RECIPES[0]); await process_frame; await process_frame
	check(panel.left.count("wood")==3 and scene.bag.count("wood")==0 and scene.grid_for_store().count("wood")==0,"recipe click automatically moves shared and backpack materials into the physical tray")
	panel.select_recipe(panel.RECIPES[0]); await process_frame
	check(panel.left.count("wood")==3,"repeated recipe click does not duplicate or overfill ingredients")
	panel.left.entries.clear(); scene.bag.entries.clear(); scene.bag.add("wood",3); panel.rebuild()
	await process_frame; await process_frame
	var widget=panel.surfaces.bag.get_children()[0]
	var start: Vector2=widget.global_position+Vector2(8,8)
	mouse(start,true); await process_frame
	motion(start+Vector2(38,25),true); await process_frame; await process_frame
	check(root.gui_is_dragging(),"actual mouse drag picks up backpack material")
	var destination: Vector2=panel.surfaces.left.global_position+Vector2(8,8)
	motion(destination,true); await process_frame; await process_frame
	mouse(destination,false); await process_frame; await process_frame
	check(scene.bag.count("wood")==0 and panel.left.count("wood")==3,"native drag commits backpack material into left 6x6 grid")
	widget=panel.surfaces.left.get_children()[0]; start=widget.global_position+Vector2(8,8)
	mouse(start,true); await process_frame; motion(start+Vector2(38,25),true); await process_frame; await process_frame
	destination=panel.surfaces.bag.global_position+Vector2(8,8)
	motion(destination,true); await process_frame; await process_frame; mouse(destination,false); await process_frame; await process_frame
	check(scene.bag.count("wood")==3 and panel.left.count("wood")==0,"native drag returns unused input material without loss")
	var card_point: Vector2=panel.recipe_buttons[0].global_position+Vector2(25,18)
	motion(card_point,false); mouse(card_point,true); await process_frame; mouse(card_point,false); await process_frame; await process_frame
	check(panel.left.count("wood")==3 and scene.bag.count("wood")==0,"actual recipe-card mouse click fills the input tray")
	panel.close(); scene.free(); paused=false; await process_frame
	print("RECIPE UI CHECKS PASSED: ",checks); quit()
func mouse(point: Vector2,pressed: bool):
	var event:=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position=root.get_final_transform()*point; event.global_position=event.position; Input.parse_input_event(event); Input.flush_buffered_events()
func motion(point: Vector2,held: bool):
	var event:=InputEventMouseMotion.new(); event.position=root.get_final_transform()*point; event.global_position=event.position; event.relative=Vector2(38,25); event.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event); Input.flush_buffered_events()

