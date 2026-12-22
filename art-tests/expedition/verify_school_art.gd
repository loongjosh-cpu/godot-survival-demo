extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	check(arena.classroom_art.textures.size() == 6,"six classroom textures load from workspace")
	check(arena.classroom_art.textures.floor.get_size() == Vector2(48,48),"floor uses 48px tile specification")
	check(arena.classroom_art.textures.desk.get_size() == Vector2(96,80),"desk canvas supports ground anchor")
	check(arena.classroom_art.textures.desk.get_image().get_pixel(0,0).a == 0,"furniture background is actually transparent")
	check(not arena.classroom_art.visible,"classroom art hidden at home")
	arena.deploy(); check(not arena.classroom_art.visible,"classroom art hidden outdoors")
	arena.player.position = Vector2(432,340); arena.transition_portal(0)
	check(arena.classroom_art.visible and arena.classroom_art.classroom_rooms[1].size() == 3 and arena.classroom_art.classroom_rooms[2].size() == 2,"three first-floor and two second-floor classrooms use art")
	arena.update_props(); check(arena.container_sprites[0].texture == arena.classroom_art.textures["cabinet-closed"],"unsearched container uses closed classroom cabinet")
	arena.containers[0].progress = arena.containers[0].duration; arena.player.position = arena.container_position(0)+Vector2(0,20); arena.begin_search(0); arena.update_props()
	check(arena.container_sprites[0].texture == arena.classroom_art.textures["cabinet-open"],"searched classroom cabinet visibly opens")
	arena.ui.back(); arena.player.position = Vector2(144,384); arena.transition_portal(2)
	check(arena.classroom_art.visible,"classroom art remains available on second floor")
	var exclusive := true
	for floor_index in [1,2]:
		for value in arena.classroom_art.floor_sprites[floor_index]: exclusive = exclusive and value.visible == (floor_index == 2)
	check(exclusive,"only current floor classroom furniture is visible")
	var doors_clear := true
	for floor_index in [1,2]:
		for room in arena.classroom_art.classroom_rooms[floor_index]:
			for gap in room.doors:
				if gap[0] != "N": continue
				var doorway := Rect2(gap[1],room.rect.position.y-36,gap[2],48)
				for span in arena.classroom_art.north_wall_spans[floor_index]: doors_clear = doors_clear and not span.intersects(doorway)
	check(doors_clear,"north doorways stay visually open in south classrooms")
	var aligned := true
	for value in arena.classroom_art.furniture_sprites:
		var rect: Rect2 = value.get_meta("footprint")
		aligned = aligned and is_equal_approx(value.position.y+40,rect.end.y)
	check(aligned,"all desk artwork feet match existing collision footprints")
	arena.update_props()
	check(arena.container_sprites[8].texture == arena.classroom_art.textures["cabinet-closed"],"second floor student cabinet receives classroom texture")
	check(not arena.persistence_enabled,"art sample does not enable gameplay saves")
	print("SCHOOL ART CHECKS PASSED: ",checks); quit()
