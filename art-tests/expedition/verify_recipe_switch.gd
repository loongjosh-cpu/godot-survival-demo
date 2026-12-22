extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var panel=arena.ui.workbench
	arena.player.position=Vector2(1056,564); panel.open()
	var sources=arena.construction.shared_sources()
	var wood: Array=[]
	for source in sources: wood.append(source.grid.count("wood"))
	panel.select_recipe(panel.RECIPES[0]); check(panel.left.count("wood")==3,"first recipe fills wood")
	panel.select_recipe(panel.RECIPES[1]); check(panel.left.count("wood")==0 and panel.left.count("iron")==3,"switch removes old ingredients and loads new recipe")
	for i in range(sources.size()): check(sources[i].grid.count("wood")==wood[i],"wood refunded to exact source "+str(i))
	panel.select_recipe(panel.RECIPES[0]); check(panel.left.count("iron")==0 and panel.left.count("wood")==3,"switch back does not accumulate ingredients")
	panel.select_recipe(panel.RECIPES[0]); check(panel.left.count("wood")==3,"same recipe does not duplicate allocation")
	# Fill all possible refund destinations after the original stack has been removed.
	for source in sources:
		source.grid.entries.clear()
		for y in range(source.grid.rows):
			for x in range(source.grid.columns): source.grid.add_at("paper",20,x,y)
	arena.sync_store(-1)
	arena.bag.entries.clear()
	for y in range(arena.bag.rows):
		for x in range(arena.bag.columns): arena.bag.add_at("paper",20,x,y)
	panel.select_recipe(panel.RECIPES[1])
	check(panel.spec().id=="MAT-001" and panel.left.count("wood")==3,"full refund destinations reject switch without losing materials")
	panel.close(); await process_frame
	check(arena.ui.power_shortcut.visible,"home HUD shows power icon")
	arena.ui.power_shortcut.pressed.emit(); await process_frame
	check(arena.ui.page=="power" and arena.ui.menu_open and paused,"power icon opens paused global power overview without proximity")
	arena.ui.back(); arena.set_phase("field"); await process_frame
	check(not arena.ui.power_shortcut.visible,"power icon hidden outside home")
	print("RECIPE SWITCH / POWER: ",checks," checks; failed=",failed); quit(1 if failed else 0)
