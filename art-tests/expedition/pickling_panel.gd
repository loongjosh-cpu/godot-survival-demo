extends "res://expedition/brewing_panel.gd"
const PICKLE=preload("res://expedition/data/pickling_recipes.json")
func _init():
	RECIPES=PICKLE.data.duplicate(true);station_title="腌制缸";operation="腌制";CATEGORIES=["全部","腌制"]
func accepts(id: String) -> bool:
	if id=="cucumber":return true
	for crop in arena.homestead.CROPS.data:
		if crop.id==id:return crop.get("cooked_ingredient",crop.id in ["potato","cabbage","carrot"])
	return false
