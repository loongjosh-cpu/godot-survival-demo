extends "res://expedition/verify_preserved_food.gd"
func shot(label: String):
	if is_instance_valid(arena.ui.active_dialog):arena.ui.close_notice(arena.ui.active_dialog)
	arena._update_sprite();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/agriculture-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false
	var kitchen_id:=make("electric_kitchen",Vector2(600,1200));var fermentation_id:=make("brewer",Vector2(792,1200));var greenhouse:=make("greenhouse",Vector2(600,1056));make("large_battery",Vector2(1104,1104))
	var kitchen=arena.homestead.facilities[kitchen_id];var fermentation=arena.homestead.facilities[fermentation_id]
	fixture(kitchen,"FOOD-024");arena.bag.add("smoked_meat",1);kitchen.open();await shot("meat-alternative");kitchen.close()
	fixture(kitchen,"FOOD-025");kitchen.open();await shot("feast-alternative");kitchen.close()
	fixture(fermentation,"BREW-001");arena.bag.add("hops",1);fermentation.with_hops=true;fermentation.open();await shot("hops");fermentation.close()
	near(greenhouse);arena.world_time=12*3600;arena.power.charge=10000;arena.power.dispatch(arena.world_time);arena.homestead.open(greenhouse);await shot("crop-list");arena.ui.back()
	var layer:=CanvasLayer.new();layer.layer=100;root.add_child(layer);var bg:=ColorRect.new();bg.color=Color("182922");bg.size=Vector2(480,270);layer.add_child(bg)
	var names:=["onion","beet","hops","chili","sweet_potato","tobacco","coffee_beans","grape","cocoa_beans","roasted_sweet_potato","cocoa_cookie","meat_stew","feast","candied_fruit","coffee","chili_sauce","raisins","jarred_vegetables","marching_ration","glass_jar","cocoa_powder","chocolate","hot_cocoa","cigarette","onion_plant","beet_plant","hops_plant","chili_plant","sweet_potato_plant","tobacco_plant","coffee_beans_plant","grape_plant","cocoa_beans_plant"]
	for i in range(names.size()):
		var picture:=TextureRect.new();picture.texture=arena.ui.icon(names[i]);picture.position=Vector2(i%6*78+18,i/6*43+3);picture.size=Vector2(38,34);picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;picture.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;layer.add_child(picture)
	await shot("art-contact");layer.queue_free();arena.free();paused=false;await process_frame;quit()
