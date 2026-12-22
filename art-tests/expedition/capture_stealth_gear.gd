extends "res://expedition/verify_home_raid.gd"
func shot(label: String):
	arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/stealth-"+label+".png")
func give(id: String,slot: int):
	arena.bag.add(id,1);arena.backpacks.equip(arena.bag.entries.size()-1,slot)
func verify():
	await setup();arena.raids.enabled=false;arena.bag.entries.clear()
	give("cloth_bag",0);give("iron_armor",1);give("tactical_boots",2);give("night_suit",3)
	arena.world_time=12*3600;arena.locomotion_moving=false;arena.ui.toggle_character();arena.ui.show_item("tool","night_suit",3);await shot("day")
	arena.world_time=18*3600;arena.ui.rebuild();arena.ui.show_item("tool","night_suit",3);await shot("night")
	arena.bag.add("camouflage_cloak",1);arena.ui.show_item("bag","camouflage_cloak",0);await shot("candidate")
	arena.ui.back();paused=false;var id: String=make("sewing_table",Vector2(600,1104));near(id);var panel=arena.homestead.facilities[id];panel.open();panel.recipe_category="隐蔽装备";panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="GEAR-009")[0]);panel.rebuild();await shot("recipes")
	arena.free();paused=false;await process_frame;quit()
