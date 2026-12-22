extends "res://expedition/verify_home_raid.gd"
func shot(id: String):
	arena._update_sprite();arena.publish_presentation()
	for i in range(6):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/cold-"+id+".png")
func verify():
	await setup();var id:=make("basic_kitchen",Vector2(600,1200));near(id)
	arena.medical.catch_cold(arena.world_time,false);arena.bag.add("herbal_decoction",1)
	var panel=arena.homestead.kitchens[id]
	for i in range(panel.RECIPES.size()):
		if panel.RECIPES[i].id=="FOOD-030":panel.choice=i
	panel.open();await shot("kitchen");panel.close();arena.ui.open_health();await shot("health")
	arena.free();paused=false;quit()
