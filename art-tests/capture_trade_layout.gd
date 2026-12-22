extends "res://expedition/verify_trade_layout.gd"
func shot(name: String):
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/trade-layout-"+name+".png")
func offer(id: String,quantity: int,cell: Vector2i):
	var inventory=arena.merchant.preview_bag()
	for i in range(inventory.entries.size()):
		if inventory.entries[i].id==id:arena.merchant.move_draft("bag",i,quantity,cell);return
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame;ready_market()
	arena.bag.entries.clear()
	for item in [["wood",3],["medicine",1],["camera",1],["commemorative_coin",5],["gold",7],["cloth_bag",1],["water",2],["garlic",2]]:arena.bag.add(item[0],item[1])
	arena.merchant.open();await shot("twenty-empty")
	arena.merchant.inspect_item("camera");await shot("details")
	offer("camera",1,Vector2i(1,1));offer("commemorative_coin",2,Vector2i(4,1));arena.merchant.change("want","medicine",1);await shot("twenty-ready")
	arena.merchant.scrolls.want=1000;arena.ui.rebuild();await shot("stock-bottom")
	arena.merchant.commit();await shot("complete")
	arena.ui.back();arena.bag=Bag.new(8,5)
	for id in ["wood","iron","copper","paper","thread","cloth","parts","electronics","can","ration","bandage","medicine","water","seeds","wristwatch","commemorative_coin","camera","garlic","corn","pumpkin","rice","flour","sugar","raw_water","charcoal","cloth_bag"]:arena.bag.add(id,1)
	arena.merchant.open();offer("camera",1,Vector2i(1,1));offer("commemorative_coin",1,Vector2i(4,1));arena.merchant.change("want","medicine",1);await shot("forty-ready")
	arena.ui.back();arena.bag.entries.clear();arena.bag.add("wood",3);arena.bag.add("water",1);arena.merchant.open();await shot("no-valuables")
	for id in arena.merchant.stock:arena.merchant.stock[id]=0
	arena.ui.rebuild();await shot("sold-out")
	print("TRADE LAYOUT: eight actual views, twenty/forty grids, inline detail and empty states");quit()
