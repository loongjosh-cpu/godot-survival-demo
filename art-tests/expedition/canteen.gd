extends RefCounted
const State=preload("res://expedition/canteen_state.gd")
static func apply(arena,index: int,action: String,container:=false,expected: Dictionary={}) -> bool:
	if arena.phase=="ended" or index<0 or index>=arena.bag.entries.size():return false
	var entry: Dictionary=arena.bag.entries[index]
	if entry.id!="canteen" or (not expected.is_empty() and entry!=expected):return false
	var amount:=State.servings(entry)
	if action=="drink":
		arena.survival.calendar=arena.world_time;arena.survival.resolve_time()
		if amount<=0:arena.message("水壶已空，请先补充净水");return false
		if arena.survival.water>=100:arena.message("当前无需饮水");return false
		arena.survival.drink();entry.water_servings=amount-1;arena.survival.resolve_time()
	elif action in ["fill","withdraw"]:
		if container and (not arena.ui.menu_open or not arena.accessible_store()):return false
		var grid=arena.current_grid() if container else arena.bag
		if grid==null:return false
		if action=="fill":
			if amount>=State.capacity():arena.message("水壶已满");return false
			if grid.count("water")<1:arena.message("该来源没有净水");return false
			for i in range(grid.entries.size()):
				if grid.entries[i].id=="water":grid.remove(i,1);break
			entry.water_servings=amount+1
		else:
			if amount<=0:arena.message("水壶已空");return false
			if container and arena.phase=="home" and arena.ui.page!="trunk" and arena.construction.readonly():return false
			if not grid.accepts("water"):return false
			var probe=arena.Bag.new(grid.columns,grid.rows)
			if not probe.restore(grid.entries.duplicate(true)) or probe.add("water",1)>0:arena.message("目标空间不足，净水仍留在壶内");return false
			if grid==arena.bag:probe.entries[index].water_servings=amount-1
			else:entry.water_servings=amount-1
			grid.entries=probe.entries
			if grid==arena.bag:entry=grid.entries[index]
		if container:arena.sync_current_store()
	else:return false
	arena.ui.selected=arena.bag.entries.find(entry);arena.ui.rebuild();arena.publish_presentation();arena.save_run();return true
