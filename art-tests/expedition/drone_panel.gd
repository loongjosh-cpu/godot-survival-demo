extends "res://expedition/workbench_panel.gd"
func _init():
	RECIPES=preload("res://expedition/data/drone_recipes.json").data.duplicate(true);station_title="无人机平台";CATEGORIES=["全部"]
func create_order():
	var result=load("res://systems/drone_order.gd").new();result.kitchen=self;return result
func approve() -> bool:
	if not arena.power.powered(station_id):return reject_start("平台缺电或已关闭")
	return super.approve()
