extends "res://expedition/verify_home_power.gd"
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/large-generator-"+name+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	var large:=make("large_generator",Vector2(768,1056)); var small:=make("small_generator",Vector2(672,1080)); var battery:=make("large_battery",Vector2(912,1080)); var fridge:=make("fridge",Vector2(1032,1080))
	arena.player.position=Vector2(840,1160)
	await shot("world")
	near(large); arena.bag.entries.clear(); arena.bag.add("charcoal",2); assert(arena.power.load_fuel(large)); arena.power.toggle(large); arena.power.charge=1200
	arena.power.open(large); await shot("running")
	arena.ui.back(); arena.power.toggle(large); arena.power.charge=35; arena.power.open(""); await shot("battery")
	arena.ui.back(); arena.power.charge=0; arena.power.open(""); await shot("deficit")
	arena.ui.back(); arena.ui.construction_category="能源"; arena.ui.construction_selection="large_generator"; arena.ui.menu_open=true; arena.ui.page="construction"; arena.ui.rebuild(); await shot("catalogue")
	print("Captured five actual generator views; explicit construction and charge fixtures")
	quit()
