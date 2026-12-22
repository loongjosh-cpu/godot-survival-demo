extends "res://expedition/verify_canteen_quote.gd"
func shot(label: String):
	arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/canteen-quote-"+label+".png")
func verify():
	await setup();arena.raids.enabled=false;arena.player.position=Vector2(768,1216);arena.bag.entries.clear()
	for n in [0,2,5]:arena.bag.add("canteen",1,-1,{"water_servings":n})
	arena.bag.add("camera",1);arena.bag.add("wristwatch",1);var m=arena.merchant;m.open()
	for n in range(3):
		m.move_draft("bag",0,1);m.change("want","water",1);m.commit()
	var draft=m.draft_inventory("bag")
	for i in range(draft.entries.size()):
		if draft.entries[i].id=="camera":m.move_draft("bag",i,1);break
	m.change("want","canteen",1);await process_frame;await process_frame;arena.ui.panel.get_node("Trade_want").scroll_vertical=10000;await shot("empty")
	m.change("want","canteen",1);await process_frame;await process_frame;arena.ui.panel.get_node("Trade_want").scroll_vertical=10000;await shot("mixed")
	arena.free();paused=false;await process_frame;quit()
