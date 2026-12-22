extends "res://expedition/verify_field_tools.gd"
func shot(id: String):
	arena._update_sprite();arena.player.z_index=int(arena.player.position.y);arena.camera.reset_smoothing();arena.camera.force_update_scroll();arena.publish_presentation()
	await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/field-tools-"+id+".png")
func verify():
	arena=load("res://expedition/school.tscn").instantiate();root.add_child(arena);arena.set_physics_process(false);await process_frame
	for enemy in arena.zombies:enemy.set_physics_process(false)
	arena.bag.entries.clear();arena.bag.add("crowbar",1);arena.bag.add("bolt_cutters",1)
	var i:=locate("教师文件柜");setup_gate(i);arena.container_appearance.refresh();arena.container_gates.begin(i);arena.container_gates.tick(3)
	await shot("crowbar-progress")
	i=locate("后勤补给箱");arena.cancel_command();setup_gate(i);arena.container_appearance.refresh()
	await shot("chain-locked")
	arena.container_gates.begin(i);arena.container_gates.tick(6);await shot("chain-open")
	arena.ui.back();arena.set_phase("home");near("workbench");arena.ui.workbench.open();arena.ui.workbench.recipe_category="工具";select(arena.ui.workbench,"GEAR-018");arena.ui.workbench.rebuild()
	await shot("recipes")
	arena.free();paused=false;quit()

