extends Button
var inventory_ui
var item_id := ""
var tooltip_extra := ""
func _make_custom_tooltip(_text: String) -> Object:
	return load("res://expedition/item_tooltip.gd").build(inventory_ui,item_id,tooltip_extra)
