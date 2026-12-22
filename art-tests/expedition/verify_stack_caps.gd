extends "res://expedition/verify_home_raid.gd"
func verify():
	var items=preload("res://expedition/items.gd");var valid:=true;var threes:=0
	for id in items.DATA.data:
		var info: Dictionary=items.info(id);valid=valid and info.stack>=1 and info.stack<=5
		if info.stack==3:threes+=1
	check(valid and threes>items.DATA.data.size()/2,"all item stacks are capped at five with majority three")
	var bag=load("res://expedition/bag.gd").new(4,5)
	check(bag.add("wood",8)==0 and bag.entries.size()==3 and bag.count("wood")==8,"eight wood occupies three real stacks without quantity loss")
	check(bag.entries[0].quantity==3 and bag.entries[1].quantity==3 and bag.entries[2].quantity==2,"wood stacks are three three two")
	bag.entries.clear();bag.add("wood",2);bag.add("wood",2)
	check(bag.entries.size()==2 and bag.entries[0].quantity==3 and bag.entries[1].quantity==1,"merging fills only to three and keeps remainder")
	var small=load("res://expedition/bag.gd").new(1,1)
	check(small.add("wood",5)==2 and small.count("wood")==3,"full cell returns exact overflow rather than hiding extra items")
	check(items.info("gold").stack==5 and items.info("cloth_bag").stack==1 and items.info("power_module").stack==2,"existing five two and single-item exceptions are preserved")
	await setup();var bench=arena.ui.workbench;arena.bag.entries.clear();arena.bag.add("iron",2);near("workbench")
	for i in range(bench.RECIPES.size()):
		if bench.RECIPES[i].id=="MAT-003":bench.choice=i
	var iron_before: int=arena.bag.count("iron")
	for source in arena.construction.shared_sources():iron_before+=source.grid.count("iron")
	check(bench.approve(),"manufacturing can source required materials under lower cap")
	bench.order.advance(10,arena.survival,arena.advance_calendar)
	var iron_after: int=arena.bag.count("iron")
	for source in arena.construction.shared_sources():iron_after+=source.grid.count("iron")
	check(arena.bag.count("fasteners")==1 and iron_before-iron_after==2,"manufacturing preserves confirmed two-to-one recipe across real shared and backpack sources")
	arena.bag.entries.clear();arena.bag.add("wood",3);arena.ui.page="character";arena.ui.menu_open=true;arena.ui.rebuild()
	var data: Dictionary=arena.ui.drag_data("bag","wood",0,true)
	check(data.quantity==1,"Ctrl split still takes one from three-stack")
	arena.ui.drop("bag",Vector2(38,0),data)
	check(arena.bag.count("wood")==3 and arena.bag.entries.size()==2 and arena.bag.entries[0].quantity==2,"single split conserves three items across two cells")
	data=arena.ui.drag_data("bag","wood",1);arena.ui.drop_on_item("bag",0,Vector2(3,3),data)
	check(arena.bag.count("wood")==3 and arena.bag.entries.size()==1,"same-kind drag merges back to exact cap")
	data=arena.ui.drag_data("bag","wood",0,true,true)
	check(data.quantity==2,"Shift split takes rounded-up half of three")
	arena.ui.drop("bag",Vector2(38,0),data)
	check(arena.bag.count("wood")==3 and arena.bag.entries[0].quantity==1 and arena.bag.entries[1].quantity==2,"half split respects reduced cap and preserves quantity")
	arena.ui.back();arena.free();paused=false;await process_frame;print("STACK CAPS: ",checks," checks; failed=",failed);quit(1 if failed else 0)
