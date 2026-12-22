extends "res://expedition/workbench_panel.gd"
func _init():
	station_title="屠宰台";CATEGORIES=["全部","小猎物","大猎物"]
	RECIPES=preload("res://expedition/data/butcher_recipes.json").data.duplicate(true)
func category(recipe: Dictionary) -> String:
	return "大猎物" if Items.info(recipe.inputs.keys()[0]).body_class=="large" else "小猎物"

func rebuild() -> void:
	super.rebuild()
	if not active:return
	for card in recipe_buttons:
		var rid: String=card.name.trim_prefix("Recipe_")
		for recipe in RECIPES:
			if recipe.id!=rid:continue
			var input: String=recipe.inputs.keys()[0];card.icon=icon(input);card.item_id=input
			var lines: Array[String]=[]
			for product in recipe.outputs:lines.append(Items.info(product).name+"×"+str(int(recipe.outputs[product])))
			card.tooltip_extra="产出："+"、".join(lines)+"\n%d游戏分钟 · 基础精力%d" % [int(recipe.minutes),int(recipe.energy)]
	var index:=0
	for product in spec().outputs:
		if product==spec().outputs.keys()[0]:continue
		var point:=Vector2(121+(index%2)*70,137+int(index/2)*16)
		picture(product,point,Vector2(14,14));text("×%d" % int(spec().outputs[product]),point+Vector2(17,1)).add_theme_font_size_override("font_size",8);index+=1
	var craft=frame.find_child("CraftButton",true,false)
	if craft!=null:
		if craft.text=="制作":craft.text="屠宰"
		elif craft.text=="取消制作":craft.text="取消屠宰"
