extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	var arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var art = arena.special_room_art
	var enemy_layers := true
	for enemy in arena.zombies: enemy_layers = enemy_layers and enemy.z_index == int(enemy.position.y)
	check(enemy_layers,"enemy ground sorting initialized before first AI tick")
	check(art.textures.size() == 6,"six specialized textures load")
	check(art.textures["clinic-bed"].get_image().get_pixel(0,0).a == 0,"bed background is transparent")
	check(art.room_sets[1].size() == 2 and art.room_sets[2].size() == 2,"office clinic computer room and library receive specialized art")
	check(art.sprites.size() == 14,"six office desks four beds and four bookcases created")
	check(not art.visible,"specialized art hidden at home")
	arena.deploy(); check(not art.visible,"specialized art hidden outside")
	arena.player.position = Vector2(432,340); arena.transition_portal(0); arena.update_props()
	check(art.visible and arena.container_sprites[1].texture == arena.container_appearance.textures["container-file-closed"],"teacher file cabinet uses specialized texture")
	check(arena.container_sprites[5].texture == art.textures["medical-closed"],"medical cabinet closed before search")
	arena.containers[5].progress = arena.containers[5].duration; arena.player.position = arena.container_position(5)+Vector2(0,20); arena.begin_search(5); arena.update_props()
	check(arena.container_sprites[5].texture == art.textures["medical-open"],"medical cabinet open after search")
	var aligned := true
	for value in art.sprites:
		var rect: Rect2 = value.get_meta("footprint")
		aligned = aligned and is_equal_approx(value.position.y+value.texture.get_height()*0.5,rect.end.y)
	check(aligned,"all specialized furniture feet align to original collision footprint")
	var closed_size: Vector2 = art.textures["medical-closed"].get_size()
	check(closed_size == art.textures["medical-open"].get_size(),"medical states share canvas and ground anchor")
	arena.ui.back(); arena.player.position = Vector2(144,384); arena.transition_portal(2); arena.update_props()
	var exclusive := true
	for value in art.sprites: exclusive = exclusive and value.visible == (int(value.get_meta("floor")) == 2)
	check(exclusive,"only current floor specialized furniture is visible")
	check(arena.container_sprites[12].texture == arena.container_appearance.textures["container-file-closed"],"library resources use recognizable filing cabinet")
	check(not arena.persistence_enabled,"special room production keeps testing saves disabled")
	print("SPECIAL ROOM ART CHECKS PASSED: ",checks); quit()
