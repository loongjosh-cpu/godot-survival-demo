extends SceneTree
var scene
var checks:=0
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks+=1; print("PASS: "+message)
func key(code: int,pressed: bool):
	var event:=InputEventKey.new(); event.physical_keycode=code; event.keycode=code; event.pressed=pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func settle():
	await physics_frame; await physics_frame
func close():
	if scene.ui.workbench.active: scene.ui.workbench.close()
	scene.ui.menu_open=false; scene.ui.rebuild()
func walk(id: String) -> bool:
	close(); scene.home_site.command(id)
	for i in range(700):
		await physics_frame
		if scene.ui.menu_open or scene.ui.workbench.active or scene.sleeping: return scene.home_site.accessible(id)
	return false
func verify():
	scene=load("res://expedition/school.tscn").instantiate(); root.add_child(scene)
	check(scene.phase=="home" and not paused and scene.home_site.visible,"normal entry starts in a live walkable home")
	check(scene.world_size==scene.home_site.SIZE and scene.home_site.stations.size()==8,"expanded home geometry includes two floor entrances and their return links")
	var home_layout=scene.home_site
	check(home_layout.COMPOUND.encloses(home_layout.HOUSE.grow(120)),"house has useful outdoor circulation space on all four sides")
	check(home_layout.SIZE.y-home_layout.COMPOUND.end.y>=288,"gate exterior leaves at least 288 pixels for raid approaches")
	var outline: Array=home_layout.structure()
	var unique:=true
	for i in range(outline.size()):
		for j in range(i+1,outline.size()): unique=unique and outline[i]!=outline[j]
	check(unique,"wall segments are not duplicated by room and yard generators")
	var unassigned:=0
	for y in range(216,1224,24):
		for x in range(216,1512,24):
			var point:=Vector2(x,y)
			if not home_layout.COMPOUND.has_point(point): unassigned+=1
	check(unassigned==0,"remaining compound floor belongs to open construction yard or house")
	var inactive:=true
	for group in scene.floor_bodies:
		for body in group: inactive=inactive and body.collision_layer==0
	for enemy in scene.zombies: inactive=inactive and enemy.collision_layer==0 and not enemy.visible
	check(inactive,"school bodies and zombies do not create invisible home obstacles")
	var origin: Vector2=scene.player.position
	await key(KEY_A,true)
	for i in range(8): await physics_frame
	var moving: bool=scene.locomotion_moving
	await key(KEY_A,false)
	check(scene.player.position.x<origin.x-5 and moving,"WASD physically moves home player with walk animation")
	var home=scene.home_site
	for id in home.stations:
		if home.stations[id].floor!=0: continue
		var start:=Vector2i(home.ARRIVAL/24); var goal:=Vector2i(home.approach(id,home.ARRIVAL)/24)
		check(not scene.navigation.is_point_solid(goal) and scene.navigation.get_id_path(start,goal).size()>0,"reachable standing cell for "+id)
	scene.player.position=Vector2(828,396); await settle()
	check(not home.accessible("workbench") and not home.accessible("bed"),"nearby-looking facilities behind walls cannot be operated")
	scene.ui.workbench.open(); scene.begin_sleep(); check(not scene.ui.workbench.active and not scene.sleeping,"remote workbench and bed calls are rejected")
	scene.player.position=Vector2(420,552); await settle(); await key(KEY_D,true)
	for i in range(15): await physics_frame
	await key(KEY_D,false)
	check(scene.player.position.x<=425.1,"room wall physically blocks player instead of only looking solid")
	scene.player.position=home.ARRIVAL; scene.survival.energy=60; await settle()
	check(await walk("workbench"),"left-click style command walks through shop entrance and opens actual workbench")
	check(paused and scene.ui.workbench.active,"workbench reached by navigation pauses whole simulation")
	var panel=scene.ui.workbench; panel.left.add("wood",3); check(panel.approve(),"nearby facility accepts queued work")
	panel.close(); await key(KEY_E,true)
	for i in range(8): await physics_frame
	check(panel.order.progress>0,"standing at actual workbench and holding E advances project")
	var progress: float=panel.order.progress
	await key(KEY_A,true)
	for i in range(8): await physics_frame
	check(absf(panel.order.progress-progress)<0.00001,"movement immediately pauses work without losing progress")
	await key(KEY_A,false); await key(KEY_E,false)
	scene.player.position=home.ARRIVAL; await settle(); progress=panel.order.progress; await key(KEY_E,true)
	# At the gate E opens departure; no queued work may advance from this distant menu.
	for i in range(5): await physics_frame
	check(panel.order.progress==progress and panel.left.count("wood")==0,"away from station locked materials and progress are preserved")
	await key(KEY_E,false); close(); panel.cancel()
	check(await walk("storage"),"click command reaches cabinet around workbench collision")
	check(paused and scene.ui.page=="storage" and scene.accessible_store(),"cabinet interaction opens finite physical store")
	check(home.stations.storage.sprite.texture==home.store_open,"cabinet appears open throughout paused looting session")
	scene.bag.entries.clear(); scene.stash={"wood":3}; scene.storage_grids.clear(); scene.ui.rebuild(); scene.transfer_from_store("wood")
	check(scene.bag.count("wood")==3 and scene.grid_for_store().count("wood")==0,"home cabinet transfers conserve real items")
	var now: float=scene.world_time; var position: Vector2=scene.player.position
	for i in range(6): await physics_frame
	check(scene.world_time==now and scene.player.position==position,"home container menu freezes time and movement")
	close(); check(home.stations.storage.sprite.texture==home.store_closed,"closing cabinet ends visual open state")
	scene.survival.energy=30
	check(await walk("bed"),"click route reaches bed through house doorway and starts rest")
	check(scene.sleeping and not paused,"bed rest is a world action rather than a paused menu")
	await key(KEY_D,true); await key(KEY_D,false); check(not scene.sleeping,"moving away from bed interrupts unfinished rest")
	scene.health=20; scene.begin_sleep(); check(not scene.sleeping,"critical health blocks rest until treated")
	scene.health=100
	scene.player.position=Vector2(1056,498); await settle()
	for i in range(20): await physics_frame
	check(home.stations.workbench.sprite.modulate.a<0.5,"foreground furniture fades when it would hide home player")
	scene.player.position=home.ARRIVAL; await settle(); home.interact("gate")
	check(paused and scene.ui.page=="departure","gate opens explicit departure page and pauses preparation")
	var survivor=scene.zombies[0]; var stored_health: float=survivor.health; scene.deploy()
	check(scene.phase=="field" and not home.visible and not paused and scene.world_size==scene.floor_sizes[0],"departure restores school world, geometry and camera")
	var home_off:=true
	for body in home.bodies: home_off=home_off and body.collision_layer==0
	check(home_off,"home facilities cannot collide with player while exploring school")
	scene.current_floor=1; scene.apply_floor(); scene.containers[0].progress=scene.containers[0].duration; scene.containers[0].loot={"paper":1}; survivor.health=stored_health-1
	scene.survival.water=100; scene.survival.hunger=100; scene.extract()
	check(scene.phase=="home" and home.visible and scene.world_size==home.SIZE and scene.player.position==home.ARRIVAL,"extraction returns to the actual home entrance and restores home navigation")
	check(scene.containers[0].loot=={"paper":1} and survivor.health==stored_health-1,"home travel preserves school looting and enemy state")
	var doors_off:=true
	for door in scene.doors.entries: doors_off=doors_off and door.body.collision_layer==0
	check(doors_off,"school doors deactivate their collisions after returning home")
	check(not scene.persistence_enabled,"home prototype keeps gameplay saves disabled")
	scene.free(); paused=false; await process_frame
	print("HOME CHECKS PASSED: ",checks); quit()
