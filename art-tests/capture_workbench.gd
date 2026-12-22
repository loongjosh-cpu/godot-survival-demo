extends SceneTree
var scene
var frames:=0
var shot:=0
var capturing:=false
func _initialize(): call_deferred("start")
func start():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene)
	scene.set_physics_process(false); scene.player.position=Vector2(1056,564); scene._update_sprite()
	scene.stash={"wood":12,"iron":8,"copper":4,"rubber":4,"plastic":4}; scene.storage_grids.clear()
	scene.bag.add("wood",5); scene.bag.add("iron",4)
	scene.ui.workbench.open(); scene.ui.workbench.prepare_materials(false)
func _process(_delta: float) -> bool:
	frames+=1
	if frames<50 or scene==null or capturing: return false
	capturing=true
	await RenderingServer.frame_post_draw
	var path := "res://evidence/workbench-panel-v1.png"
	if shot==1: path="res://evidence/home-workplace-v1.png"
	root.get_texture().get_image().save_png(path); print("CAPTURE: ",path)
	if shot==0:
		shot=1; frames=0; scene.ui.workbench.approve(); scene.ui.workbench.close(); capturing=false; return false
	scene.free(); quit(); return false
