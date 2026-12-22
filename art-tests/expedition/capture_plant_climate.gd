extends "res://expedition/verify_plant_climate.gd"
func shot(label: String):
	arena.camera.force_update_scroll();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/celsius-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false;var w=FixedWeather.new();w.fixed=18;w.force("clear",false);arena.weather=w
	var pot:=make("large_planter",Vector2(600,1104));var glass:=make("greenhouse",Vector2(888,1104));make("large_battery",Vector2(720,1248));var forecast:=make("weather_station",Vector2(1056,1248));arena.power.charge=6000
	install(pot,"cover");install(pot,"pad");install(pot,"shade");near(pot);arena.thermal.toggle(pot,"pad")
	var station: Dictionary=arena.home_site.stations[pot];station.plants[0].sow(arena.homestead.crop("chili"));station.plants[0].water_until=arena.world_time+86400;station.plants[0].growth=12;station.plants[1].sow(arena.homestead.crop("cucumber"));station.plants[1].water_until=arena.world_time+86400
	arena.camera.zoom=Vector2(1.7,1.7);arena.camera.global_position=station.position+Vector2(0,-24);arena.camera.reset_smoothing();arena.thermal.open(pot);await shot("controls");arena.ui.back()
	arena.homestead.open(pot);await shot("planter");arena.ui.back();near(pot);arena.power.open("");await process_frame;await process_frame;arena.ui.panel.get_node("PowerDeviceList").scroll_vertical=10000;await shot("power");arena.ui.back();near(glass);arena.thermal.open(glass);await shot("greenhouse");arena.ui.back()
	near(pot);arena.thermal.toggle(pot,"shade");await shot("attachments")
	near(pot);arena.thermal.ask_remove(pot,"cover");await shot("remove-confirm");arena.ui.close_notice(arena.ui.active_dialog);clear_ui()
	# Actual six-hour forecast uses the live model, not the fixed-temperature fixture.
	arena.weather=Weather.new(20261026);near(forecast);arena.utilities.open(forecast);await shot("forecast");arena.ui.back()
	arena.home_site.level=-1;arena.home_site.refresh();arena.player.position=Vector2(720,720);arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();await shot("basement")
	arena.home_site.level=1;arena.home_site.refresh();arena.player.position=Vector2(720,480);arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();await shot("balcony")
	arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=Vector2(168,408);arena.weather.force("rain",false);arena.camera.global_position=arena.player.position;arena.camera.reset_smoothing();await shot("field-rain")
	arena.free();paused=false;await process_frame;quit()
