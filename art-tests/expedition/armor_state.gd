extends RefCounted
const Items=preload("res://expedition/items.gd")
static func is_armor(id: String) -> bool:return Items.info(id).has("armor_reduction")
static func ensure(entry: Dictionary) -> Dictionary:
	if not is_armor(str(entry.get("id",""))):return {}
	if not entry.has("armor"):
		var factory: float=Items.info(entry.id).armor_durability
		entry.armor={"factory":factory,"maximum":factory,"current":factory}
	return entry.armor
static func hit(entry: Dictionary,damage: float) -> float:
	var armor:=ensure(entry)
	if armor.is_empty() or damage<=0 or float(armor.current)<=0:return damage
	var wear: float=minf(float(armor.current),damage*0.5)
	armor.current=maxf(0,float(armor.current)-wear)
	armor.maximum=maxf(0,float(armor.maximum)-wear*0.2)
	return damage*(1-float(Items.info(entry.id).armor_reduction))
static func detail(entry: Dictionary) -> String:
	var armor:=ensure(entry)
	if armor.is_empty():return ""
	return "减伤%.0f%% · 耐久%.1f / %.1f\n出厂%.0f · 永久损耗%.1f%s" % [Items.info(entry.id).armor_reduction*100,armor.current,armor.maximum,armor.factory,armor.factory-armor.maximum,"\n已报废，可拆解" if armor.current<=0 and armor.maximum<=30 else "\n不可再修" if armor.maximum<=30 else ""]

static func valid(entry: Dictionary) -> bool:
	if not is_armor(str(entry.get("id",""))) or not entry.has("armor"):return true
	var value=entry.armor
	if not value is Dictionary or not value.has_all(["factory","maximum","current"]):return false
	for key in ["factory","maximum","current"]:
		if not (value[key] is float or value[key] is int) or not is_finite(float(value[key])):return false
	return is_equal_approx(float(value.factory),float(Items.info(entry.id).armor_durability)) and value.current>=0 and value.maximum>=value.current and value.maximum<=value.factory
