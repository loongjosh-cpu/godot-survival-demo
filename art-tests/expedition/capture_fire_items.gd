extends "res://expedition/verify_fire_items.gd"
func shot(label: String):
	arena._update_sprite();arena.camera.force_update_scroll();arena.publish_presentation();await process_frame;await process_frame;await process_frame
	root.get_texture().get_image().save_png("res://evidence/fire-items-"+label+".png")
func pointer(point: Vector2):
	arena.camera.force_update_scroll();var event:=InputEventMouseMotion.new();event.position=root.get_final_transform()*(arena.get_global_transform_with_canvas()*point);event.global_position=event.position;Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
func verify():
	await setup();arena.raids.enabled=false;arena.bag.entries.clear();arena.bag.add("molotov",3);arena.bag.add("extinguisher",1);arena.player.position=Vector2(888,1128);arena.player.velocity=Vector2.ZERO
	arena.camera.zoom=Vector2(1.6,1.6);arena.camera.global_position=Vector2(936,1128);arena.camera.reset_smoothing();var point:=Vector2(984,1128);var actor=enemy(point)
	arena.ui.toggle_character();arena.ui.show_item("bag","molotov",0);await shot("backpack")
	arena.fire_items.begin(0);await pointer(point);await shot("aim")
	arena.fire_items.target=point;arena.fire_items.queued=true;arena.fire_defense.advance(.2,false);await shot("windup")
	arena.ui.toggle_character();await shot("paused-windup");arena.ui.toggle_character();arena.fire_defense.advance(.2,false);arena.fire_defense.advance(.15,false);await shot("flight")
	arena.fire_defense.advance(.15,false);arena.fire_defense.advance(.3,false);await shot("burning")
	arena.player.position=Vector2(912,1128);aim("extinguisher",point);arena.fire_defense.advance(.2,false);await shot("spray");arena.ui.toggle_character();arena.ui.show_item("bag","extinguisher",find_item("extinguisher"));await shot("paused-recovery");arena.ui.toggle_character();arena.fire_defense.advance(.3,false)
	arena.ui.toggle_character();arena.ui.show_item("bag","extinguisher",find_item("extinguisher"));await shot("partial-extinguisher");clear_ui()
	near("workbench");var panel=arena.ui.workbench;panel.open();panel.recipe_category="工具";panel.select_recipe(panel.RECIPES.filter(func(r):return r.id=="GEAR-017")[0]);panel.rebuild();await shot("recipe")
	clear_ui();arena.set_phase("field");arena.current_floor=0;arena.apply_floor();arena.player.position=Vector2(168,408);arena.camera.global_position=Vector2(204,408);arena.camera.reset_smoothing()
	for zombie in arena.zombies:zombie.set_physics_process(false)
	arena.zombies[0].position=Vector2(240,408);arena.zombies[0].health=100;arena.enemy_floors[0]=0;arena.fire_defense.add_ground(Vector2(240,408),"field",0,6);arena.fire_defense.advance(.25,false);await shot("school-fire")
	arena.free();paused=false;await process_frame;quit()
