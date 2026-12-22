extends SceneTree
var arena
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/sewing-v1-"+name+".png")
func near(id: String):
	var foot: Rect2=arena.home_site.stations[id].foot; arena.player.position=Vector2(foot.get_center().x,foot.end.y+24); arena.player.velocity=Vector2.ZERO; arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation()
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.bag.entries.clear(); arena.bag.add("wood",3); arena.bag.add("thread",2)
	assert(arena.construction.begin("sewing_table",Vector2(720,720))); var id: String=arena.construction.projects.keys()[0]; near(id); arena.construction.advance_project(id,15)
	var sewing=arena.homestead.facilities[id]; arena.feedback_time=0; near(id); await shot("world")
	arena.construction.open_catalog(); arena.ui.construction_category="加工"; arena.ui.construction_selection="sewing_table"; arena.ui.rebuild(); await shot("catalogue"); arena.ui.back()
	arena.bag.add("cloth",8); arena.bag.add("thread",4); sewing.open(); sewing.select_recipe(sewing.RECIPES[1]); await shot("prepared")
	assert(sewing.approve()); sewing.order.advance(7.5,arena.survival,arena.advance_calendar); await shot("working"); sewing.order.advance(7.5,arena.survival,arena.advance_calendar)
	assert(arena.backpacks.equip(0)); arena.ui.toggle_character(); await shot("cloth-equipped"); arena.ui.back()
	arena.bag.add("canvas_pack",1); var index:=-1
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id=="canvas_pack": index=i
	assert(arena.backpacks.equip(index)); arena.bag.add("wood",8); arena.bag.add("paper",10); arena.ui.toggle_character(); await shot("canvas-equipped"); arena.ui.back()
	near(id); sewing.open(); sewing.select_recipe(sewing.RECIPES[2]); await shot("thirty-cells"); sewing.close()
	near("storage"); assert(arena.home_site.interact("storage")); assert(arena.ui.menu_open); await shot("expanded-storage"); arena.ui.back()
	print("PASS: eight real rendered sewing, construction, production and expanded-inventory views")
	arena.free(); paused=false; quit()
