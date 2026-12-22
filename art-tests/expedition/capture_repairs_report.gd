extends "res://expedition/capture_home_raid.gd"
func verify():
	await setup();arena.bag.add("repair_kit",3)
	arena.home_durability.begin_battle();arena.raids.hit_facility("gate",110);arena.home_durability.hit("workbench",45)
	arena.home_durability.finish_battle(true,0,78);arena.ui.open_raid_report();await shot("report")
	arena.ui.back();near("gate");arena.repairs.open();await shot("repair-selection")
	arena.ui.back();arena.repairs.begin("gate");arena.repairs.advance_job("gate",2.5);arena.camera.zoom=Vector2(1,1);await shot("repair-progress")
	arena.repairs.open();await shot("repair-paused")
	arena.ui.back();near("workbench");var bench=arena.ui.workbench
	for i in range(bench.RECIPES.size()):
		if bench.RECIPES[i].id=="GEAR-025":bench.choice=i
	bench.open();bench.change_category(bench.CATEGORIES.find("工具"));await shot("repair-recipe")
	arena.free();paused=false;await process_frame;quit()

