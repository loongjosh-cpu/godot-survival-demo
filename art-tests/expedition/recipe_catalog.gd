extends RefCounted
const DATA = preload("res://expedition/data/workbench_recipes.json")
static func all() -> Array:
	return DATA.data.duplicate(true)
