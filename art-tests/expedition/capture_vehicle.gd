extends "res://expedition/capture_garage.gd"
func image_out(label: String):
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/vehicle-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	supply("repair");arena.garage.begin_recipe("repair");complete()
	make("large_battery",Vector2(720,1104));arena.power.charge=4000
	for id in ["gas_car","electric_car","motorcycle"]:
		supply(id);arena.garage.begin_recipe(id);complete()
	near("garage");arena.bag.entries.clear();arena.bag.add("gasoline",2);arena.garage.load_fuel("gas_car","gasoline");arena.garage.target_car="gas_car";arena.garage.open_vehicles();await image_out("fuel");arena.ui.back()
	arena.garage.trunk("gas_car").add("wood",3);arena.garage.trunk("gas_car").add("filter_module",1,-1,{"filter_uses":4});arena.garage.open_cargo("gas_car");await image_out("home-trunk");arena.ui.back()
	arena.garage.choose("gas_car");arena.player.position=arena.home_site.ARRIVAL;restore_body();arena.ui.page="departure";arena.ui.menu_open=true;arena.ui.rebuild();await image_out("departure");arena.ui.back();arena.deploy()
	arena.current_floor=0;arena.apply_floor();arena.player.position=arena.exits[0];arena.garage.open_cargo("gas_car");await image_out("field-trunk");arena.ui.back()
	arena.extract();near("garage");arena.home_durability.begin_battle();arena.home_durability.hit("garage",300);arena.home_durability.ledger.live=false;arena.garage.open_vehicles();await image_out("destroyed-access")
	arena.free();paused=false;await process_frame;quit()
