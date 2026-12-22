extends RefCounted
static func uses(entry: Dictionary) -> int:return clampi(int(entry.get("filter_uses",10)),0,10)
static func same(a: Dictionary,b: Dictionary) -> bool:
	if a.get("id","")=="drone":return preload("res://expedition/drone_state.gd").state(a)==preload("res://expedition/drone_state.gd").state(b)
	if a.get("id","")=="extinguisher":return preload("res://expedition/fire_item_state.gd").uses(a)==preload("res://expedition/fire_item_state.gd").uses(b)
	if a.get("id","")=="canteen":return preload("res://expedition/canteen_state.gd").servings(a)==preload("res://expedition/canteen_state.gd").servings(b)
	return a.get("id","")!="filter_module" or uses(a)==uses(b)
static func ensure(entry: Dictionary) -> void:
	if entry.get("id","")=="filter_module":entry.filter_uses=uses(entry)
