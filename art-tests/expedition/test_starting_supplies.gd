extends RefCounted
# Explicit test fixture; finite physical shared storage, no recipe/balance changes.
const RACK_POINTS=[Vector2(744,384),Vector2(840,384),Vector2(936,384),Vector2(1032,384),Vector2(600,600),Vector2(696,600),Vector2(792,600),Vector2(888,600),Vector2(984,600)]
const STOCK = preload("res://expedition/data/test_starting_supplies.json")
static func install(arena) -> void:
	var home=arena.home_site
	if home.stations.has("test_supply_0"): return
	var spec: Dictionary=arena.construction.spec("shared_shelf")
	var old_root=home.current_root
	home.current_root=home.levels[0]
	var grids: Array=[]
	for i in range(RACK_POINTS.size()):
		var id: String="test_supply_"+str(i)
		var rect:=Rect2(RACK_POINTS[i],Vector2(48,72))
		home.add_station(id,"测试材料架"+str(i+1),Vector2(rect.get_center().x,rect.end.y),rect,spec.art,arena.construction.visual_size(spec,rect),0)
		var station: Dictionary=home.stations[id]
		station.grid=arena.Bag.new(spec.capacity[0],spec.capacity[1]); station.shared=true
		station.build_spec=spec.duplicate(true)
		var before: int=home.bodies.size(); home.add_body(rect,0); station.body=home.bodies[before]
		grids.append(station.grid)
	# Overflow uses the existing finite shared cabinet; never grow an invisible inventory.
	grids.append(arena.grid_for_store())
	for id in STOCK.data:
		var remaining: int=STOCK.data[id]
		for grid in grids:
			remaining=grid.add(id,remaining)
			if remaining==0: break
		assert(remaining==0,"Test starting supplies exceed finite storage: "+str(id))
	arena.sync_store(-1)
	home.current_root=old_root
	home.refresh()
