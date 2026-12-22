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
func verify():
	arena=load("res://expedition/school_demo.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);arena.raids.enabled=false;arena.deploy();arena.field_pursuit.set_physics_process(false)
	var art=arena.campus_art
	var data: String=JSON.stringify(arena.Layout.DATA.data)
	var stock: Array=arena.containers.duplicate(true)
	place(0,Vector2(2496,1272))
	check(art.visible and not arena.sample_art.visible,"campus renderer replaces only its own floor")
	check(art.buildings.size()==5 and art.props.size()==7,"five original buildings and seven facade landmarks")
	for prop in art.props:
		# Source pixels can exceed world size; inspect the sprite's actual transformed bounds.
		var bounds: Rect2=prop.transform*prop.get_rect()
		check(art.buildings[int(prop.get_meta("building"))].encloses(bounds),"facade art remains inside source building: "+str(prop.get_meta("kind")))
		check(prop.get_child_count()==0,"landmark adds no collision or interaction: "+str(prop.get_meta("kind")))
	var source: Array=arena.Layout.architectural_walls(0)
	for i in range(5):check(source[i]==art.buildings[i],"building silhouette uses exact original geometry "+str(i))
	for entry in arena.portals:
		if entry.floor!=0:continue
		var clear:=true
		for wall in arena.floor_walls[0]:clear=clear and not wall.grow(8).has_point(entry.position)
		check(clear,"exterior portal remains reachable outside solid footprint: "+entry.name)
	check(not arena.clear_line(Vector2(2496,1272),Vector2(2496,108)),"decorated school still blocks cross-building LOS")
	var old_portals: int=arena.portals.size()
	var portal_index:=-1
	for i in range(arena.portals.size()):
		if arena.portals[i].floor==0 and arena.portals[i].to==5:portal_index=i;break
	place(0,arena.portals[portal_index].position)
	check(arena.transition_portal(portal_index) and arena.current_floor==5 and not art.visible,"real canteen entry transitions and hides campus art")
	place(0,Vector2(2496,1272))
	check(art.visible and arena.portals.size()==old_portals,"returning to campus restores facade without duplicating portals")
	arena.ui.menu_open=true;arena.ui.sync_pause()
	check(paused,"inventory pauses whole scene with exterior facade active")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	for zone in range(1,9):
		place(zone,Vector2(144,360));check(not art.visible,"campus architecture hidden in indoor zone "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"presentation preserves geometry and all container state")
	check(arena.zombies.size()==71 and arena.containers.size()==22,"enemy and container population unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL CAMPUS ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
