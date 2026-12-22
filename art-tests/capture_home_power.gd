extends SceneTree
var arena
var prefix:="power-v1-"
func _initialize():
	if OS.get_cmdline_user_args().has("solar-v2"): prefix="solar-v2-"
	call_deferred("capture")
func shot(name: String):
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+prefix+name+".png")
func near(id: String):
	var foot: Rect2=arena.home_site.stations[id].foot; arena.player.position=Vector2(foot.get_center().x,foot.end.y+24); arena.player.velocity=Vector2.ZERO; arena.camera.reset_smoothing(); arena._update_sprite(); arena.publish_presentation()
func make(id: String,point: Vector2) -> String:
	arena.health=100; arena.survival.energy=100; arena.survival.hunger=100; arena.survival.water=100; arena.bag.entries.clear(); arena.player.position=arena.home_site.ARRIVAL if arena.home_site.level==0 else Vector2(888,710)
	for item in arena.construction.spec(id).inputs: arena.bag.add(item,arena.construction.spec(id).inputs[item])
	assert(arena.construction.begin(id,point)); var key: String=arena.construction.projects.keys()[0]; near(key); arena.construction.advance_project(key,15); return key
func capture():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var battery:=make("small_battery",Vector2(720,1080)); var plant:=make("large_planter",Vector2(864,1080))
	arena.home_site.change_level(1,Vector2(888,710)); var solar:=make("small_solar",Vector2(600,480)); near(solar); arena.world_time=12*3600; arena.feedback_time=0; await shot("balcony-solar")
	arena.construction.open_catalog(); arena.ui.construction_category="能源"; arena.ui.construction_selection="small_solar"; arena.ui.rebuild(); await shot("catalogue"); arena.ui.back()
	arena.home_site.change_level(0,Vector2(888,1080)); near(plant)
	for item in arena.power.LAMP.data.inputs: arena.bag.add(item,arena.power.LAMP.data.inputs[item])
	arena.homestead.open(plant); await shot("install-ready"); assert(arena.power.start_lamp(plant)); var key: String=arena.homestead.job_key(plant,-1); arena.homestead.advance_job(key,5); await shot("installing"); arena.homestead.advance_job(key,5)
	for crop in arena.home_site.stations[plant].plants: crop.sow(arena.homestead.crop("potato")); crop.water_until=40*3600
	arena.world_time=19*3600; arena.power.charge=800; arena.power.dispatch(arena.world_time); near(plant); arena.feedback_time=0; await shot("night-lamp")
	arena.homestead.open(plant); await shot("lit-planter"); arena.ui.back()
	near(battery); arena.power.open(battery); await shot("power-page"); arena.ui.back()
	arena.power.charge=0; arena.power.dispatch(arena.world_time); near(plant); arena.homestead.open(plant); await shot("power-outage"); arena.ui.back()
	print("PASS: eight actual rendered power construction, balcony, installation, lamp and network views")
	arena.free(); paused=false; quit()
