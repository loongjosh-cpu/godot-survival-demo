extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	var arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var art = arena.first_floor_art
	check(art.textures.size() == 6 and art.rooms.size() == 4,"six textures cover four remaining first floor areas")
	check(art.sprites.size() == 6,"maintenance furniture supply boxes planter and entrance sign instantiated")
	check(not art.visible,"first floor fixtures hidden at home")
	arena.deploy(); check(not art.visible,"fixtures hidden outside")
	arena.player.position = Vector2(432,340); arena.transition_portal(0); arena.update_props()
	check(art.visible,"remaining rooms visible on first floor")
	var covered := {}
	for room in arena.classroom_art.classroom_rooms[1]: covered[room.name] = true
	for room in arena.special_room_art.room_sets[1]: covered[room.name] = true
	for room in art.rooms: covered[room.name] = true
	check(covered.size() == 9,"all nine first floor rooms have basic ground and furniture art")
	var aligned := true
	for value in art.sprites:
		var rect: Rect2 = value.get_meta("footprint")
		aligned = aligned and is_equal_approx(value.position.y+value.texture.get_height()*0.5,rect.end.y)
	check(aligned,"all new furniture shares geometry ground anchors")
	check(arena.container_sprites[3].texture == arena.container_appearance.textures["cabinet-closed"] and arena.container_sprites[4].texture == arena.container_appearance.textures["container-tool-closed"],"maintenance search points retain identity with tool chests")
	check(arena.container_sprites[7].texture == arena.container_appearance.textures["container-supply-closed"],"storage supplies use matching crate sprite")
	await physics_frame
	var sign_blocks: bool = arena.player.test_move(Transform2D(0,Vector2(636,880)),Vector2(0,40))
	check(sign_blocks,"new entrance sign has actual collision footprint")
	var entrance_clear: bool = not arena.player.test_move(Transform2D(0,Vector2(768,860)),Vector2(0,100))
	check(entrance_clear,"entrance sign does not obstruct main entrance path")
	arena.player.position = Vector2(144,384); arena.transition_portal(2)
	check(not art.visible,"first floor-only art hidden upstairs")
	check(not arena.persistence_enabled,"first floor completion keeps test saves disabled")
	print("FIRST FLOOR ART CHECKS PASSED: ",checks); quit()
