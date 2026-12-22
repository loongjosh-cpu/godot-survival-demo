extends "res://expedition/kitchen_panel.gd"
const DISTILL=preload("res://expedition/data/distiller_recipes.json")
func _init():
	RECIPES=DISTILL.data.duplicate(true);station_title="蒸馏器";CATEGORIES=["全部","材料"]
func category(_recipe: Dictionary) -> String:return "材料"
func accepts(id: String) -> bool:return id=="fermented_liquid"
func preview_recipe(recipe: Dictionary) -> Dictionary:return recipe.duplicate(true)
