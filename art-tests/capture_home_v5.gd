extends SceneTree
var scene
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
	print("CAPTURE: "+name)
func place(point: Vector2):
	scene.player.position=point; scene.camera.position=Vector2.ZERO; scene.camera.zoom=Vector2.ONE
	scene.camera.reset_smoothing(); scene._update_sprite(); scene.publish_presentation(); scene.ui.status_hud._process(0)
func capture():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	var home=scene.home_site
	scene.ui.hide(); scene.camera.zoom=Vector2.ONE*0.16; scene.camera.position=Vector2(864,768)-scene.player.position
	scene.camera.limit_left=-640; scene.camera.limit_right=2368; scene.camera.limit_top=-80; scene.camera.limit_bottom=1616; scene.camera.reset_smoothing()
	await shot("home-v5-overview")
	scene.ui.show(); home.apply_geometry()
	for entry in [{"name":"home-v5-north","point":Vector2(864,240)},{"name":"home-v5-west","point":Vector2(264,768)},{"name":"home-v5-east","point":Vector2(1452,768)},{"name":"home-v5-gate","point":home.ARRIVAL},{"name":"home-v5-connected-rooms","point":Vector2(816,564)}]:
		place(entry.point); await shot(entry.name)
	place(Vector2(1104,852)); await shot("home-v5-stairs-up")
	place(Vector2(600,864)); await shot("home-v5-cellar-hatch")
	place(Vector2(1056,564)); scene.ui.workbench.open(); await shot("workbench-v3-empty")
	scene.ui.workbench.select_recipe(scene.ui.workbench.RECIPES[0]); await shot("workbench-v3-auto-material")
	scene.ui.workbench.select_recipe(scene.ui.workbench.RECIPES[9]); await shot("workbench-v3-missing")
	scene.ui.workbench.change_category(2); await shot("workbench-v3-category")
	scene.ui.workbench.close()
	home.change_level(1,Vector2(1104,864)); place(Vector2(1104,864)); await shot("home-v5-stairs-down")
	home.change_level(1,Vector2(876,540)); place(Vector2(876,540)); await shot("home-v5-balcony")
	home.change_level(-1,Vector2(876,780)); place(Vector2(876,780)); await shot("home-v5-basement")
	home.change_level(0,Vector2(1056,564)); place(Vector2(1056,564))
	scene.ui.toggle_character(); await shot("home-v5-character")
	scene.free(); paused=false; quit()
