extends "res://expedition/verify_home_raid.gd"
const Armor=preload("res://expedition/armor_state.gd")
func shot(label: String):
	arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/armor-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var id: String=make("sewing_table",Vector2(600,1104));near(id)
	arena.bag.entries.clear()
	for name in ["cloth_armor","leather_armor","iron_armor","chain_armor"]:
		arena.bag.add(name,1);Armor.hit(arena.bag.entries.back(),40)
	arena.bag.add("basic_armor_patch",3);arena.bag.add("advanced_armor_patch",3)
	var panel=arena.homestead.facilities[id];panel.open();panel.recipe_category="护甲";panel.rebuild();await shot("catalogue");panel.close()
	arena.armor_work.open(id);arena.armor_work.selected_index=2;arena.ui.rebuild();await shot("maintenance")
	arena.armor_work.confirm_salvage(id,2);await shot("salvage-confirmation");arena.ui.close_notice(arena.ui.active_dialog)
	arena.free();paused=false;await process_frame;quit()
