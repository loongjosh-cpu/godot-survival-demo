extends SceneTree
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	if not value: printerr("FAIL: "+title); quit(1); assert(value,title)
	checks += 1; print("PASS: "+title)
func verify():
	var arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var art = arena.corridor_art
	check(art.textures.size() == 6 and art.textures["corridor-north"].get_size() == Vector2(48,48),"six corridor assets load with 48px floor tile")
	check(art.textures["stairs-up"].get_size() == Vector2(72,72) and art.textures["stairs-up"].get_image().get_pixel(0,0).a == 0,"72px stair asset has real transparent padding")
	check(not art.visible,"corridor art hidden at home")
	arena.deploy(); check(not art.visible,"corridor art hidden outside")
	arena.player.position = Vector2(432,340); arena.transition_portal(0)
	check(art.visible and art.stair_sprites.size() == 4,"four floor-specific stair sprites available indoors")
	var centers := true; var exclusive := true; var directions := true
	for value in art.stair_sprites:
		var entry: Dictionary = arena.portals[int(value.get_meta("portal"))]
		centers = centers and value.position == entry.position
		exclusive = exclusive and value.visible == (entry.floor == 1)
		directions = directions and value.texture == art.textures["stairs-up" if entry.to > entry.floor else "stairs-down"]
	check(centers,"stair sprites centered on actual interaction portals")
	check(exclusive,"only current floor stairs visible")
	check(directions,"up and down floors use matching distinct textures")
	var capacity := true
	for zone in art.zones: capacity = capacity and (zone.rect.size.x == 96 or zone.rect.size.y == 96)
	check(capacity,"corridor drawing preserves 96px walkable widths")
	arena.player.position = Vector2(144,384)
	check(arena.transition_portal(2) and arena.current_floor == 2,"E-equivalent portal activation reaches upper stair landing")
	exclusive = true
	for value in art.stair_sprites:
		var entry: Dictionary = arena.portals[int(value.get_meta("portal"))]
		exclusive = exclusive and value.visible == (entry.floor == 2)
	check(exclusive,"downstairs art replaces upstairs art after transition")
	arena.player.position = Vector2(144,384)
	check(arena.transition_portal(3) and arena.current_floor == 1,"stair artwork does not block return transition")
	check(not arena.persistence_enabled,"corridor update keeps gameplay saves disabled")
	print("CORRIDOR ART CHECKS PASSED: ",checks); quit()
