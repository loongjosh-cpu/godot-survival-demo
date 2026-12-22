extends RefCounted
const RULES=preload("res://expedition/data/canteen_rules.json")
static func capacity() -> int:return int(RULES.data.capacity)
static func servings(entry: Dictionary) -> int:return clampi(int(entry.get("water_servings",0)),0,capacity())
static func ensure(entry: Dictionary) -> void:
	if entry.get("id","")=="canteen":entry.water_servings=servings(entry)
static func valid(entry: Dictionary) -> bool:
	if entry.get("id","")!="canteen":return true
	var amount=entry.get("water_servings",0)
	return (amount is int or amount is float) and is_finite(float(amount)) and float(amount)==int(amount) and int(amount)>=0 and int(amount)<=capacity()
