extends "res://expedition/verify_home_raid.gd"
class WeatherProbe:
	extends "res://systems/home_weather.gd"
	var fixed_temperature:=0.0
	func temperature(_time: float) -> float:return fixed_temperature
func verify():
	await setup();arena.raids.enabled=false;arena.ui.menu_open=false;paused=false
	var weather=WeatherProbe.new();arena.weather=weather;arena.player.position=Vector2(888,1056);arena.home_site.level=0
	weather.fixed_temperature=-10;weather.force("clear",false)
	check(arena.home_site.environment().temperature==-10 and not arena.exposure_environment().danger,"freezing ambient temperature alone does not expose character to illness")
	var energy: float=arena.survival.energy;var stamina: float=arena.stamina_limit();var health: float=arena.health
	arena.advance_calendar(7200)
	check(arena.medical.cold_exposure==0 and not arena.medical.diseases.has("cold"),"two hours of dry freezing weather cannot cause cold")
	check(arena.survival.energy==energy and arena.stamina_limit()==stamina and arena.health==health,"temperature adds no energy stamina or health penalty")
	weather.fixed_temperature=45;arena.advance_calendar(3600)
	check(not arena.exposure_environment().danger and arena.medical.diseases.is_empty(),"hot weather adds no heat illness")
	weather.fixed_temperature=20;weather.force("rain",false);arena.medical.roll=func():return .99
	check(arena.exposure_environment().danger,"unsheltered rain remains dangerous even when warm")
	restore_body();arena.advance_calendar(3600)
	check(arena.medical.cold_exposure==3600,"rain exposure keeps original game-calendar accumulation")
	arena.player.position=Vector2(600,552);check(not arena.exposure_environment().danger,"indoor shelter blocks rain exposure")
	restore_body();arena.advance_calendar(1800)
	check(arena.medical.cold_exposure==0,"thirty safe minutes clear partial rain exposure")
	arena.player.position=Vector2(888,1056)
	arena.medical.roll=func():return 0.0
	restore_body();arena.advance_calendar(7200)
	check(arena.medical.diseases.has("cold"),"rain can still trigger the original cold condition")
	check(arena.stamina_limit()==80 and arena.medical.damage_rate(arena.world_time)==0,"cold retains stamina penalty and no direct temperature damage")
	check(arena.medical.treat("herbal_decoction",100,arena.world_time).effective and not arena.medical.diseases.has("cold"),"existing remedy cures rain-triggered cold")
	check(not arena.persistence_enabled,"temperature role keeps saves disabled")
	arena.free();paused=false;await process_frame;print("TEMPERATURE ROLE: ",checks," checks; failed=",failed);quit(1 if failed else 0)
