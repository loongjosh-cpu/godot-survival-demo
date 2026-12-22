extends "res://expedition/workbench_panel.gd"
const MEDICAL=preload("res://expedition/data/medical_recipes.json")
func _init():
	RECIPES=MEDICAL.data.duplicate(true);station_title="医疗台";CATEGORIES=["全部","医疗"]
func category(_recipe: Dictionary) -> String:return "医疗"
func create_order():
	var result=load("res://systems/electric_order.gd").new();result.kitchen=self;return result
func approve() -> bool:
	if not arena.power.can_work(station_id,100.0/(float(spec().minutes)/60.0)):return reject_start("医疗台缺电或已关闭；补电后可继续")
	return super.approve()
func rebuild():
	super.rebuild()
	if active:text("待机20W · 作业100Wh/批",Vector2(116,8)).add_theme_font_size_override("font_size",8)
