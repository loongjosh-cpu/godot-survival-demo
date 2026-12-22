extends SceneTree
var scene
var checks:=0
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func verify():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene); scene.set_physics_process(false)
	var home=scene.home_site; var hud=scene.ui.status_hud
	check(scene.ui.show_minimap(),"home HUD displays local circular minimap")
	check(hud.health_bar.get_theme_stylebox("background") is StyleBoxEmpty,"corner health track has no background panel")
	var transparent:=true
	for bar in hud.survival_bars.values(): transparent=transparent and bar.get_theme_stylebox("background") is StyleBoxEmpty and bar.get_theme_stylebox("fill").border_width_left==0
	check(transparent,"all five corner bars have transparent unfilled regions and no border")
	check(home.city_backdrop!=null and home.city_backdrop.resource_path.begins_with("res://expedition/art/home/"),"city-ruin backdrop loads from workspace runtime art")
	var perimeter_only:=true
	for floor_index in [0,-1]:
		for wall in home.building_walls(floor_index):
			perimeter_only=perimeter_only and (wall.position.x==home.HOUSE.position.x or wall.end.x==home.HOUSE.end.x or wall.position.y==home.HOUSE.position.y or wall.end.y==home.HOUSE.end.y)
	check(perimeter_only,"ground floor and basement walls are perimeter-only")
	check(home.stations.stairs_down.sprite.texture.resource_path.ends_with("basement-hatch-v1.png"),"basement entrance uses closed wooden hatch rather than staircase")
	check(home.stations.stairs_up.sprite.texture.resource_path.ends_with("wood-stairs-up-v1.png") and home.stations.return_1.sprite.texture.resource_path.ends_with("wood-stairs-down-v1.png"),"upstairs and downstairs use distinct matched wooden assets")
	var alpha:=true
	for id in ["stairs_up","stairs_down","return_1"]: alpha=alpha and home.stations[id].sprite.texture.get_image().get_pixel(0,0).a==0
	check(alpha,"new entrance sprites retain transparent backgrounds")
	check(home.geometry().size()==home.structure().size()+6,"background adds no phantom collision or navigation walls")
	scene.set_phase("field"); scene.ui.menu_open=false; scene.ui.rebuild()
	check(scene.ui.show_minimap(),"expedition still displays architectural minimap")
	scene.ui.toggle_character(); check(not scene.ui.show_minimap(),"inventory hides expedition minimap")
	scene.free(); paused=false; await process_frame
	print("HOME APPEARANCE CHECKS PASSED: ",checks); quit()
