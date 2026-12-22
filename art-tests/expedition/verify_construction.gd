extends SceneTree
var arena
var checks := 0
var failed:=false
func _initialize(): call_deferred("verify")
func check(value: bool, message: String):
	if value:
		checks+=1;print("PASS: "+message)
	else:
		failed=true;printerr("FAIL: "+message);quit(1)

func near(id: String):
	var r: Rect2=arena.home_site.stations[id].foot
	arena.player.position=Vector2(r.get_center().x,r.end.y+24)
	arena.player.velocity=Vector2.ZERO
func verify():
	arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena)
	arena.set_physics_process(false); arena.home_site.set_physics_process(false);await process_frame
	arena.raids.enabled=false
	for source in arena.construction.shared_sources():source.grid.entries.clear()
	arena.sync_store(-1)
	var build=arena.construction; var home=arena.home_site
	check(build.placement_issue(build.spec("wood_box"),Vector2(864,1128))=="","normal arrival can build in nearby yard with existing starting supplies")
	arena.player.position=Vector2(600,700)
	check(build.DATA.data.size()==6 and build.spec("advanced_cabinet").enabled,"six warehouse definitions include the approved advanced cabinet")
	check(build.placement_issue(build.spec("wood_box"),Vector2(744,720))=="","clear interior grid is buildable with reachable existing facilities")
	check(build.placement_issue(build.spec("wood_box"),Vector2(432,336))!="","wall overlap is rejected")
	check(build.placement_issue(build.spec("wood_box"),Vector2(0,0))!="","outside property is rejected")
	check(build.placement_issue(build.spec("wood_box"),Vector2(600,696))!="","player occupancy is rejected")
	check(build.placement_issue(build.spec("heavy_shelf"),Vector2(840,936))!="","placement spanning house threshold is rejected")
	arena.bag.entries.clear(); arena.bag.add("wood",2); arena.stash.clear(); arena.storage_grids.clear()
	check(not build.begin("wood_box",Vector2(744,720)) and arena.bag.count("wood")==2 and build.projects.is_empty(),"insufficient materials do not create site or deduct partial cost")
	arena.grid_for_store().add("wood",1); arena.sync_store(-1)
	check(build.begin("wood_box",Vector2(744,720)) and arena.bag.count("wood")==0 and arena.grid_for_store().count("wood")==0,"construction reserves shared first then backpack without duplication")
	var id: String=build.projects.keys()[0]
	check(home.stations[id].body.collision_layer==1 and home.geometry().has(home.stations[id].foot),"site participates in actual collisions and navigation geometry")
	near(id); var before_energy: float=arena.survival.energy; var before_time: float=arena.world_time
	build.advance_project(id,2.5)
	check(is_equal_approx(build.projects[id].progress,0.5) and is_equal_approx(arena.world_time-before_time,300),"ten minute construction advances halfway in 2.5 seconds")
	check(arena.survival.energy<before_energy,"construction energy is charged proportionally")
	paused=true; var progress: float=build.projects[id].progress; build.advance_project(id,9)
	check(build.projects[id].progress==progress,"menus freeze construction and calendar")
	paused=false; build.advance_project(id,2.5)
	check(not build.projects.has(id) and home.stations[id].grid.columns==4 and home.stations[id].grid.rows==4 and not home.stations[id].shared,"finished wood box has independent sixteen cell storage")
	build.selected_storage=id; arena.ui.page="storage"; near(id)
	arena.bag.add("wood",3); arena.ui.menu_open=true; arena.ui.rebuild()
	check(paused and arena.current_grid()==home.stations[id].grid,"completed warehouse opens real paused inventory")
	check(arena.transfer_from_bag(0,1) and home.stations[id].grid.count("wood")==1,"real items transfer into selected independent warehouse")
	check(not build.shared_sources().any(func(source):return source.grid==home.stations[id].grid),"independent warehouse is excluded from auto material sources")
	arena.ui.back(); build.selected_storage="storage"; arena.bag.entries.clear(); arena.bag.add("wood",3)
	arena.player.position=Vector2(600,700)
	check(build.begin("wood_box",Vector2(792,720)),"second site can be placed separately")
	var cancel_id: String=build.projects.keys()[0]; near(cancel_id)
	build.advance_project(cancel_id,1); var spent_energy: float=arena.survival.energy
	check(build.cancel(cancel_id) and arena.bag.count("wood")==3 and not home.stations.has(cancel_id),"cancel restores original material source and removes site collision")
	check(arena.survival.energy==spent_energy,"cancelling does not refund spent energy")
	arena.player.position=Vector2(600,700); arena.bag.entries.clear(); arena.bag.add("wood",3)
	check(build.begin("wood_box",Vector2(792,720)),"refund overflow fixture starts")
	cancel_id=build.projects.keys()[0]
	check(arena.bag.add("iron",60)==0,"fill original twenty cell source to exact capacity")
	check(build.cancel(cancel_id) and home.stations[cancel_id].refund and home.stations[cancel_id].grid.count("wood")==3,"overflow refund becomes finite recoverable packet at site")
	build.selected_storage=cancel_id; arena.ui.page="storage"; near(cancel_id)
	check(not arena.transfer_from_bag(0,1) and build.readonly(),"refund packet cannot accept unrelated new inventory")
	arena.bag.entries.clear(); check(arena.transfer_from_store("wood") and arena.bag.count("wood")==3,"refund packet supports ordinary take-out without loss")
	build.selected_storage="storage"; arena.player.position=Vector2(600,700)
	arena.bag.entries.clear(); arena.bag.add("sheet",2); arena.bag.add("fasteners",4)
	check(build.begin("shared_cabinet",Vector2(936,720)),"shared cabinet uses exact approved recipe")
	var shared_id: String=build.projects.keys()[0]; near(shared_id); build.advance_project(shared_id,15)
	check(not build.projects.has(shared_id) and home.stations[shared_id].grid.columns==4 and home.stations[shared_id].grid.rows==6 and home.stations[shared_id].shared,"shared cabinet finishes with twenty-four cells in fifteen seconds")
	home.stations[shared_id].grid.add("wood",3); arena.ui.workbench.choice=0
	check(arena.ui.workbench.prepare_plan().missing.is_empty(),"manufacturing can source completed shared cabinet but not independent boxes")
	arena.home_site.change_level(1,Vector2(876,780)); arena.player.position=Vector2(876,780)
	check(build.shared_sources().any(func(source):return source.grid==home.stations[shared_id].grid),"shared materials remain in home network across floors")
	build.open_catalog(); check(paused and arena.ui.page=="construction","build catalog pauses world")
	arena.ui.back(); build.choose("wood_box"); check(not paused and build.placing=="wood_box","choosing blueprint returns to world placement")
	check(arena.ui.back() and build.placing=="","Escape cancels placement before opening settings")
	print("CONSTRUCTION: ",checks," checks; failed=",failed)
	arena.free();paused=false;quit(1 if failed else 0)
