extends SceneTree
var scene
var prefix: String
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/prop-calibration-"+prefix+"-"+name+".png")
func place(point: Vector2):
	scene.player.position=point; scene.camera.zoom=Vector2.ONE; scene.camera.position=Vector2.ZERO; scene.camera.reset_smoothing(); scene._update_sprite(); scene.publish_presentation()
func capture():
	prefix="before" if OS.get_cmdline_user_args().has("before") else "after"
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	for enemy in scene.zombies: enemy.set_physics_process(false)
	for entry in [["wood_box",Vector2(864,552)],["iron_cabinet",Vector2(936,552)]]:
		var data=scene.construction.spec(entry[0]); scene.bag.entries.clear()
		for id in data.inputs: scene.bag.add(id,data.inputs[id])
		assert(scene.construction.begin(entry[0],entry[1]))
		var key=scene.construction.projects.keys()[0]; place(scene.home_site.stations[key].position+Vector2(0,30)); scene.construction.advance_project(key,15)
	place(Vector2(1008,600)); await shot("home")
	scene.set_phase("field"); scene.current_floor=1; scene.apply_floor()
	for enemy in scene.zombies: enemy.set_physics_process(false)
	for entry in [["office",Vector2(816,320)],["behind",Vector2(816,268)],["east",Vector2(850,288)],["west",Vector2(782,288)]]:
		place(entry[1]); scene.refresh_information(); scene.update_props(); scene.container_appearance._physics_process(0.2); await shot(entry[0])
	place(arena_position(1)+Vector2(0,20)); scene.containers[1].progress=scene.containers[1].duration; scene.begin_search(1); scene.update_props()
	# Hide only the menu for this diagnostic shot; the container session stays open/paused.
	scene.ui.panel.hide(); await shot("open"); scene.ui.back()
	place(Vector2(216,264)); scene.refresh_information(); scene.update_props(); await shot("classroom")
	print("PASS: calibration home built/fixed props and school four-side renders")
	scene.free(); paused=false; quit()

func arena_position(index: int) -> Vector2: return scene.container_position(index)
