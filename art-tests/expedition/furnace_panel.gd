extends "res://expedition/workbench_panel.gd"
func _init():
	station_title="熔炉"; CATEGORIES=["全部","燃料"]
	RECIPES=[{"id":"MAT-007","name":"木炭","inputs":{"wood":3},"outputs":{"charcoal":2},"minutes":30,"energy":3}]
func category(_recipe: Dictionary) -> String: return "燃料"
