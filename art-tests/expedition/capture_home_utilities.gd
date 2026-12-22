extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/home-utilities-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var rain:=make("rain_collector",Vector2(600,1104));var tank:=make("water_tank",Vector2(744,1104));var wind:=make("wind_generator",Vector2(888,1104));var forecast:=make("weather_station",Vector2(1056,1104));make("manufacturing_table",Vector2(600,1248));make("advanced_cabinet",Vector2(744,1248));make("large_battery",Vector2(936,1248));var generator:=make("small_generator",Vector2(1080,1248))
	arena.weather.force("rain",true);arena.world_time=12*3600;arena.power.charge=3000;arena.power.dispatch(arena.world_time);arena.home_site.stations[rain].grid.add("raw_water",8)
	near(wind);arena.camera.zoom=Vector2(1.5,1.5);arena.camera.reset_smoothing();arena.camera.force_update_scroll();await shot("world")
	near(rain);arena.utilities.open(rain);await shot("rain");arena.ui.back();arena.home_site.stations[tank].grid.add("water",12);near(tank);arena.utilities.open(tank);await shot("tank");arena.ui.back()
	arena.weather=load("res://systems/home_weather.gd").new(4458);near(forecast);arena.utilities.open(forecast);await shot("forecast");arena.ui.back();arena.weather.force("rain",true)
	near(generator);arena.bag.entries.clear();arena.bag.add("diesel",2);arena.bag.add("gasoline",1);arena.power.selected_fuels[generator]="diesel";arena.power.open(generator);await shot("power");arena.ui.panel.get_node("PowerDeviceList").scroll_vertical=1000;await shot("fuel");arena.ui.back()
	arena.ui.construction_category="水源";arena.ui.construction_selection="rain_collector";arena.construction.open_catalog();await shot("construction");arena.ui.back()
	arena.free();paused=false;await process_frame;quit()
