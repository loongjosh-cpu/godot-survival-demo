extends SceneTree
var arena
var checks := 0
func _initialize(): call_deferred("verify")
func check(value: bool, message: String):
	if not value: printerr("FAIL: "+message); quit(1); assert(value,message)
	checks += 1; print("PASS: "+message)
func key(code: int):
	for pressed in [true,false]:
		var event := InputEventKey.new(); event.keycode = code; event.physical_keycode = code; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func mouse(point: Vector2, pressed: bool, ctrl := false):
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0; event.ctrl_pressed = ctrl
	event.position = root.get_final_transform()*point; event.global_position = event.position
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func motion(point: Vector2, held := true):
	var event := InputEventMouseMotion.new(); event.position = root.get_final_transform()*point
	event.global_position = event.position; event.relative = Vector2(40,40); event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func verify():
	arena = load("res://expedition/run.tscn").instantiate(); arena.save_path = "res://saves/character-layout-unused.json"
	root.add_child(arena); arena.set_physics_process(false)
	for enemy in arena.zombies: enemy.set_physics_process(false)
	check(not arena.ui.is_character_page(),"home warehouse is a separate storage page")
	var clean := true
	for button in arena.ui.panel.find_children("*","Button",true,false):
		if button.text.contains("整理"): clean = false
	check(clean and arena.ui.panel.find_children("*","OptionButton",true,false).is_empty(),"storage has no organization or category controls")
	await key(KEY_B)
	check(arena.ui.menu_open and arena.ui.is_character_page() and arena.ui.page == "character","B opens character instead of warehouse")
	check(not arena.accessible_store(),"character page does not transfer items into an invisible warehouse")
	check(arena.ui.portrait.texture != null and not arena.ui.status_hud.visible,"portrait is loaded and external HUD does not overlap character page")
	check(arena.ui.equipment_buttons.size() == 2,"two working weapon slots surround portrait")
	check(arena.ui.board.get_global_rect().position.x > arena.ui.portrait.get_global_rect().end.x,"backpack is right of full-body portrait")
	check(root.get_visible_rect().encloses(arena.ui.panel.get_global_rect()),"character panel stays within viewport")
	arena.bag.entries.clear(); arena.bag.add("axe",1); arena.ui.rebuild(); await process_frame
	var point: Vector2 = arena.ui.board.get_global_rect().position+Vector2(8,8)
	var target: Vector2 = arena.ui.equipment_buttons[0].get_global_rect().get_center()
	await mouse(point,true); await motion(target); await motion(target+Vector2(1,0)); await mouse(target,false)
	check(arena.equipment[0] == "axe" and arena.bag.count("axe") == 0 and arena.bag.count("knife") == 1,"real drag equips weapon and returns old weapon to bag")
	await process_frame
	point = arena.ui.equipment_buttons[0].get_global_rect().get_center()
	target = arena.ui.board.get_global_rect().position+Vector2(2*19+8,8)
	await mouse(point,true); await motion(target); await motion(target+Vector2(1,0)); await mouse(target,false)
	check(arena.equipment[0] == "" and arena.bag.count("axe") == 1,"native equipped weapon drag returns to backpack")
	await process_frame
	point = arena.ui.equipment_buttons[1].get_global_rect().get_center(); target = arena.ui.equipment_buttons[0].get_global_rect().get_center()
	await mouse(point,true); await motion(target); await motion(target+Vector2(1,0)); await mouse(target,false)
	check(arena.equipment == ["club",""],"native weapon drag moves between slots")
	arena.select_weapon(1); arena.phase = "field"; arena.request_attack()
	check(arena.attack_time < 0,"empty weapon slot cannot attack")
	arena.phase = "home"
	var full_amount: int=arena.bag.columns*arena.bag.rows*arena.ui.Items.info("wood").stack
	arena.bag.entries.clear(); arena.bag.add("wood",full_amount)
	arena.unequip_to_bag(0,Vector2i(0,0))
	check(arena.equipment[0] == "club" and arena.bag.count("wood") == full_amount,"full backpack rejects unequip without losing weapon")
	arena.bag.entries.clear(); arena.ui.rebuild(); await process_frame
	point = arena.ui.equipment_buttons[0].get_global_rect().get_center()
	await mouse(point,true); await motion(point+Vector2(40,30)); await motion(point+Vector2(41,30))
	check(root.gui_is_dragging(),"equipped weapon starts native drag")
	await key(KEY_ESCAPE); await mouse(point+Vector2(41,30),false)
	check(arena.equipment == ["club",""] and arena.bag.entries.is_empty(),"Esc cancels equipped weapon drag without loss")
	await key(KEY_ESCAPE)
	check(not arena.ui.menu_open and arena.home_site.visible and not paused,"Esc returns from character to home without settings")
	arena.set_phase("field"); arena.ui.loot_container = 0; arena.containers[0].progress = arena.containers[0].duration
	arena.player.position = arena.container_position(0)+Vector2(0,20); arena.ui.menu_open = true; arena.ui.rebuild()
	for enemy in arena.zombies: enemy.set_physics_process(false)
	check(not arena.ui.is_character_page(),"search opens clean storage page")
	await key(KEY_B)
	check(arena.ui.is_character_page() and arena.ui.loot_container == -1,"B from looting opens character and clears container context")
	check(paused,"character inventory pauses field simulation")
	var last: Vector2i=Vector2i(arena.bag.columns-1,arena.bag.rows-1)
	arena.bag.entries = [{"id":"cloth","quantity":7,"x":last.x,"y":last.y}]; arena.ui.rebuild(); await process_frame
	var scroll = arena.ui.board.get_parent(); await process_frame
	point = arena.ui.board.get_global_rect().position+Vector2(last.x*19+8,last.y*19+8)
	check(not scroll is ScrollContainer and arena.ui.panel.get_global_rect().encloses(arena.ui.board.get_global_rect()),"all current backpack rows visible without scrolling")
	await mouse(point,true,true); await mouse(point,false,true)
	check(root.gui_is_dragging() and root.gui_get_drag_data().quantity == 1,"bottom row supports actual click pickup")
	await key(KEY_ESCAPE)
	check(not root.gui_is_dragging() and arena.bag.count("cloth") == 7,"Esc cancels bottom-row pickup without loss")
	arena.health = 51; arena.stamina = 37; await process_frame
	check(arena.ui.character_bars[0].value == 51 and arena.ui.character_bars[1].value == 37,"character status bars stay current")
	await key(KEY_B)
	check(not arena.ui.menu_open,"B closes character page")
	check(not FileAccess.file_exists(arena.save_path),"redesigned UI creates no gameplay save")
	print("CHARACTER LAYOUT CHECKS PASSED: ",checks); quit()
