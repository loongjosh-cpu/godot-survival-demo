extends "res://expedition/item_name_button.gd"
var slot := 0
func _get_drag_data(_position: Vector2):
	var arena = inventory_ui.arena
	if arena.equipment[slot] == "" or arena.attack_time >= 0 or arena.phase == "ended": return null
	var preview := TextureRect.new(); preview.texture = inventory_ui.icon(arena.equipment[slot]); preview.custom_minimum_size = Vector2(28,28)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"source":"equipment","slot":slot,"id":arena.equipment[slot],"equipment":arena.equipment.duplicate(),"phase":arena.phase,"quantity":1}
func _can_drop_data(_position: Vector2, data) -> bool:
	return inventory_ui.valid_drag(data) and data.source in ["bag","equipment"] and inventory_ui.Items.weapon(data.id) >= 0 and inventory_ui.arena.attack_time < 0
func _drop_data(_position: Vector2, data) -> void:
	if not _can_drop_data(_position,data): return
	inventory_ui.clear_selection()
	if data.source == "equipment": inventory_ui.arena.move_equipment(int(data.slot),slot)
	else: inventory_ui.arena.equip_item(int(data.index),slot)
