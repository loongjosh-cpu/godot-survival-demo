extends "res://expedition/verify_home_power.gd"
func shot(name: String):
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/trade-"+name+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false)
	arena.world_time=10*3600;arena.Bag.calendar=arena.world_time;arena.merchant.sync(arena.world_time);arena.player.position=Vector2(840,1200);arena._update_sprite();arena.player.z_index=1200;arena.camera.position=Vector2.ZERO;arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation();await shot("cart")
	arena.player.position=Vector2(768,1216);arena.bag.entries.clear();arena.bag.add("wristwatch",1);arena.bag.add("commemorative_coin",2);arena.bag.add("camera",1);arena.bag.add("gold",20)
	arena.merchant.open();await shot("empty")
	arena.merchant.offered={"commemorative_coin":2};arena.merchant.wanted={"medicine":1};arena.ui.rebuild();await shot("short")
	arena.merchant.offered.wristwatch=1;arena.ui.rebuild();await shot("ready")
	arena.merchant.scrolls.want=1000;arena.ui.rebuild();await shot("stock-bottom")
	arena.merchant.commit();await shot("complete")
	arena.merchant.rules.budget=1;arena.merchant.offered={"camera":1};arena.merchant.wanted={"bandage":1};arena.ui.rebuild();await shot("budget")
	arena.ui.back();arena.ui.toggle_character();arena.ui.show_item("bag","camera",0);await shot("bag")
	print("TRADE: eight actual views; bag quantities and low budget are explicit presentation fixtures");quit()
