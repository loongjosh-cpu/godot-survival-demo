extends Button

var inventory_ui
var source := "bag"
var item_id := ""
var index := -1
var click_pending := false
var press_position := Vector2.ZERO
var dragged := false
var split_pending := false
var half_pending := false

func _make_custom_tooltip(_text: String) -> Object:
	var entry: Dictionary={}
	var inventory=inventory_ui.grid(source) if inventory_ui.has_method("grid") else inventory_ui.arena.bag if source=="bag" else inventory_ui.arena.current_grid()
	if inventory!=null and index>=0 and index<inventory.entries.size(): entry=inventory.entries[index]
	return load("res://expedition/item_tooltip.gd").build(inventory_ui,item_id,"",entry)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and click_pending:
		if event.position.distance_to(press_position) >= 5:
			dragged = true; click_pending = false
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				click_pending = true; dragged = false; press_position = event.position
				split_pending = event.ctrl_pressed or event.shift_pressed
				half_pending = event.shift_pressed and not event.ctrl_pressed
			else:
				var inspect := click_pending and not dragged and Rect2(Vector2.ZERO, size).has_point(event.position)
				click_pending = false
				if inspect:
					if split_pending: call_deferred("pick_up_one")
					else: inventory_ui.show_item(source, item_id, index)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			accept_event()
			inventory_ui.transfer_item(source, item_id, index, event.ctrl_pressed, event.shift_pressed)

func _get_drag_data(at_position: Vector2):
	dragged = true; click_pending = false
	var data: Dictionary = inventory_ui.drag_data(source, item_id, index, split_pending, half_pending)
	if data.is_empty(): return null
	data.grab_cell = Vector2i(floori(at_position.x / 19), floori(at_position.y / 19))
	data.grab_cell = data.grab_cell.clamp(Vector2i.ZERO, inventory_ui.Items.info(item_id).size - Vector2i.ONE)
	set_drag_preview(make_preview(data))
	return data

func pick_up_one() -> void:
	if not is_inside_tree() or not inventory_ui.menu_open or get_viewport().gui_is_dragging(): return
	var data: Dictionary = inventory_ui.drag_data(source, item_id, index, true, half_pending)
	if data.is_empty(): return
	data.grab_cell = Vector2i.ZERO; data.click_carry = true
	force_drag(data, make_preview(data))

func make_preview(data: Dictionary) -> Control:
	var preview := VBoxContainer.new(); preview.theme = inventory_ui.panel.theme
	var picture := TextureRect.new(); picture.texture = inventory_ui.icon(item_id)
	picture.custom_minimum_size = Vector2(28,28); picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; preview.add_child(picture)
	var amount := Label.new(); amount.text = "×%d" % int(data.quantity); amount.add_theme_font_size_override("font_size",10); preview.add_child(amount)
	preview.modulate.a = 0.85
	return preview

func _can_drop_data(at_position: Vector2, data) -> bool:
	return inventory_ui.can_drop_on_item(source, index, at_position, data)

func _drop_data(at_position: Vector2, data) -> void:
	inventory_ui.drop_on_item(source, index, at_position, data)
