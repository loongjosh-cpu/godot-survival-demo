extends SceneTree
var checks:=0
var failed:=false
func _initialize(): call_deferred("verify")
func check(value: bool,message: String):
	if not value: failed=true; printerr("FAIL: ",message); return
	checks+=1; print("PASS: ",message)
func verify():
	var arena=load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var fixed: Sprite2D=arena.home_site.stations.storage.sprite
	check(is_equal_approx(fixed.scale.x,fixed.scale.y),"fixed cabinet is not stretched vertically")
	var footprint: Rect2=arena.home_site.stations.storage.foot
	var entry=arena.construction.spec("iron_cabinet"); arena.bag.entries.clear()
	for id in entry.inputs: arena.bag.add(id,entry.inputs[id])
	check(arena.construction.begin("iron_cabinet",Vector2(936,552)),"calibration uses a real paid construction project")
	var key=arena.construction.projects.keys()[0]; arena.player.position=arena.home_site.stations[key].position+Vector2(0,30); arena.construction.advance_project(key,15)
	var built: Sprite2D=arena.home_site.stations[key].sprite
	check(fixed.scale.is_equal_approx(built.scale) and fixed.region_rect==built.region_rect,"fixed and built cabinets share the same projection and pixel scale")
	var rect: Rect2=arena.home_site.stations[key].foot
	var limits: Vector2=arena.home_site.Grounding.limit(entry.art,Vector2(32,72))
	var preview: Rect2=arena.home_site.Grounding.placement_rect(entry.art,Vector2(rect.get_center().x,rect.end.y),limits)
	check(preview.is_equal_approx(Rect2(built.position+built.get_rect().position*built.scale,built.get_rect().size*built.scale)),"placement ghost and physical completed sprite align exactly")
	check(arena.home_site.stations.storage.foot==footprint,"presentation does not change storage collision footprint")
	arena.set_phase("field"); arena.current_floor=1; arena.apply_floor()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	var cabinet: Sprite2D=arena.container_sprites[1]
	check(cabinet.scale.is_equal_approx(fixed.scale) and cabinet.region_rect==fixed.region_rect,"school and home file cabinets now match in size")
	var scale: Vector2=cabinet.scale; var offset: Vector2=cabinet.offset; var region: Rect2=cabinet.region_rect
	arena.containers[1].progress=arena.containers[1].duration; arena.player.position=arena.container_position(1)+Vector2(0,20); arena.begin_search(1); arena.update_props()
	check(paused and cabinet.texture==arena.container_appearance.textures["container-file-open"],"real search opens matched artwork and pauses game")
	check(cabinet.scale==scale and cabinet.offset==offset and cabinet.region_rect==region,"opening cannot resize or shift cabinet")
	arena.ui.back(); arena.update_props()
	check(cabinet.scale==scale and cabinet.offset==offset,"closing keeps foot origin fixed")
	var body=arena.container_bodies[1]; await physics_frame
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		arena.player.position=body.position+direction*40
		var collision=arena.player.move_and_collide(-direction*80)
		check(collision!=null and (collision.get_collider()==body or direction==Vector2.DOWN),"cabinet/adjacent south wall blocks approach from "+str(direction))
	check(not arena.persistence_enabled,"calibration keeps ordinary test saving disabled")
	arena.free(); paused=false; print("PROP CALIBRATION CHECKS PASSED: ",checks); quit(1 if failed else 0)
