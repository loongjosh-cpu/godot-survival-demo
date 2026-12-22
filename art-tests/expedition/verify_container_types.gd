extends SceneTree
var checks := 0
var failures := 0
func _initialize(): call_deferred("verify")
func check(value: bool,title: String):
	checks += 1
	if not value: failures += 1; printerr("FAIL: "+title)
	else: print("PASS: "+title)
func verify():
	var arena = load("res://expedition/school.tscn").instantiate(); root.add_child(arena); arena.set_physics_process(false)
	var types := {}; var baseline := {}
	for i in range(arena.containers.size()):
		var entry: Dictionary = arena.containers[i]; types[entry.type] = true
		baseline[i] = [entry.position.duplicate(),entry.capacity.duplicate(),entry.loot.duplicate()]
	check(types.size() == 9 and arena.containers.size() == 16,"nine types assigned to existing sixteen search points")
	check(arena.Layout.ContainerTypes.info("safe").dedicated == true,"safe uses dedicated artwork")
	arena.deploy(); arena.player.position = Vector2(432,340); arena.transition_portal(0)
	for index in [0,1,3,4,7,10,13]:
		var entry: Dictionary = arena.containers[index]; var type: Dictionary = arena.Layout.ContainerTypes.info(entry.type)
		arena.current_floor = int(entry.floor); arena.apply_floor()
		arena.update_props(); var closed = arena.container_sprites[index].texture
		check(closed == arena.container_appearance.textures[type.prefix+"-closed"],"type %s has matched closed art" % entry.type)
		entry.unlocked = true # Appearance fixture: tool access is covered by separate gate tests.
		entry.progress = entry.duration
		arena.player.position = arena.container_position(index)+Vector2(0,20); arena.begin_search(index); arena.update_props()
		var opened = arena.container_sprites[index].texture
		check(opened != closed and opened.get_size() == closed.get_size(),"type %s changes to aligned open canvas" % entry.type)
		var sprite: Sprite2D=arena.container_sprites[index]
		var path: String="res://expedition/art/school/%s-closed-v1.png" % type.prefix
		var base: Rect2=arena.container_appearance.Grounding.base(path)
		var foot: Vector2=(Vector2(base.get_center().x,base.end.y)-sprite.region_rect.position+sprite.offset)*sprite.scale
		check(foot.is_zero_approx(),"type %s keeps opaque foot baseline when open" % entry.type)
		check([entry.position,entry.capacity,entry.loot] == baseline[index],"type %s keeps position capacity and loot" % entry.type)
		arena.ui.back()
	arena.current_floor = 1; arena.apply_floor()
	arena.player.position = arena.container_position(1)+Vector2(0,20); arena.begin_search(1)
	check(paused and arena.accessible_store(),"new type container opens existing paused item UI")
	check(arena.container_type_name(1) == "文件柜","item UI can display explicit type name")
	check(not arena.container_appearance.empty_indices.has(1),"searched nonempty file cabinet has no empty mark")
	arena.bag.entries.clear() # Keep this appearance fixture independent of the evolving starting bag.
	for id in arena.containers[1].loot.keys(): arena.take_loot(id)
	check(arena.container_appearance.empty_indices.has(1),"taking final item adds empty mark while UI paused")
	arena.bag.add("paper",1); arena.transfer_from_bag(arena.bag.entries.size()-1,1)
	check(not arena.container_appearance.empty_indices.has(1),"returning item removes empty mark")
	for id in arena.containers[1].loot.keys(): arena.take_loot(id)
	check(arena.container_appearance.empty_indices.has(1),"file cabinet is empty before testing floor switch")
	arena.ui.back(); arena.player.position = Vector2(144,384); arena.transition_portal(2)
	check(not arena.container_appearance.empty_indices.has(1),"off-floor empty marks do not appear upstairs")
	check(not arena.persistence_enabled,"container types keep testing saves disabled")
	print("CONTAINER TYPE CHECKS: ",checks," failed=",failures); quit(1 if failures else 0)
