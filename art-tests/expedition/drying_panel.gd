extends "res://expedition/brewing_panel.gd"
const DRY=preload("res://expedition/data/drying_recipes.json")
func _init():
	RECIPES=DRY.data.duplicate(true);station_title="晾晒架";operation="晾晒";CATEGORIES=["全部","晾晒"]
func accepts(id: String) -> bool:
	for recipe in RECIPES:
		if recipe.inputs.has(id):return true
	return false
