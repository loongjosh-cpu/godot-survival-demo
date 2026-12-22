extends "res://expedition/school_run.gd"
# Dedicated fixture scene only: normal school.tscn keeps day one and normal raid calendar.
func _ready():
	super._ready()
	var target: float=raids.Schedule.FIRST-600;var offset:=target-world_time
	var grids: Array=[bag]
	for grid in storage_grids.values():grids.append(grid)
	for station in home_site.stations.values():
		if station.has("grid") and not grids.has(station.grid):grids.append(station.grid)
	for grid in grids:
		for entry in grid.entries:
			if entry.has("expires_at"):entry.expires_at+=offset
	for entry in drops.entries.values():
		if entry.has("expires_at"):entry.expires_at+=offset
	world_time=target;Bag.calendar=world_time;merchant.sync(world_time);raids.schedule.stage="lockdown";raids.blocked_work=false
	install_defense_fixture()
	player.position=home_site.GATE_POINT-Vector2(0,52);facing=Vector2.DOWN;camera.reset_smoothing()
	message("防御测试：已预放门外炮塔与充电蓄电箱；约100现实秒后来袭")
	publish_presentation()

func install_defense_fixture():
	add_test_facility("test_defense_turret","automatic_turret",home_site.GATE_RECT.end+Vector2(0,48))
	add_test_facility("test_defense_battery","small_battery",Vector2(1104,1080))
	power.charge=power.capacity();power.dispatch(world_time)
	home_durability.sync();home_site.refresh()
func add_test_facility(id: String,type: String,point: Vector2):
	if home_site.stations.has(id):return
	var spec: Dictionary=construction.spec(type);var rect: Rect2=construction.bounds(spec,point)
	home_site.current_root=home_site.levels[0]
	home_site.add_station(id,spec.name+"（防御测试）",Vector2(rect.get_center().x,rect.end.y),rect,spec.art,construction.visual_size(spec,rect),0)
	var station: Dictionary=home_site.stations[id];station.build_spec=spec.duplicate(true);station.test_fixture=true
	var before: int=home_site.bodies.size();home_site.add_body(rect,0);station.body=home_site.bodies[before]
	homestead.on_built(id,spec)
