extends "res://expedition/item_name_button.gd"
var slot:=0
func _make_custom_tooltip(_text: String) -> Object:
	var state=inventory_ui.arena.backpacks
	return load("res://expedition/item_tooltip.gd").build(inventory_ui,item_id,tooltip_extra,state.armor_entry if slot==state.armor_slot() else {"equipped":true})
func _get_drag_data(_point: Vector2):
	var state=inventory_ui.arena.backpacks
	if state.slots[slot]=="" or not state.permitted(): return null
	var preview:=TextureRect.new(); preview.texture=inventory_ui.icon(state.slots[slot]); preview.custom_minimum_size=Vector2(28,28); preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; set_drag_preview(preview)
	return {"source":"tool","slot":slot,"id":state.slots[slot],"slots":state.slots.duplicate(),"phase":inventory_ui.arena.phase,"quantity":1,"armor":state.armor_entry.duplicate(true)}
func _can_drop_data(_point: Vector2,data) -> bool:
	if not inventory_ui.valid_drag(data): return false
	var state=inventory_ui.arena.backpacks
	if data.source=="tool": return int(data.slot)!=slot and state.slots[slot]==""
	return data.source=="bag" and state.accepts(data.id) and state.plan(int(data.index),slot).issue==""
func _drop_data(point: Vector2,data) -> void:
	if not _can_drop_data(point,data): return
	if data.source=="tool": inventory_ui.arena.backpacks.move(int(data.slot),slot)
	else: inventory_ui.arena.backpacks.equip(int(data.index),slot)
