extends "res://expedition/verify_tool_backpack.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	arena.bag.entries.clear(); arena.bag.add("expedition_pack",1); arena.ui.toggle_character(); await process_frame
	await drag(cargo("expedition_pack"),slot(3).get_global_rect().get_center())
	check(arena.bag.columns==8 and arena.backpacks.equipped=="expedition_pack","native drag equips expedition pack into forty visible cells")
	assert(arena.bag.add_at("gold",1,7,4)==0); arena.ui.rebuild(); await process_frame
	var point: Vector2=arena.ui.board.get_global_transform()*Vector2(8,8)
	await drag(cargo("gold"),point)
	check(arena.bag.entries[index_of("gold")].x==0 and arena.bag.entries[index_of("gold")].y==0,"native character drag reaches scaled eighth column and moves back to first")
	assert(arena.bag.add_at("paper",1,7,4)==0); arena.ui.rebuild(); await process_frame
	var before: Array=arena.bag.entries.duplicate(true)
	check(not arena.backpacks.unequip() and arena.bag.entries==before and arena.bag.columns==8,"forty-to-twenty shrink refuses eighth-column cargo without loss")
	arena.ui.back(); var home=arena.home_site; arena.player.position=home.approach("storage",arena.player.position); arena.home_site.interact("storage"); await process_frame
	var storage=arena.grid_for_store(); storage.entries.clear()
	await drag(cargo("paper"),arena.ui.store_board.get_global_transform()*Vector2(8,8))
	check(arena.bag.count("paper")==0 and storage.count("paper")==1,"native storage drag transfers eighth-column item through scaled forty-cell bag")
	arena.ui.back(); var bench=arena.ui.workbench; arena.player.position=home.approach("workbench",arena.player.position); bench.open(); bench.left.entries.clear(); assert(arena.bag.add_at("wood",3,7,4)==0); bench.rebuild(); await process_frame
	var widget
	for child in bench.surfaces.bag.get_children():
		if child is Button and child.get("item_id")=="wood": widget=child
	assert(widget!=null)
	await drag(widget.get_global_rect().get_center(),bench.surfaces.left.get_global_transform()*Vector2(8,8))
	check(bench.left.count("wood")==3 and arena.bag.count("wood")==0,"native production drag transfers eighth-column material into real input tray")
	check(Rect2(Vector2.ZERO,bench.frame.size).encloses(Rect2(bench.surfaces.bag.position,bench.surfaces.bag.size*bench.surfaces.bag.scale)),"forty-cell production inventory remains fully inside frame")
	bench.close(); print("FORTY PACK CHECKS PASSED: ",checks); arena.free(); paused=false; quit(1 if failed else 0)
