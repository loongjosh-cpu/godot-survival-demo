extends "res://expedition/verify_advanced_batch.gd"
func shot(label: String):
	for i in range(8):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/injuries-"+label+".png")
func select_item(id: String):
	for i in range(arena.bag.entries.size()):
		if arena.bag.entries[i].id==id:arena.ui.show_item("bag",id,i);return
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false)
	arena.set_phase("field");arena.player.position=Vector2(168,240)
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.medical=load("res://systems/injury_state.gd").new()
	for kind in ["scratch","tear","bite","fracture"]:arena.medical.add_wound(kind,arena.world_time)
	arena.medical.diseases={"wound_infection":arena.world_time+72*3600,"zombie_infection":arena.world_time+48*3600};arena.health=55
	arena.publish_presentation();await shot("hud")
	var strip=arena.ui.get_node_or_null("InjuryHud")
	for child in arena.ui.get_children():
		if child.get_script()==load("res://expedition/injury_hud.gd"):strip=child
	if strip!=null:
		var icon=strip.get_node("Injury_bite");var motion:=InputEventMouseMotion.new();motion.position=root.get_final_transform()*icon.get_global_rect().get_center();Input.parse_input_event(motion);Input.flush_buffered_events()
		await create_timer(0.8).timeout
		await shot("risk-tooltip")

	arena.bag.entries.clear()
	for id in ["bandage","medicine","antibiotics","serum","splint"]:arena.bag.add(id,1)
	arena.ui.toggle_character();select_item("bandage");await shot("bandage-preview")
	select_item("medicine");await shot("medicine-preview")
	select_item("serum");await shot("serum-preview")
	arena.ui.back();arena.set_phase("home");arena.medical=load("res://systems/injury_state.gd").new();near("workbench");arena.ui.workbench.open();arena.ui.workbench.change_category(arena.ui.workbench.CATEGORIES.find("医疗"));arena.bag.add("clean_cloth",2)
	for recipe in arena.ui.workbench.RECIPES:
		if recipe.id=="MED-001":arena.ui.workbench.select_recipe(recipe)
	await shot("medical-recipes")
	print("INJURIES: six actual views; statuses and supplies are explicit presentation fixtures");quit()
