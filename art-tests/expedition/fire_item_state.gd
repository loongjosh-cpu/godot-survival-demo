extends RefCounted
const RULES=preload("res://expedition/data/fire_items.json")
static func maximum() -> int:return int(RULES.data.extinguisher.uses)
static func uses(entry: Dictionary) -> int:return clampi(int(entry.get("extinguisher_uses",maximum())),0,maximum())
static func valid(entry: Dictionary) -> bool:
	if entry.get("id","")!="extinguisher":return true
	var n=entry.get("extinguisher_uses",maximum())
	return (n is int or n is float) and is_finite(float(n)) and float(n)==int(n) and int(n)>0 and int(n)<=maximum()
static func ensure(entry: Dictionary) -> void:
	if entry.get("id","")=="extinguisher":entry.extinguisher_uses=uses(entry)
