extends "res://expedition/kitchen_panel.gd"
const BREW=preload("res://expedition/data/brewing_recipes.json")
var operation:="发酵"
var with_hops := false
func preview_recipe(recipe: Dictionary) -> Dictionary:
	var result: Dictionary=super.preview_recipe(recipe)
	if operation=="发酵" and with_hops:
		result.inputs.hops=1;result.outputs.fermented_liquid=int(result.outputs.fermented_liquid)+1
	return result
func recipe_duration(recipe: Dictionary) -> String:
	var minutes:=int(recipe.get("minutes",0))
	if minutes>0 and minutes%1440==0:return "%d游戏日" % (minutes/1440)
	if minutes>0 and minutes%60==0:return "%d游戏小时" % (minutes/60)
	return "%d游戏分钟" % minutes
func _init():
	RECIPES=BREW.data.duplicate(true);station_title="酿酒装置";CATEGORIES=["全部","发酵"]
func category(_recipe: Dictionary) -> String:return operation
func create_order():return load("res://systems/background_order.gd").new()
func change_batch(_amount: int) -> void:pass
func accepts(id: String) -> bool:
	if operation=="发酵" and id=="hops":return true
	if id=="water":return true
	for recipe in RECIPES:
		if recipe.inputs.has(id):return true
	return false
func approve() -> bool:
	if not arena.labor_allowed(true) or arena.phase!="home" or not arena.home_site.accessible(station_id):return false
	if order.state in ["ready","working"]:return reject_start("这一批仍在%s，请完成或取消后再投料" % operation)
	var fee: float=float(spec().energy)*arena.survival.energy_cost_scale()
	if arena.survival.energy<fee or arena.health<=20 or not arena.survival.can_accelerate():return reject_start("精力或身体状态不足，休息补给后再投料")
	batch_count=1
	if not prepare_materials(true):return false
	order=create_order();order.configure(spec(),1,left,arena.bag);order.deliver=deliver_outputs
	if not order.begin_unit():return reject_start(order.issue)
	order.start_at(arena.world_time);arena.survival.energy-=fee;close()
	arena.message("已投料，后台%s%s；不需长按E，暂停界面冻结计时" % [operation,recipe_duration(order.recipe)])
	return true
func advance_work(_delta: float) -> float:return 0.0
func advance_background(now: float) -> void:
	if order.state!="working":return
	for entry in left.entries:
		if int(entry.get("locked",0))>0 and entry.has("expires_at") and float(entry.expires_at)<=now+0.000001:
			order.cancel();order.issue="原料变质，%s已取消" % operation;left.expire(now);return
	var was_working: bool=order.state=="working";order.advance_calendar(now)
	if was_working and order.state=="done":arena.message("一批%s完成；成品已交付，装置不会自动续批" % operation)
func deliver_outputs(outputs: Dictionary) -> bool:
	var station: Dictionary=arena.home_site.stations[station_id]
	var nearby: bool=arena.phase=="home" and arena.home_site.level==station.floor and arena.home_site.accessible(station_id)
	return arena.drops.deliver(outputs,station.position+Vector2(0,20),"home",station.floor,nearby)
func rebuild() -> void:
	rebuild_without_fuel()
	if not active:return
	for child in frame.get_children():
		if child is Label and "分 · 精力" in child.text:child.text="%s%s · 投料精力%d" % [operation,recipe_duration(spec()),int(spec().energy)];child.add_theme_font_size_override("font_size",8)
	var count=frame.get_node("BatchCount")
	for child in count.get_children():
		if child is Button:child.disabled=true
	count.hide()
	for child in frame.get_children():
		if child is Label and child.text=="批数":child.hide()
	var craft=frame.get_node("CraftButton");craft.tooltip_text="投料后后台加工；一台同时一批，不自动续批"
	if order.state=="working":
		craft.text="取消"+operation;status.text="%s中 · 剩余%d游戏分钟" % [operation,maxi(0,ceili((order.deadline-arena.world_time)/60))]
	elif not craft.disabled:craft.text="投料"+operation;status.text="自动加工 · 无需长按E"
	for card in recipe_buttons:
		for recipe in RECIPES:
			if card.name=="Recipe_"+str(recipe.id):card.tooltip_extra="%s%s；投料精力%d；无需能源" % [operation,recipe_duration(recipe),int(recipe.energy)]
	if operation=="发酵":
		status.hide()
		var toggle:=Button.new();toggle.name="IncludeHops";toggle.toggle_mode=true;toggle.text="啤酒花：已加入" if with_hops else "啤酒花：不加入";toggle.position=Vector2(120,174);toggle.size=Vector2(140,20);toggle.add_theme_font_size_override("font_size",9);toggle.button_pressed=with_hops;toggle.disabled=order.state in ["ready","working"];toggle.tooltip_text="额外投入啤酒花，增加本批发酵液产出"
		toggle.toggled.connect(change_hops);frame.add_child(toggle)
func change_hops(value: bool) -> void:
	if order.state in ["ready","working"] or not return_recipe_materials():rebuild();return
	with_hops=value;prepare_materials(true);rebuild()
func _process(delta: float) -> void:
	process_without_fuel(delta)
	if not active and (arena.ui.menu_open or arena.ui.has_open_workbench()):
		meter.hide();status.hide();return
	if not active and order.state=="working" and status.visible:
		status.text="%s中 · 剩%d分" % [operation,maxi(0,ceili((order.deadline-arena.world_time)/60))]
