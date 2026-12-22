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
	var art=arena.annex_art
	var data: String=JSON.stringify(arena.Layout.DATA.data);var stock: Array=arena.containers.duplicate(true)
	check(art.bases.size()==17 and art.props.size()==27,"all seventeen original bases represented, long benches split only visually")
	var anchors:=true;var physical:=true;var inside:=true
	for prop in art.props:
		var foot: Rect2=prop.get_meta("footprint");var source: Rect2=prop.get_meta("source_footprint")
		anchors=anchors and prop.position==Vector2(foot.get_center().x,foot.end.y) and prop.offset==Vector2(-prop.texture.get_width()/2.0,-prop.texture.get_height()) and prop.texture.get_width()==foot.size.x
		physical=physical and prop.get_child_count()==0
		inside=inside and source.encloses(foot)
	check(anchors,"every visual piece keeps its specified bottom anchor and base width")
	check(physical and inside,"no added physics and every segment stays in original source base")
	for zone in range(5,9):
		place(zone,Vector2(arena.floor_sizes[zone])/2)
		var isolated:=true
		for prop in art.props:isolated=isolated and (prop.visible==(int(prop.get_meta("zone"))==zone))
		check(art.visible and isolated,"only current annex furniture renders in zone "+str(zone))
	place(6,Vector2(708,624))
	var near_bottom:=false;var far_top:=false
	for prop in art.props:
		if int(prop.get_meta("zone"))!=6 or not str(prop.get_meta("kind")).begins_with("annex-bleacher"):continue
		var foot: Rect2=prop.get_meta("footprint")
		if foot.position==Vector2(540,550):near_bottom=prop.self_modulate.a==1.0
		if foot.position==Vector2(540,150):far_top=prop.self_modulate.a==0.0
	check(near_bottom and far_top,"near end of long bleachers visible without exposing distant segments")
	place(5,Vector2(1224,876))
	var wash_visible:=false;var dry_hidden:=true
	for prop in art.props:
		if prop.get_meta("kind")=="annex-wash":wash_visible=prop.self_modulate.a==1
		if prop.get_meta("kind")=="annex-dry":dry_hidden=dry_hidden and prop.self_modulate.a==0
	check(wash_visible and dry_hidden,"wash room furniture visible, dry storage remains hidden behind wall")
	check(not arena.clear_line(Vector2(960,576),Vector2(1128,576)),"storage door retains closed LOS blocking")
	var alphas: Array=[]
	for prop in art.props:alphas.append(prop.self_modulate.a)
	arena.ui.menu_open=true;arena.ui.sync_pause();arena.player.position=Vector2(648,216);art._physics_process(1)
	var unchanged:=true
	for i in range(alphas.size()):unchanged=unchanged and alphas[i]==art.props[i].self_modulate.a
	check(paused and unchanged,"inventory pauses explicit annex visibility updates")
	arena.ui.menu_open=false;arena.ui.sync_pause()
	for zone in range(5):
		place(zone,Vector2(144,360));check(not art.visible,"annex furniture hidden outside annexes zone "+str(zone))
	for zone in range(5,9):
		var target:=-1
		for i in range(arena.portals.size()):
			if arena.portals[i].floor==0 and arena.portals[i].to==zone:target=i;break
		place(0,arena.portals[target].position)
		check(arena.transition_portal(target) and arena.current_floor==zone and art.visible,"real original annex entrance activates correct art "+str(zone))
	check(JSON.stringify(arena.Layout.DATA.data)==data and arena.containers==stock,"source geometry and complete container state unchanged")
	var empty:=true
	for entry in arena.containers:
		if str(entry.get("design_id","")).begins_with("S"):empty=empty and entry.loot.is_empty()
	check(empty and arena.zombies.size()==71 and arena.containers.size()==22,"six new containers stay empty, enemy and container population unchanged")
	arena.free();paused=false;await process_frame
	print("SCHOOL ANNEX ART: ",checks," checks; failed=",failures);quit(1 if failures else 0)
