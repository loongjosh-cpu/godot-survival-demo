extends "res://expedition/workbench_panel.gd"
func _init():
	station_title="缝纫台"; CATEGORIES=["全部","材料","背包","护甲","隐蔽装备"]
	RECIPES=preload("res://expedition/data/sewing_recipes.json").data.duplicate(true)
func category(recipe: Dictionary) -> String:
	if Items.info(recipe.outputs.keys()[0]).has("gear_group"):return "隐蔽装备"
	if Items.info(recipe.outputs.keys()[0]).has("armor_reduction"):return "护甲"
	return "背包" if Items.info(recipe.outputs.keys()[0]).has("pack_bonus") else "材料"

func rebuild() -> void:
	super.rebuild()
	if not active:return
	button("修补 / 拆解",Vector2(284,7),108,func():close();arena.armor_work.open(station_id))
func approve() -> bool:
	if arena.armor_work.jobs.has(station_id):arena.ui.notice("先完成或取消护甲工作");return false
	return super.approve()
