extends SceneTree
var scene
var frames:=0
var shot:=0
func _initialize(): call_deferred("start")
func start():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	scene.ui.hide(); scene.camera.zoom=Vector2.ONE*0.16; scene.camera.position=Vector2(864,768)-scene.player.position
	scene.camera.limit_left=-640; scene.camera.limit_right=2368; scene.camera.limit_top=-80; scene.camera.limit_bottom=1616
func _process(_delta: float) -> bool:
	frames+=1
	if frames<40 or scene==null: return false
	var names=["home-yard-overview-v1","home-workshop-v1","home-bed-v1","home-departure-v1"]
	var path="res://evidence/%s.png" % names[shot]; root.get_texture().get_image().save_png(path); print("CAPTURE: ",path)
	shot+=1; frames=0
	if shot==1:
		scene.ui.show()
		scene.camera.zoom=Vector2.ONE; scene.camera.position=Vector2.ZERO; scene.home_site.apply_geometry(); scene.camera.limit_left=0; scene.camera.limit_top=0
		scene.player.position=Vector2(1056,564); scene.facing=Vector2.UP; scene._update_sprite(); scene.camera.reset_physics_interpolation(); scene.camera.reset_smoothing()
	elif shot==2:
		scene.player.position=Vector2(648,552); scene.survival.energy=30; scene.begin_sleep(); scene.sleep_progress=1800; scene._update_sprite(); scene.camera.reset_smoothing()
	elif shot==3:
		scene.stop_sleep(); scene.player.position=scene.home_site.ARRIVAL; scene.home_site.interact("gate")
	else: scene.free(); quit()
	return false
