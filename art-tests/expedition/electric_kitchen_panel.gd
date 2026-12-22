extends "res://expedition/kitchen_panel.gd"
func _init():
	RECIPES=FOOD.data.duplicate(true); station_title="完善厨房"; CATEGORIES=["全部","食物","净水","材料"]
func create_order():
	var result=load("res://systems/electric_order.gd").new(); result.kitchen=self; return result
func approve() -> bool:
	if not spec().get("cold",false) and not arena.power.can_work(station_id,100.0/(float(spec().minutes)/60.0)): return reject_start("缺电或厨房已关闭；有可用电力即可开始，无需储满100Wh")
	# Bypass the wood-charcoal kitchen's fuel check; energy sources are alternatives.
	return approve_without_fuel()
func rebuild() -> void:
	rebuild_without_fuel()
	if not active: return
	text("冷加工 · 无作业电费" if spec().get("cold",false) else "100Wh/批 · 按进度扣除",Vector2(120,8)).add_theme_font_size_override("font_size",8)
	if order.state in ["working","ready"]:
		text("本批余%.0fWh" % (float(order.recipe.get("electric_wh",100))*(1-order.progress)),Vector2(330,10)).add_theme_font_size_override("font_size",8)
	if order.state in ["working","ready"] and not order.recipe.get("cold",false) and not arena.power.can_work(station_id,100.0/(float(order.recipe.minutes)/60.0)): status.text="缺电或已关闭 · 保留进度，补电后长按E继续"
func _process(delta: float): process_without_fuel(delta)
