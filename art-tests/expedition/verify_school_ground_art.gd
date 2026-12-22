extends SceneTree
var arena
var checks:=0
var failures:=0
func _initialize():call_deferred("verify")
func check(value: bool,title: String):
	checks+=1
	if not value:failures+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)
func place(zone: int,point: Vector2):
	arena.current_floor=zone;arena.player.position=point;arena.apply_floor()
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.annex_art.update_visibility()
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	var art=arena.ground_art
	var data: String=JSON.stringify(arena.Layout.DATA.data);var stock: Array=arena.containers.duplicate(true)
	check(art.props.size()==5 and art.connectors.size()==9,"four original planters and one shelter, eight entrances including workshop dogleg")
	var same:=true;var physical:=true
	for i in range(5):
		same=same and art.props[i].get_meta("footprint")==arena.Layout.furniture(0)[i].rect
		physical=physical and art.props[i].get_child_count()==0
	check(same and physical,"outdoor visuals retain all five source footprints without new physical nodes")
	place(0,Vector2(2136,1608));art.update_visibility()
	check(art.visible and art.props[0].self_modulate.a==1 and art.props[3].self_modulate.a==0,"near planter visible while distant planter stays unobserved")
	check(not arena.clear_line(Vector2(1776,1584),Vector2(2112,1584)),"original garden solid base continues to block physical attack ray")
	check(arena.clear_line(Vector2(3996,2640),Vector2(3996,2520)),"outdoor court original southern opening remains clear")
	check(not arena.clear_line(Vector2(3552,2640),Vector2(3552,2520)),"outdoor court fence outside opening remains solid")
	var guard: Rect2=arena.Layout.architectural_walls(0)[4]
	check(not art.connectors[-1].intersects(guard),"workshop path does not connect through guard building")
	var path_clear:=true
	for point in [Vector2(720,2484),Vector2(936,2484),Vector2(1116,2484),Vector2(1116,2640),Vector2(1116,2808)]:
		for wall in arena.floor_walls[0]:path_clear=path_clear and not wall.grow(8).has_point(point)
	check(path_clear,"workshop dogleg uses existing clear space and preserves narrow passage")
	place(0,Vector2(1416,2124));art.update_visibility()
	check(art.props[4].self_modulate.a==1,"shelter visible from real east-side approach")
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(2520,3024);art._physics_process(1)
	check(paused and art.props[4].self_modulate.a==1,"inventory freezes explicit ground visibility updates")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	for zone in range(1,9):
		place(zone,Vector2(144,360));check(not art.visible,"campus ground hidden in indoor zone "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"source geometry, patrols and complete inventory unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL GROUND ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
