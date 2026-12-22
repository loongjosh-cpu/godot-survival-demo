extends Node2D
const Bag=preload("res://expedition/bag.gd")
const WaterGrid=preload("res://expedition/water_grid.gd")
const Filter=preload("res://expedition/filter_state.gd")
var arena
var selected:=""
var rotors: Dictionary={}
var rain_phase:=0.0
func register(id: String,definition: Dictionary) -> void:
	var station: Dictionary=arena.home_site.stations[id]
	if definition.kind in ["rain_collector","water_tank"]:
		station.grid=WaterGrid.new(definition.capacity[0],definition.capacity[1]);station.grid.raw_allowed=definition.kind=="rain_collector";station.shared=false
		station.rain_progress=0.0
		if definition.kind=="rain_collector":station.filter={"id":"filter_module","quantity":1,"filter_uses":10}
	if definition.id=="wind_generator":
		var rotor:=Sprite2D.new();rotor.texture=load("res://expedition/art/home/wind_rotor-runtime-v1.png");rotor.scale=Vector2.ONE*36/rotor.texture.get_width();rotor.z_index=2001;arena.home_site.levels[station.floor].add_child(rotor);rotors[id]=rotor
func open(id: String) -> void:
	if not arena.home_site.accessible(id):return
	selected=id;arena.stop_sleep();arena.stop_leisure();arena.cancel_command();arena.construction.selected_storage=id
	arena.ui.page="forecast" if arena.home_site.stations[id].kind=="weather_station" else "water";arena.ui.menu_open=true;arena.ui.rebuild()
func collect(station: Dictionary,start: float,finish: float) -> void:
	if arena.weather.at(start).kind!="rain":return
	var probe=Bag.new(4,4);probe.entries=station.grid.entries.duplicate(true)
	if probe.add("raw_water",1)>0:return
	var remaining:=finish-start
	while remaining>.000001:
		var use:=minf(remaining,3600-float(station.rain_progress));station.rain_progress+=use;remaining-=use
		if station.rain_progress>=3600-.000001:
			station.rain_progress=0.0
			if station.grid.add("raw_water",1)>0:return
			probe.entries=station.grid.entries.duplicate(true)
			if probe.add("raw_water",1)>0:return
func refresh_forecast(id: String,now: float) -> void:
	if arena.power.powered(id):
		var station: Dictionary=arena.home_site.stations[id];var signature: String="%d:%d:%s:%s" % [arena.weather.seed_value,floori(now/21600),arena.weather.override_kind,arena.weather.override_wind]
		if station.get("forecast_signature","")!=signature:
			station.forecast=arena.weather.forecast(now);station.forecast_signature=signature
		station.observed_at=now
func advance(start: float,finish: float) -> void:
	for id in arena.home_site.stations:
		var station: Dictionary=arena.home_site.stations[id]
		if station.get("destroyed",false) or station.get("maintenance",false):continue
		if station.get("kind","")=="rain_collector":collect(station,start,finish)
		if station.get("kind","")=="weather_station":refresh_forecast(id,start)
func filter_water(all: bool=false) -> int:
	var station: Dictionary=arena.home_site.stations[selected]
	if arena.defending() or station.get("maintenance",false) or not arena.home_site.accessible(selected):return 0
	var uses:=Filter.uses(station.get("filter",{"filter_uses":0}));var amount:=mini(station.grid.count("raw_water"),uses)
	if not all:amount=mini(amount,1)
	var original: Array=station.grid.entries.duplicate(true);var done:=0
	for i in range(station.grid.entries.size()-1,-1,-1):
		if station.grid.entries[i].id!="raw_water":continue
		var entry: Dictionary=station.grid.entries[i];var take:=mini(int(entry.quantity),amount-done)
		if take<=0:break
		# Convert a whole stack in place, or preflight one split at a time.
		if take==int(entry.quantity):entry.id="water";done+=take
		else:
			for j in range(take):
				station.grid.remove(i,1)
				if station.grid.add("water",1)>0:
					station.grid.entries=original;arena.ui.notice("储水格不足，请先取走部分水");return 0
				done+=1
	if done>0:
		station.filter.filter_uses=uses-done
		if station.filter.filter_uses==0:station.filter={}
	arena.ui.rebuild();return done
func install_filter() -> bool:
	var station: Dictionary=arena.home_site.stations[selected]
	if arena.defending() or station.get("maintenance",false) or not arena.home_site.accessible(selected):return false
	var sources: Array=[{"grid":arena.bag}];sources.append_array(arena.construction.shared_sources())
	for source in sources:
		for i in range(source.grid.entries.size()):
			var entry: Dictionary=source.grid.entries[i]
			if entry.id!="filter_module" or Filter.uses(entry)<=0:continue
			var incoming: Dictionary=entry.duplicate(true);incoming.quantity=1
			var probe=Bag.new(arena.bag.columns,arena.bag.rows);probe.entries=arena.bag.entries.duplicate(true)
			if source.grid==arena.bag:probe.remove(i,1)
			if not station.filter.is_empty() and probe.add("filter_module",1,-1,station.filter)>0:arena.ui.notice("背包装不下旧滤芯");return false
			source.grid.remove(i,1)
			if not station.filter.is_empty():
				var remaining: int=arena.bag.add("filter_module",1,-1,station.filter);assert(remaining==0)
			station.filter=incoming;arena.sync_store(-1);arena.ui.rebuild();return true
	arena.ui.notice("缺少可用过滤组件");return false
func remove_filter() -> bool:
	var station: Dictionary=arena.home_site.stations[selected]
	if arena.defending() or station.get("maintenance",false) or station.filter.is_empty() or not arena.home_site.accessible(selected):return false
	if arena.bag.add("filter_module",1,-1,station.filter)>0:arena.ui.notice("背包装不下滤芯");return false
	station.filter={};arena.ui.rebuild();return true
func _process(delta: float) -> void:
	if not get_tree().paused:rain_phase=fmod(rain_phase+delta*95,270)
	queue_redraw()
	for id in rotors.keys():
		var station: Dictionary=arena.home_site.stations.get(id,{})
		if station.is_empty() or station.get("destroyed",false):rotors[id].queue_free();rotors.erase(id);continue
		var rotor: Sprite2D=rotors[id]
		if rotor.get_parent()!=arena.home_site.levels[station.floor]:rotor.reparent(arena.home_site.levels[station.floor])
		rotor.position=station.position+Vector2(0,-station.size.y+8)
		if not get_tree().paused and not station.get("maintenance",false) and arena.weather.at(arena.world_time).wind and arena.power.devices[id].enabled:rotor.rotation+=delta*2.5
func _draw() -> void:
	if arena.phase not in ["home","field"] or arena.weather.at(arena.world_time).kind!="rain":return
	if arena.phase=="field" and arena.outdoor_environment().indoor:return
	var inverse: Transform2D=get_canvas_transform().affine_inverse()
	for i in range(42):
		var screen:=Vector2(fmod(i*137.0+rain_phase*.25,480),fmod(i*71.0+rain_phase,270));var world: Vector2=inverse*screen
		if arena.phase=="home" and arena.home_site.environment_at(world,arena.home_site.level,arena.world_time).indoor:continue
		draw_line(world,world+Vector2(-2,6),Color(.55,.7,.8,.45),.65)
