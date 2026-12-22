extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	check(not arena.wall_art.visible,"walls hidden at home")
	arena.deploy(); check(not arena.wall_art.visible,"indoor walls hidden outdoors")
	arena.player.position = Vector2(432,340); arena.transition_portal(0)
	for floor_index in [1,2]:
		arena.current_floor = floor_index; arena.apply_floor()
		var low := true
		var exclusive := true
		for f in [1,2]:
			for piece in arena.wall_art.pieces[f]:
				exclusive = exclusive and piece.visible == (f == floor_index)
				if piece.get_meta("side") in ["W","E"]: low = low and piece.z_index == 1
		check(low,"side wall layer remains below actors on floor %d" % floor_index)
		check(exclusive,"wall visibility follows current floor %d" % floor_index)
		var pure := true
		var map_walls: Array = arena.minimap_walls()
		for entry in arena.Layout.furniture(floor_index): pure = pure and not map_walls.has(entry.rect)
		check(pure and arena.walls.size() > map_walls.size(),"map excludes furniture while physics retains it on floor %d" % floor_index)
		var doors_clear := true
		for room in arena.Layout.rooms(floor_index):
			for gap in room.doors:
				var r: Rect2 = room.rect
				var point := Vector2(gap[1]+gap[2]/2.0,r.position.y+6 if gap[0] == "N" else r.end.y-6) if gap[0] in ["N","S"] else Vector2(r.position.x+6 if gap[0] == "W" else r.end.x-6,gap[1]+gap[2]/2.0)
				for wall in map_walls: doors_clear = doors_clear and not wall.has_point(point)
		check(doors_clear,"map and wall geometry preserve door openings on floor %d" % floor_index)
	check(not arena.persistence_enabled,"testing still disables saves")
	print("WALL/MINIMAP CHECKS PASSED: ",checks); quit()
