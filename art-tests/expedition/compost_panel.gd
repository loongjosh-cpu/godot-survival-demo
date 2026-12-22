extends "res://expedition/brewing_panel.gd"
const COMPOST=preload("res://expedition/data/compost_recipes.json")
func _init():
	RECIPES=COMPOST.data.duplicate(true);station_title="堆肥箱";CATEGORIES=["全部","堆肥"];operation="堆肥"
func accepts(id: String) -> bool:
	for recipe in RECIPES:
		if recipe.inputs.has(id):return true
	return false
