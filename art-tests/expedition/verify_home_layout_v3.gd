extends "res://expedition/verify_home_raid.gd"
func verify():
	await setup();var home=arena.home_site
	check(home.SIZE==Vector2i(1728,1920) and home.SIZE.y>home.SIZE.x,"map is a tall seventy-two by eighty tile rectangle")
	check(home.COMPOUND.position.y==home.HOUSE.end.y and home.DEFENSE_AREA.position.y==home.COMPOUND.end.y,"house courtyard and exterior defenses stack with no orphan strip")
	check(home.DEFENSE_AREA.size==Vector2(816,240),"exterior deployment is thirty-four by ten tiles")
	check(home.HOUSE.position.x==home.COMPOUND.position.x and home.COMPOUND.position.x==home.DEFENSE_AREA.position.x and home.HOUSE.size.x==home.COMPOUND.size.x and home.COMPOUND.size.x==home.DEFENSE_AREA.size.x,"all three zones have aligned equal width")
	check(home.DEFENSE_AREA.size.y*2==home.COMPOUND.size.y,"exterior deployment has half the courtyard area")
	var fences: Array=home.fences(0);var back_clear:=true
	for rect in fences:back_clear=back_clear and rect.position.y>=home.HOUSE.end.y-12
	check(back_clear,"courtyard fences no longer surround rear or sides of the house")
	check(home.stations.gate.foot==home.GATE_RECT and home.GATE_POINT.y==1440,"gate collision and interaction anchor move together")
	check(arena.raids.navigation_for(0).region.size==Vector2i(72,80),"raid path grid covers expanded full map")
	check(home.inside_home(Vector2(900,700)) and home.inside_home(Vector2(900,1200)) and not home.inside_home(Vector2(900,1900)),"raid inside test includes both house and courtyard but excludes outer zone")
	arena.player.position=Vector2(900,1100)
	check(arena.construction.placement_issue(arena.construction.spec("small_planter"),Vector2(650,1100))=="","normal courtyard construction remains available")
	check(arena.construction.placement_issue(arena.construction.spec("small_planter"),Vector2(720,720))=="","indoor construction remains available after separating courtyard bounds")
	arena.raids.gate_open=true;arena.raids.apply_gate();arena.player.position=Vector2(876,1512)
	for point in [Vector2(600,1512),Vector2(1104,1584),Vector2(720,1608)]:
		check(arena.construction.placement_issue(arena.construction.spec("automatic_turret"),point)=="","outer turret build and protected access at "+str(point))
	check(arena.construction.placement_issue(arena.construction.spec("small_planter"),Vector2(1104,1584))!="","normal facilities do not inherit outside defensive deployment permission")
	var nav=arena.raids.navigation_for(0)
	var start: Vector2i=arena.raids.free_cell(nav,home.RAID_ORIGIN)
	var finish: Vector2i=arena.raids.free_cell(nav,Vector2(900,700))
	check(not nav.get_id_path(start,finish,false).is_empty(),"open gate connects new spawn zone through courtyard to house")
	arena.raids.gate_open=false;arena.raids.apply_gate()
	check(not arena.raids.line_clear(Vector2(876,1480),Vector2(876,1400),0),"closed relocated gate still blocks line of sight")
	check(arena.drops.safe_position(Vector2(1000,700),"home",0).distance_to(Vector2(1000,700))<50,"indoor drops stay indoors rather than being clamped to courtyard")
	check(arena.drops.safe_position(Vector2(1104,1608),"home",0).distance_to(Vector2(1104,1608))<50,"exterior deployment drops stay at their actual place")
	check(arena.camera.limit_bottom==1920 and arena.minimap_bounds().size==Vector2(1728,1920),"camera and minimap follow new map extent")
	start_first();check(arena.raids.actors[0].position==home.RAID_ORIGIN,"real first raid uses relocated lower approach spawn")
	arena.free();paused=false;await process_frame;print("HOME LAYOUT V3: ",checks," checks; failed=",failed);quit(1 if failed else 0)
