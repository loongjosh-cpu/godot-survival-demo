extends "res://expedition/verify_home_power.gd"
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame
	var stock=load("res://expedition/data/test_starting_supplies.json").data
	var sources=arena.construction.shared_sources()
	check(sources.size()==10,"nine finite shared test racks plus original cabinet")
	for id in stock:
		var total:=0
		for source in sources: total+=source.grid.count(id)
		check(total==int(stock[id]),"exact shared stock: "+str(id))
	check(arena.bag.count("wood")==3 and arena.bag.count("cloth_bag")==1,"starting backpack preserved")
	for spec in arena.construction.definitions():
		if spec.get("enabled",false): check(arena.construction.plan(spec).missing.is_empty(),"starting materials cover construction: "+str(spec.id))
	var before: int=sources[1].grid.count("wood")
	sources[1].grid.remove(0,1)
	load("res://expedition/test_starting_supplies.gd").install(arena)
	check(sources[1].grid.count("wood")==before-1,"install cannot refill existing racks")
	for i in range(9):
		var station: Dictionary=arena.home_site.stations["test_supply_"+str(i)]
		check(station.grid.columns==6 and station.grid.rows==8 and station.body.collision_layer==1,"real finite rack with active collision")
	print("STARTING SUPPLIES: ",checks," checks; failed=",failed)
	quit(1 if failed else 0)
