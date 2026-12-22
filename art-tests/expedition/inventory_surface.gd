extends Control

var inventory_ui
var target := "bag"

func _can_drop_data(at_position: Vector2, data) -> bool:
	return inventory_ui.can_drop(target, at_position, data)

func _drop_data(at_position: Vector2, data) -> void:
	inventory_ui.drop(target, at_position, data)
