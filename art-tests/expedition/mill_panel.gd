extends "res://expedition/workbench_panel.gd"
const MILL=preload("res://expedition/data/mill_recipes.json")
func _init():
	RECIPES=MILL.data.duplicate(true); station_title="石磨"; CATEGORIES=["全部","食品原料"]
func category(_recipe: Dictionary) -> String: return "食品原料"
