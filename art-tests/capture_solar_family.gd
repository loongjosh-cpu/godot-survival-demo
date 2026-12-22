extends SceneTree
var arena
var checks:=0
func _initialize(): call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/solar-family-v3-"+name+".png")
func make(id: String,point: Vector2) -> String:
	arena.health=100; arena.survival.energy=100; arena.survival.hunger=100; arena.survival.water=100; arena.bag.entries.clear(); arena.player.position=Vector2(876,600)
	for item in arena.construction.spec(id).inputs: assert(arena.bag.add(item,arena.construction.spec(id).inputs[item])==0)
	assert(arena.construction.begin(id,point)); var key: String=arena.construction.projects.keys()[0]; var foot: Rect2=arena.home_site.stations[key].foot; arena.player.position=Vector2(foot.get_center().x,foot.end.y+24); arena.construction.advance_project(key,15); return key
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	arena.home_site.change_level(1,Vector2(876,600))
	var ids: Array=[]
	for tier in [["small_solar",Vector2(624,480),100],["medium_solar",Vector2(768,480),300],["large_solar",Vector2(912,480),800]]:
		var spec: Dictionary=arena.construction.spec(tier[0]); assert(int(spec.watts)==int(tier[2])); assert(arena.ui.icon("power_module")!=null)
		var expected: Vector2=Vector2(24,24) if tier[0]=="small_solar" else (Vector2(48,24) if tier[0]=="medium_solar" else Vector2(48,48))
		assert(arena.construction.bounds(spec,tier[1]).size==expected); checks+=1
		var station_id:=make(tier[0],tier[1]); ids.append(station_id); assert(arena.power.devices[station_id].watts==tier[2]); checks+=1
	arena.world_time=12*3600; arena.power.produced=0; arena.power.charge=0; arena.survival.hunger=100; arena.survival.water=100; arena.advance_calendar(3600)
	assert(is_equal_approx(arena.power.produced,1200)); checks+=1
	assert(arena.power.supply(20*3600)==0); checks+=1
	arena.player.position=Vector2(804,600); arena.camera.reset_smoothing(); arena._update_sprite(); arena.feedback_time=0; arena.publish_presentation(); await shot("trio")
	arena.ui.set_process(false); arena.ui.hide(); await shot("trio-clean"); arena.ui.show(); arena.ui.set_process(true)
	arena.construction.open_catalog(); arena.ui.construction_category="能源"
	for id in ["small_solar","medium_solar","large_solar"]:
		arena.ui.construction_selection=id; arena.ui.rebuild(); await shot(id)
	arena.ui.back(); arena.player.position=Vector2(948,552); arena.power.open(ids[2]); assert(paused); await shot("power-page"); checks+=1
	print("SOLAR FAMILY CHECKS PASSED: ",checks,"; six rendered views including one HUD-hidden comparison")
	arena.free(); paused=false; quit()
