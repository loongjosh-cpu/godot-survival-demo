extends TextureRect
var inventory_ui
var item_id := ""
func _make_custom_tooltip(_text: String) -> Object:
	return load("res://expedition/item_tooltip.gd").build(inventory_ui,item_id)
