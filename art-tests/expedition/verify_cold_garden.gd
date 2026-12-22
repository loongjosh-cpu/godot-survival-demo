extends "res://expedition/verify_home_power.gd"
func loads_off():
	for item in arena.power.loads.values(): item.enabled=false
	arena.power.dispatch(arena.world_time)
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false); await process_frame;arena.weather.force("clear",false)
	var home=arena.home_site; var power=arena.power; var system=arena.homestead
	var fridge:=make("fridge",Vector2(600,1080)); var freezer:=make("freezer",Vector2(720,1080)); var nursery:=make("nursery",Vector2(840,1080)); var greenhouse:=make("greenhouse",Vector2(936,1056)); var battery:=make("large_battery",Vector2(1176,1080))
	check(home.stations[fridge].grid.columns==6 and home.stations[fridge].grid.rows==8 and home.stations[freezer].grid.columns==10 and home.stations[freezer].grid.rows==12,"cold storage has exact finite forty-eight and hundred-twenty cells")
	check(home.stations[fridge].foot.size==Vector2(48,48) and home.stations[freezer].foot.size==Vector2(72,72),"fridge/freezer placement and collision follow two-by-two and three-by-three rules")
	check(home.stations[nursery].plants.size()==1 and home.stations[greenhouse].plants.size()==6 and home.stations[greenhouse].foot.size==Vector2(96,72),"nursery and greenhouse create one/six real planting slots with correct footprint")
	check(power.loads.size()==4 and power.charge==0 and power.dispatch(arena.world_time)==0,"four built loads register without free charge or free power")
	var shared:=true
	for source in arena.construction.shared_sources(): shared=shared and source.grid!=home.stations[fridge].grid and source.grid!=home.stations[freezer].grid
	check(shared and not home.stations[fridge].shared,"cold storage remains independent rather than silently shared recipe stock")
	loads_off(); power.loads["load_"+fridge].enabled=true; power.charge=1000
	var grid=home.stations[fridge].grid; var start: float=arena.world_time; assert(grid.add("potato",2,start+3600)==0); var used: float=power.consumed; advance(3600)
	check(grid.count("potato")==2 and is_equal_approx(grid.entries[0].expires_at,start+6480) and is_equal_approx(power.consumed-used,70),"one powered fridge hour ages food only point-two hour and consumes seventy Wh")
	near(fridge); home.interact(fridge); home.update_appearance(); var closed: Texture2D=load(home.stations[fridge].build_spec.art)
	var baseline: Vector2=home.stations[fridge].sprite.offset; var scale: Vector2=home.stations[fridge].sprite.scale
	check(paused and home.stations[fridge].sprite.texture!=closed,"interacting opens real cold inventory and open appearance")
	var deadline: float=grid.entries[0].expires_at; var clock: float=arena.world_time; await process_frame; await process_frame
	check(arena.world_time==clock and grid.entries[0].expires_at==deadline,"paused inventory does not age food or run calendar")
	arena.bag.entries.clear(); check(arena.transfer_from_store("potato") and arena.bag.expiry_for("potato")==deadline,"taking refrigerated food preserves its remaining expiry without reset")
	check(arena.transfer_from_bag(0) and grid.expiry_for("potato")==deadline,"putting food back does not refresh shelf life")
	arena.ui.back(); home.update_appearance(); check(home.stations[fridge].sprite.texture==closed and home.stations[fridge].sprite.offset==baseline and home.stations[fridge].sprite.scale==scale,"closing restores closed appearance without rescaling or moving base")
	grid.entries.clear(); start=arena.world_time; grid.add("potato",1,start+36000); grid.add("cabbage",1,start+720); power.charge=35; used=power.consumed; advance(7200)
	check(is_equal_approx(grid.expiry_for("potato"),start+37440) and is_equal_approx(power.consumed-used,35) and power.charge==0,"partial battery provides exactly half-hour refrigeration before normal ageing")
	check(grid.count("spoiled_food")==1 and grid.count("cabbage")==0,"food crossing actual remaining lifetime becomes spoiled during blackout")
	power.charge=1000; advance(3600); check(grid.count("spoiled_food")==1,"restored cooling cannot revive already spoiled food")
	loads_off(); power.loads["load_"+freezer].enabled=true; power.charge=1000; var frozen=home.stations[freezer].grid; start=arena.world_time; frozen.add_at("carrot",1,9,11,start+3600); used=power.consumed; advance(3600)
	check(is_equal_approx(frozen.expiry_for("carrot"),start+6480) and is_equal_approx(power.consumed-used,150),"freezer last cell stores actual food and uses identical point-two decay for hundred-fifty Wh")
	power.toggle("load_"+freezer); deadline=frozen.expiry_for("carrot"); used=power.consumed; advance(3600)
	check(frozen.count("spoiled_food")==1 and power.consumed==used,"switched-off freezer ages normally and consumes no electricity")
	loads_off(); power.loads["load_"+greenhouse].enabled=true; power.loads["load_"+nursery].enabled=true; power.charge=8000; arena.world_time=12*3600; arena.bag.entries.clear(); arena.bag.add("seeds",6); arena.bag.add("raw_water",6); near(greenhouse)
	home.stations[greenhouse].thermal.passive=18;home.stations[nursery].thermal.passive=18;home.stations[greenhouse].thermal.index=2;home.stations[nursery].thermal.index=2
	for i in range(6):
		restore_body(); assert(system.start_action(greenhouse,i,"sow","potato")); system.advance_job(system.job_key(greenhouse,i),5)
		restore_body(); assert(system.start_action(greenhouse,i,"water")); system.advance_job(system.job_key(greenhouse,i),5)
	check(home.stations[greenhouse].plants.all(func(plant): return not plant.crop.is_empty() and plant.water_until>arena.world_time),"all six slots support actual sow-and-water jobs without fake global crops")
	var station: Dictionary=home.stations[greenhouse]; var seedbed: Dictionary=home.stations[nursery]
	station.thermal.passive=18;seedbed.thermal.passive=18;station.thermal.index=floori(arena.world_time/21600);seedbed.thermal.index=station.thermal.index
	for plant in station.plants: plant.growth=0
	seedbed.plants[0].sow(system.crop("potato")); seedbed.plants[0].water_until=arena.world_time+86400
	used=power.consumed; advance(3600)
	check(is_equal_approx(station.plants[0].growth,1.2) and is_equal_approx(seedbed.plants[0].growth,1.2) and is_equal_approx(power.consumed-used,250),"powered greenhouse and nursery grow twenty percent faster for two-hundred-fifty total watts")
	check(system.climate(station,arena.world_time).temperature==22 and system.climate(seedbed,arena.world_time).temperature==22,"both integrated heaters supply the configured Celsius temperature")
	arena.bag.entries.clear(); arena.bag.add("fertilizer",1); near(greenhouse); restore_body(); assert(system.start_action(greenhouse,0,"fertilize")); system.advance_job(system.job_key(greenhouse,0),5); station.plants[0].growth=0; advance(3600)
	check(is_equal_approx(station.plants[0].growth,1.56),"fertilizer and facility speed bonuses multiply rather than add")
	station.plants[1].crop.temperature_min=20;station.plants[1].crop.temperature_max=30; var before: float=station.plants[1].growth; power.toggle("load_"+greenhouse); advance(3600)
	check(station.plants[1].growth==before and not system.climate(station,arena.world_time).heating,"explicit high-temperature test crop pauses when greenhouse power is off")
	power.toggle("load_"+greenhouse); advance(3600)
	check(is_equal_approx(station.plants[1].growth-before,1.0),"restored warm test crop grows for fifty minutes until sunset, then pauses for night")
	power.mount(greenhouse);power.toggle(greenhouse); power.toggle("load_"+greenhouse); check(power.lamps[greenhouse].enabled and not power.loads["load_"+greenhouse].enabled,"greenhouse body and attached lamp have independent device identities")
	near(greenhouse); system.open(greenhouse); await process_frame
	var inside:=true
	for i in range(6):
		var button=arena.ui.panel.get_node("PlantSlot%d" % i); inside=inside and Rect2(Vector2.ZERO,arena.ui.panel.size).encloses(button.get_rect())
	check(inside and paused,"six slot overview is entirely inside paused planting panel")
	await click(arena.ui.panel.get_node("PlantSlot5").get_global_rect().get_center()); check(arena.ui.selected_plant_slot==5,"native click selects sixth actual slot")
	arena.ui.back(); power.open(greenhouse); var list=arena.ui.panel.get_node("PowerDeviceList").get_child(0)
	check(list.has_node("PowerRow_load_"+greenhouse) and list.has_node("PowerRow_"+greenhouse),"power list exposes heater and lamp separately without duplicate row ids")
	arena.ui.back(); var solar:=make("small_solar",Vector2(1104,1248)); loads_off(); power.charge=0; arena.world_time=12*3600
	power.loads["load_"+fridge].enabled=true; power.loads["load_"+nursery].enabled=true; power.loads["load_"+fridge].priority=1; power.loads["load_"+nursery].priority=3
	check(power.dispatch(arena.world_time)==50 and power.powered(nursery) and not power.powered(fridge),"limited real hundred-W solar gives higher-priority nursery its full fifty W")
	power.loads["load_"+fridge].priority=3; power.loads["load_"+nursery].priority=1
	check(power.dispatch(arena.world_time)==70 and power.powered(fridge) and not power.powered(nursery),"priority change allocates real supply to fridge instead of splitting partial power")
	near(freezer); frozen.entries.clear(); frozen.add_at("gold",1,9,11); arena.bag.entries.clear(); home.interact(freezer); await process_frame
	var inside_grid: Rect2=Rect2(arena.ui.store_board.position,arena.ui.store_board.size*arena.ui.store_board.scale)
	check(Rect2(Vector2.ZERO,arena.ui.panel.size).encloses(inside_grid),"entire ten-by-twelve freezer grid fits the real storage panel")
	var last=arena.ui.store_board.get_child(0); var point: Vector2=last.get_global_rect().get_center()
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_RIGHT; event.pressed=pressed; event.position=root.get_final_transform()*point; event.global_position=event.position; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
	check(frozen.count("gold")==0 and arena.bag.count("gold")==1,"native right click takes item from actual last freezer cell")
	check(not arena.persistence_enabled,"cold and growing batch keeps gameplay saves off")
	print("COLD GARDEN CHECKS PASSED: ",checks); arena.free(); paused=false; quit(1 if failed else 0)


